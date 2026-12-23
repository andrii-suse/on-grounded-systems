# Grounded Systems: Architectural Patterns
## Concrete Patterns for Unprivileged, Mock-Free Systems Integration

The Grounded Systems manifestos define a philosophy: **test real primitives, avoid mandatory containers and root privileges, and build O(1) proof harnesses.**

This document details the recurring architectural patterns that make this philosophy work in practice. These patterns are language- and tool-agnostic: they can be implemented with POSIX shell scripts, Makefiles, Python, Go, or any scripting environment. (For a minimal, unprivileged Unix reference implementation of these patterns built on standard system tools (`bash`, `m4`), see the **[environ](https://github.com/andrii-suse/environ)** tool.)

---

### Pattern 1: The Deterministic Instance Slot & Control Wrappers

#### The Problem
Many server daemons (`postgres`, `nginx`, `mariadb`, `sshd`) default to global system paths (`/etc`, `/var/run`, `/var/log`) and assume administrative privileges. Teams often reach for Docker containers simply to avoid polluting `/etc` or needing `sudo`, and then introduce complex cleanup traps (`trap "rm -rf ..." EXIT`) that wipe the environment before failures can be investigated.

#### The Pattern
Confine each service instance to a self-contained **slot directory** (e.g., `pg1/`, `ng1/`, `ap1/`) that houses configuration, data, logs, and first-class **executable control wrappers** (`start`, `stop`, `status`, `sql`, `curl`) pre-configured to bind only to that slot’s unprivileged port or Unix domain socket.

```
$SLOT_DIR/ (e.g., pg1/, ng1/)
├── start         # Executable wrapper: verifies PID, checks slot lock, waits for socket readiness
├── stop          # Executable wrapper: cleanly shuts down daemons (e.g., pg_ctl -w stop)
├── status        # Executable wrapper: asserts daemon and socket health
├── print_address # Executable wrapper: prints the dynamic socket path or host:port
├── sql / curl    # Tooling wrapper pre-wired to the slot's Unix domain socket
├── etc/          # Generated service configs scoped strictly to $SLOT_DIR
├── dt/           # Isolated data store (PostgreSQL cluster, web root)
└── log/          # STDOUT, STDERR, and service logs
```

#### Under the Hood: Generator & Provisioning Mechanics
*(Executed automatically by the slot generator during template setup—developers and test suites interact strictly with the generated control wrappers):*

* **Database Cluster Initialization (e.g., PostgreSQL in `pg1`):**
  The generator initializes user-space storage and configures the daemon to bind strictly to a local socket with sync disabled for test speed:
  ```bash
  # Initialize isolated data cluster (executed by generator)
  initdb --auth-local=peer --no-sync -D "$SLOT_DIR/dt" -U "$USER" >/dev/null
  
  # Configure cluster to listen only on local Unix socket
  echo "listen_addresses=''" >> "$SLOT_DIR/dt/postgresql.conf"
  echo "unix_socket_directories='$SLOT_DIR/dt'" >> "$SLOT_DIR/dt/postgresql.conf"
  echo "fsync=off" >> "$SLOT_DIR/dt/postgresql.conf" # Maximum test velocity
  ```

* **Control Wrappers as First-Class Artifacts:**
  Rather than managing raw process flags in ad-hoc test scripts, the slot provides its own lifecycle scripts:
  * `$SLOT_DIR/start`: Launches the service, acquires an unprivileged lock, and polls status until the socket is responsive.
  * `$SLOT_DIR/stop`: Invokes the daemon's native graceful shutdown command (e.g., `pg_ctl -D "$SLOT_DIR/dt" -w stop` or polling `kill -0` with bounded escalation).
  * `$SLOT_DIR/status`: Queries daemon health and socket availability.
  * `$SLOT_DIR/print_address`: Prints the dynamically assigned socket path or `127.0.0.1:<port>`.
  * `$SLOT_DIR/sql`: Wraps `psql -P pager=off` pre-pointed at `PGHOST=$SLOT_DIR/dt`.

#### The Lifecycle: Zero Teardown in Tests, Cleanup at Generation

A fundamental principle of grounded integration is that **test execution scripts do not tear down services**:
1. **Zero Teardown in Tests:** When a test finishes (pass or fail), the service is not stopped and the directory is not deleted. The daemon remains running and idle in its slot, preserving live state for instant debugging or fast re-execution.
2. **Cleanup at (Re)generation Time:**
   Cleanup occurs strictly when provisioning or resetting an environment (e.g., running `environ pg1`):
   * The generator checks if the target slot already exists.
   * If an active instance is present, the generator validates process identity (confirming the PID belongs to the expected daemon or verifying socket responsiveness) and runs the slot’s own `$SLOT/stop` wrapper (and any nested subsystem stop scripts) to cleanly shut down daemons and release locks without targeting recycled PIDs.
   * Only *after* the running processes have safely exited does the generator remove obsolete files and render fresh templates and data trees.
3. **On-Demand Shutdown:** If a developer or CI job ever wants to stop services manually, they simply run `$SLOT/stop`.

---

### Pattern 2: Multi-Daemon Topologies on a Single Host

#### The Problem
Integration suites often require testing network coordination among multiple interacting services (e.g., an API gateway, multiple upstream regional mirrors, and a shared database). Teams commonly reach for Docker Compose or Kubernetes, which adds initialization latency, networking virtualization quirks, and opaque container boundaries.

#### The Pattern
Run multiple discrete daemon instances simultaneously on the same host by assigning isolated slot directories and deterministic port/socket offsets.

```
Host / Workstation
├── Slot "ap1"       (Port: 18000, Socket: ap1/app.sock)
├── Slot "mc1"       (Port: 18001, Root: mc1/dt)
├── Slot "mc2"       (Port: 18002, Root: mc2/dt)
└── Slot "pg1"       (Socket: pg1/dt)
```

#### Key Advantages
* **Instant Start Times:** Native binaries start in milliseconds; there is no container runtime startup overhead or network namespace bridging.
* **Deterministic Port Allocation:** Multiple interacting service instances (e.g., an API gateway and multiple upstream nodes) can be assigned predictable ports using an offset formula (e.g., `PORT = BASE_PORT + INSTANCE_INDEX`), avoiding manual configuration while keeping multi-node topologies reproducible.
* **Unix Domain Sockets:** When public network ports are not strictly necessary, communicating over Unix domain sockets (`$SLOT_DIR/*.sock` or `$SLOT_DIR/dt`) guarantees zero port collisions across concurrent test runs.
  * *POSIX Socket Path Limit:* Note that `sockaddr_un.sun_path` is limited by the kernel to 108 bytes on Linux and 104 bytes on macOS/BSD. In deep CI checkout paths (e.g., long runner work directories), place or symlink socket directories into `/tmp/` (e.g., `/tmp/slots/`) to avoid `ENAMETOOLONG` bind failures.
* **Hierarchical / Nested Slots:** For multi-tier topologies (e.g., an application daemon requiring a dedicated database), dependent services can simply be nested within the parent slot directory (`$SLOT/db/`). The parent slot's wrappers orchestrate the lifecycle of both services without external compose tooling.

---

### Pattern 3: In-Flight Binary Verification (Zero-Drift Testing)

#### The Problem
In standard containerized pipelines, testing a code change requires:
1. Compiling code into release artifacts.
2. Building an OS container image layer.
3. Spawning an isolated container runner.

This feedback loop often takes minutes, discouraging frequent end-to-end testing and hiding regressions behind slow CI queues.

#### The Pattern
Decouple the *delivery packaging* from the *functional integration harness*. Design the harness to accept binaries directly from local build trees (`target/debug/`, `build/`, `bin/`) or system packages without requiring `make install` or container image re-bakes.

```bash
# Test against system-installed release binary
run_integration_suite --binary /usr/bin/my-service

# Test against freshly compiled in-flight working tree in sub-seconds
cargo build
run_integration_suite --binary ./target/debug/my-service
```

#### Runtime Asset & Config Redirection
To test uncommitted code without installing it to `/usr` or `/etc`, the harness pairs the in-flight binary with targeted environment variables or configuration directives pointing runtime asset lookups directly back to the working source tree (e.g., `APP_ASSETS=./templates`, `APP_WORK_DIR=$SLOT_DIR`). This achieves full behavioral parity with a release install in sub-second feedback loops.

#### Side-by-Side Comparison
This pattern enables effortless side-by-side behavioral comparison between two versions (e.g., testing `main` vs a feature branch, or comparing behavior across two upstream database versions):
```bash
# Provision slot 'mc1' with v1 working tree, and 'mc2' with v2 working tree
node1=$(environ mc1 ~/src/v1.0)
node2=$(environ mc2 ~/src/v2.0)

$node1/start
$node2/start

# Verify wire protocol compatibility between v1 and v2
verify_wire_sync "$node1" "$node2"
```

---

### Pattern 4: The Shared Lingua Franca & The Warm Workbench

#### The Problem
Traditional test runners treat test suites as boolean decision makers: run a test, compute `PASS` or `FAIL`, and immediately wipe the execution environment. When a test fails on CI or in a terminal, the engineer is left with a truncated log snippet and zero ability to inspect the state of the failure.

Furthermore, test frameworks frequently wrap actions in proprietary DSLs and mock objects, meaning developers cannot reuse their automated test assertions as terminal diagnostic commands.

#### The Pattern
Unify automated test verification and interactive debugging into the exact same commands, and leave failing environments "warm" for immediate triage.

```
       ┌────────────────────────────────────────────────────────┐
       │                 Single Lingua Franca                   │
       │        (curl, psql, git, ssh, jq, standard CLI)        │
       └───────────────────────────┬────────────────────────────┘
                                   │
                 ┌─────────────────┴─────────────────┐
                 ▼                                   ▼
      [Automated Test Harness]            [Interactive Debugging]
      curl -Is $SVC/status | grep 200     $SVC/curl -Is /status
      $SVC/db/sql "SELECT count(*)..."    $SVC/db/sql "SELECT count(*)..."
```

#### The Warm Workbench in Practice
Instead of an unconditional cleanup trap, tests simply run against the slot and exit, leaving the workbench warm:

```bash
set -euo pipefail

# Provision or reuse slot using a slot generator (such as the 'environ' tool)
pg=$(environ pg1)
$pg/start
$pg/create_db mytest

# Automated assertions using native slot wrappers
$pg/sql "SELECT status FROM nodes" | grep "ready"

# The test exits here without tearing down.
# Services remain RUNNING and IDLE in pg1/.
# Sockets, databases, and logs in pg1/ remain INTACT.
```

When a test failure occurs, the engineer or AI agent doesn't have to reproduce the issue from scratch:
1. **Direct Inspection:** Query the live slot using its generated diagnostic wrappers:
   ```bash
   $pg/status
   $pg/sql "SELECT * FROM nodes WHERE status != 'ready'"
   ```
2. **Inspect Live Logs Directly:** `tail -f $pg/log/service.log`
3. **Attach Native Debuggers Without Container Escapes:**
   ```bash
   strace -p $(cat $pg/.pid)
   gdb --pid $(cat $pg/.pid)
   ```
4. **Deterministic Isolation on Entry:** Test suites establish clean isolation by invoking slot provisioning at entry (e.g., `pg=$(environ pg1)`), which cleanly stops existing processes and renders a fresh data slate before execution—guaranteeing test repeatability while leaving daemons warm on exit for post-run inspection.

---

### Pattern 5: O(1) Proof Harnesses for Agentic Engineering

#### The Problem
AI coding agents can generate hundreds of lines of code in seconds. However, if verification requires manual container rebuilds, complex multi-step setups, or human line-by-line inspection, the development loop collapses under an **O(n) human verification bottleneck**.

Conversely, if agents are tested only against synthetic unit mocks, agents frequently produce "green" solutions that fail completely on real wire boundaries.

#### The Pattern
Provide autonomous agents with a grounded, unprivileged, local integration harness that executes in seconds.

```
                ┌───────────────────────────────────┐
                │          AI Coding Agent          │
                └─────────────────┬─────────────────┘
                                  │ 1. Modifies code & builds
                                  ▼
                ┌───────────────────────────────────┐
                │       Grounded Proof Harness      │
                │     (Native Binaries, Sub-Sec)    │
                └─────────────────┬─────────────────┘
                                  │
                 ┌────────────────┴────────────────┐
                 ▼ (Pass)                          ▼ (Fail)
     ┌───────────────────────┐         ┌───────────────────────┐
     │  Ship to Blast-Radius │         │  Self-Healing Loop    │
     │     Human Review      │         │ (Inspects warm state, │
     └───────────────────────┘         │  fixes, and reruns)   │
                                       └───────────────────────┘
```

#### Why This Works
1. **Real Failure Signals:** The agent receives exact error outputs from real binaries (`sshd`, `postgres`, `curl`), not artificial mock exceptions.
2. **Sub-Second Turnaround:** Because there are no container builds or virtualization layers, the agent can run verification after every edit.
3. **Strict Gate at the Blast Radius:** Human reviewers stop auditing trivial implementation syntax and focus their attention where it matters: public API schemas, database migrations, security policies, and test harness integrity.

#### Industry Alignment: The Verification Loop Paradigm
Modern agentic architectures (documented by Anthropic, SWE-bench practitioners, and AI tooling research) recognize that an agent’s autonomous capability relies on **automated verification loops**:
* **Verifier–Generator Asymmetry:** Generating functional code across an ambiguous problem space is computationally difficult and open-ended, but verifying whether a change satisfies a specification is fast, deterministic, and cheap.
* **Direct Execution over Diff Skimming:** High-agency models cannot reliably self-correct by simply inspecting diffs; they require direct execution—running tests via Bash, capturing `stdout`/`stderr` from real daemons, and iteratively refining their solution.
* **Safeguarding the Harness:** As agents optimize aggressively against test outcomes, human reviewers must guard the test boundary itself—ensuring agents do not loosen thresholds, skip tests, or alter assertion contracts to achieve a superficial green run.

---

### Pattern 6: Dual-Mode Execution (The "Golden Standard" Container)

#### The Problem
While unprivileged local execution gives developers maximum velocity, teams still need a deterministic "works on my machine" guarantee to reproduce subtle OS-level or dependency-specific bugs (e.g., differences between PostgreSQL versions or `libc` implementations).

#### The Pattern
Design the integration harness to execute natively by default, but support an optional **dual-mode wrapper** that executes the exact same test scripts inside a "golden standard" reference container.

The harness scripts (`01-smoke.sh`, `make test`) remain completely ignorant of virtualization. Instead, a CI wrapper script detects when a reference image is requested, spawns the container, mounts the working tree, switches to an unprivileged user, and executes the test script inside.

**Example Implementation (Dual-Mode Makefile):**
```bash
# Developer Fast-Path: Runs unprivileged directly on the host using native binaries
test-local:
	ENVIRON_TEST_IMAGE="local" bash t/01-smoke.sh

# CI / Reproducibility Path: Runs the exact same script inside the reference container
test-ci:
	ENVIRON_TEST_IMAGE="alpine:latest" bash t/test-in-container.sh t/01-smoke.sh
```

**Why This Works:**
1. **Developer Velocity:** The daily inner loop remains native, unprivileged, and container-free (Manifesto I).
2. **CI Parity:** When a test fails on a specific OS, developers can trivially reproduce the CI environment locally using the wrapper (`make test-ci`), without having to build their own Dockerfiles or rewrite the test logic.
3. **Concurrency & Port Isolation:** In highly concurrent, multi-tenant CI environments (shared runners), executing tests in the container natively isolates the network namespace. Hardcoded port offsets (Pattern 2) will never collide across concurrent CI jobs, avoiding `EADDRINUSE` failures.
