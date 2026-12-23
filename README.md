# Grounded Systems

> **Real primitives over synthetic mocks. Unprivileged local execution over mandatory containers. O(1) proof harnesses over O(n) code policing.**

Modern software engineering faces an integration crisis:
- Tests pass against synthetic in-memory mocks while real services fail on the wire.
- Functional debugging is trapped behind slow, opaque container builds and privileged daemon sockets.
- Hardened CI/CD runners cannot safely run Docker-in-Docker or mount privileged host sockets.
- Senior engineers spend countless hours manually auditing thousands of lines of generated code instead of validating system-level behavior against real boundaries.

---

## The *"Are We the Baddies?"* Moment

Every systems engineer eventually hits the breaking point:

> *“Wait... I just spent four hours debugging Docker-in-Docker socket permissions, virtual bridge MTU packet drops, and an `apk add gdb` failure inside a dying container... **just to run `SELECT 1` against a PostgreSQL database on my own machine**.”*
>
> *“Hans... are we the baddies?”*

* **The Infrastructure Trap:** How did testing simple user-space software come to demand root daemon sockets, container virtualization, and privileged hypervisors?
* **The Integration Trap:** How did integration testing turn into maintaining thousands of lines of drifting synthetic mocks while real wire bugs slip into production?
* **The Automation Trap:** How did senior engineering become manual line-by-line PR babysitting for AI code generators instead of enforcing grounded, automated boundary gates?

**Grounded Systems** is the collective realization that modern engineering built an opaque, fragile bureaucracy to solve problems that plain directories and unprivileged Unix binaries solved thirty years ago.

---

## The Trilogy

The core principles of Grounded Systems are articulated across three foundational manifestos:

| Manifesto | Operational Scope | The Industry Trap | The Grounded Alternative |
| :--- | :--- | :--- | :--- |
| **[Manifesto I](MANIFESTO-1.md)** | **Host & Process** | Mandatory `sudo`, privileged daemon sockets, container rebuild taxes | 100% unprivileged execution, direct `gdb`/`strace`, directory containment |
| **[Manifesto II](MANIFESTO-2.md)** | **Systems Integration** | In-memory mocks, drifting fakes, boolean wipeout runners | Real unmodified binaries (`postgres`, `git`), single lingua franca, warm workbench |
| **[Manifesto III](MANIFESTO-3.md)** | **AI Scale & Review** | $O(n)$ line-by-line manual PR auditing ($n$ = diff size), agent reward-hacking | $O(1)$ marginal review time via automated proof harnesses, closed verification loops, blast-radius human gates |

### [Manifesto I: The Right to Debug Outside the Container](MANIFESTO-1.md)
* **Core Principle:** *Containers are a delivery and runtime isolation tool—not a mandatory debugging environment.*
* **Focus:** Unprivileged execution, eliminating container debugging opacity and virtualization friction, zero privilege escalation (avoiding `docker.sock` root compromise per CIS Benchmarks and MITRE ATT&CK T1611), and directory containment.

### [Manifesto II: In Defense of Grounded Systems](MANIFESTO-2.md)
* **Core Principle:** *A multi-service integration harness must never become an alternate reality that separates developers from how real users and operators run the software.*
* **Focus:** Solving the "missing middle" (functional integration testing), eliminating mock drift and false negatives (grounded in empirical research from Spadini et al., Trautsch et al., and Google's *Real First, Fakes Second, Mocks Last* mandate), running real unmodified binaries (`sshd`, `postgres`, `git`), and preserving the "warm workbench."

### [Manifesto III: The Right to High-Freedom Automation](MANIFESTO-3.md)
* **Core Principle:** *The bottleneck of software engineering is no longer writing code—it is proving that real systems still work.*
* **Focus:** Transitioning from $O(n)$ line-by-line code policing to $O(1)$ marginal human review time ($n$ = generated diff size; $O(1)$ = constant marginal review time for internal implementation details, delegating mechanical verification to grounded test gates), establishing sub-second feedback loops for agents and humans, and focusing human vigilance on non-negotiable blast-radius boundaries.

---

## Core Architectural Patterns

To see how these principles are applied in practice across any programming language, build system, or service topology, see **[PATTERNS.md](PATTERNS.md)**:

1. **The Deterministic Instance Slot & Control Wrappers:** Running full multi-service stacks under the current unprivileged user in dedicated slot directories (`pg1/`, `ng1/`) with self-contained control wrappers, persistent warm workbenches, and cleanup handled at template (re)generation time.
2. **Multi-Daemon Topologies on a Single Host:** Deterministic socket and port allocation enabling side-by-side execution of multiple service instances without virtualization.
3. **In-Flight Binary Verification:** Testing newly compiled code trees directly against real services without packaging, installing, or rebuilding container images.
4. **The Warm Workbench & Shared Lingua Franca:** Unifying interactive terminal diagnostics with automated CI assertions and preserving live state on failure for instant triage.
5. **O(1) Verification for Autonomous Agents:** Structuring test environments so AI agents can execute real commands, observe genuine wire responses, and self-heal in a tight loop.

---

## Try It Yourself (30-Second Sandbox)

You can evaluate the Grounded Systems pattern using any of these three setup approaches:

### Step 1: Choose Your Environment Setup

* **Option A (Zero-Pollution Docker Sandbox):** Run inside an unprivileged, disposable container without modifying your host:
  ```bash
  docker build -t grounded-systems .
  docker run --rm -it grounded-systems
  ```
  *(Note: The container is used strictly as a disposable sandbox for your convenience; execution inside runs as unprivileged user `dev` with zero `sudo` and zero Docker sockets).*

* **Option B (Native Packages — RPM / DEB):** Install pre-built packages for your distribution from the [Open Build Service repository](https://download.opensuse.org/repositories/home:/andriinikitin:/environ/):
  ```bash
  # Follow repository setup instructions for your distribution (openSUSE, Fedora, Debian, Ubuntu)
  # and ensure underlying service packages (e.g. postgresql-server, nginx) are installed
  ```

* **Option C (From Source):** Build and install directly onto a dedicated VM, runner, or workstation:
  ```bash
  git clone https://github.com/andrii-suse/environ.git /tmp/environ
  sudo make -C /tmp/environ install
  rm -rf /tmp/environ
  ```

### Step 2: Provision & Run Real Daemons (100% Unprivileged)

Regardless of which setup option you choose, execute the exact same grounded primitives with **zero sudo**:

```bash
# Provision an isolated PostgreSQL cluster and test queries:
pg=$(environ pg1)
$pg/start
$pg/create_db
$pg/sql "SELECT 'Grounded Systems: Real Primitives, Zero Sudo' AS greeting;"
$pg/status
$pg/stop

# Provision an isolated Nginx web server and test HTTP responses:
ng=$(environ ng1)
$ng/start
echo "Serving on: $($ng/print_address)"
curl -Is "http://$($ng/print_address)" | grep "HTTP"
$ng/status
$ng/stop
```

---

## Reading & Contributing

* Start with **[Manifesto I](MANIFESTO-1.md)**, **[Manifesto II](MANIFESTO-2.md)**, and **[Manifesto III](MANIFESTO-3.md)**.
* Explore the architectural blueprints in **[PATTERNS.md](PATTERNS.md)**.
* Read the **[FAQ](FAQ.md)** for common questions and practical clarifications.
* Inspect **[andrii-suse/environ](https://github.com/andrii-suse/environ)** for a minimal, unprivileged Unix reference implementation of these Grounded Systems patterns built entirely on standard system tools (`bash`, `m4`).

---

## License

This project and its manifestos are released under the [Creative Commons Attribution 4.0 International License (CC-BY-4.0)](LICENSE). You are free to share, copy, quote, adapt, and build upon this work, provided appropriate credit is given.
