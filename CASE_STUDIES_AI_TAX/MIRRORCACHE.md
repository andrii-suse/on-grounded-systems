# Case Study: MirrorCache
## Multi-Tier Distributed Routing & Where Grounded Systems Was Matured

> **Repository:** [openSUSE/MirrorCache](https://github.com/openSUSE/MirrorCache)  
> **Scale:** Production Infrastructure, Multi-Tier Geographic Download Redirector for openSUSE  
> **Primary Evaluation Archetype:** Production Dogfooding & Multi-Node Asymmetric Topologies  
> **Grounded Reference Harness:** [andrii-suse/environ-mirrorcache](https://github.com/andrii-suse/environ-mirrorcache)

---

### Author Disclosure

> **Context & Transparency:**  
> MirrorCache is our own production system—the geographically distributed redirector responsible for routing openSUSE downloads across global mirror networks. While the foundational principles of Grounded Systems predated MirrorCache, **MirrorCache served as the primary crucible where Grounded Systems patterns were battle-tested, refined, and matured across years of high-volume production operations.**
>
> It is included here not as an external audit, but as concrete empirical proof of what happens when grounded patterns are applied to complex, multi-daemon production infrastructure.

---

### 1. Executive Summary

MirrorCache is a high-throughput, multi-tier download redirector. Its core responsibility is routing millions of global requests for openSUSE packages, ISOs, and repository metadata to the optimal geographic mirror while continuously scanning mirror health, validating file hashes, and maintaining cache coherence.

Operationally, MirrorCache cannot be verified as a single in-process function or an isolated web server:
* A single production node combines an **Apache frontend** (handling high-concurrency client TLS and redirection), a **Mojolicious Hypnotoad application daemon** (handling REST APIs and dynamic routing), a **MariaDB database**, and a **backstage daemon** (performing background mirror scans and file hash imports).
* The true failure domain is **multi-tier and distributed**: a global **Headquarter (HQ)** node coordinating dynamic regional routing across multiple autonomous **Subsidiary** nodes (North America, Europe, Asia).
* Rather than wrapping this multi-daemon topology in heavy Docker Compose harnesses or virtual machines, MirrorCache implements **Dual-Mode Execution**: it ships with its own built-in Level 3 workbench templates in-tree (`t/environ/lib/environ/mc`), allowing **entire 4-node global hierarchies to be instantiated, tested, and asserted on a single workstation loopback in unprivileged user space.**
* To allow external downstream consumers (packaging pipelines, client SDKs, dependent microservices) to test against MirrorCache without Docker or mocks, these templates are published separately as **`environ-mirrorcache`**, creating a reusable, shared slot definition for the wider ecosystem.

---

### 2. The Verification Challenge: The Multi-Daemon Hierarchy

Testing MirrorCache requires solving an architectural problem that defeats synthetic in-memory test runners:

```
                          ┌────────────────────────┐
                          │   Headquarter (HQ)     │
                          │   Slot mc9 (Port 18009)│
                          └───────────┬────────────┘
                                      │ Dynamic Geo & Hash Sync
            ┌─────────────────────────┼─────────────────────────┐
            ▼                         ▼                         ▼
┌───────────────────────┐ ┌───────────────────────┐ ┌───────────────────────┐
│ NA Subsidiary (mc6)   │ │ EU Subsidiary (mc7)   │ │ Asia Subsidiary (mc8) │
│ Port 18006            │ │ Port 18007            │ │ Port 18008            │
└───────────────────────┘ └───────────────────────┘ └───────────────────────┘
```

If an engineering team approaches this with standard industry reflexes:
1. **The Mock Reflex:** Mocking the subsidiary HTTP responses in-memory leaves file hash synchronization, HTTP chunked redirect framing, and database lock contention completely untested.
2. **The Container Reflex:** Launching 4 separate nodes—each with Apache, Hypnotoad, MariaDB, and background workers—via Docker Compose requires 12–16 containers, root/sudo privileges, bridge network configuration, and complex container orchestration.

---

### 3. The Grounded Architecture in Practice

MirrorCache matured Pattern 3 of Grounded Systems (**Multi-Daemon Topology Orchestration**) by confining each node to an unprivileged directory slot generated via `environ mc`:

```
$SLOT_DIR/ (e.g., mc9/, mc6/)
├── start                   # Starts Hypnotoad & Apache on slot ports
├── stop                    # Clean termination without killing host processes
├── status                  # Verifies socket responsiveness
├── curl                    # Pre-configured curl wrapper binding directly to slot port
├── db/sql                  # Pre-authenticated client wrapper to slot's MariaDB instance
└── backstage/              # Control wrapper for background scan daemons
```

#### Forensic Citation: Multi-Node Hierarchy in Pure Shell
In `MirrorCache/t/environ/03-headquarter-subsidiaries.sh`, the test harness instantiates **four autonomous, full-stack MirrorCache nodes side-by-side on loopback** without a single line of container configuration:

```bash
# MirrorCache/t/environ/03-headquarter-subsidiaries.sh (lines 13-25)
# environ by number:
# 9 - headquarter
# 6 - NA subsidiary
# 7 - EU subsidiary
# 8 - ASIA subsidiary

for i in 6 7 8 9; do
    x=$(environ mc$i $(pwd))
    mkdir -p $x/dt/{folder1,folder2,folder3}
    echo -n 1234 > $x/dt/folder1/filebig1.1.dat
    echo -n 123  > $x/dt/folder1/filesmall1.1.dat
    eval mc$i=$x
done

hq_address=$($mc9/print_address)
na_address=$($mc6/print_address)
eu_address=$($mc7/print_address)
as_address=$($mc8/print_address)

# Register subsidiaries into Headquarter's live database slot
$mc9/db/sql "insert into subsidiary(hostname,region) select '$na_address','na'"
$mc9/db/sql "insert into subsidiary(hostname,region) select '$eu_address','eu'"
$mc9/db/sql "insert into subsidiary(hostname,region) select '$as_address','as'"

# Start all daemons across all 4 slots
$mc9/start
$mc6/start
$mc7/start
$mc8/start
```

---

### 4. Key Patterns Matured on MirrorCache

Through years of running hundreds of complex integration scenarios (`MirrorCache/t/environ/`), MirrorCache refined several critical Grounded Systems invariants:

#### A. Predictable Port Calculation (`port_base.cnf`)
To prevent `EADDRINUSE` port collisions across concurrent developers or multi-slot test runs, MirrorCache established deterministic port arithmetic based on slot indices:
$$\text{Port} = \text{BASE\_PORT} + (\text{Slot Index} \times \text{Multiplier})$$
Every daemon in slot `mc6` binds predictably to port offset `+6`, while slot `mc9` binds to offset `+9`, completely avoiding runtime discovery or port contention.

#### B. Clean on Entry, Warm on Exit
When a geo-routing test in `03-headquarter-subsidiaries.sh` fails, daemons are not killed and directories are not wiped:
* Sockets remain bound.
* The developer or AI agent can immediately execute:
  ```bash
  $mc9/curl -Is /folder1/filebig1.1.dat
  $mc9/db/sql 'SELECT hostname, region, status FROM subsidiary;'
  tail -f $mc9/log/apache.log
  ```
* Failures are diagnosed directly on live sockets rather than requiring blind reproduction runs with debug flags.

#### C. In-Flight Binary & Tree Verification
By passing the active working tree directory to the slot generator:
```bash
mc=$(environ mc $(pwd))
```
The slot runs the exact in-flight Perl modules, SQL migrations, and template files currently under edit, eliminating packaging, container image rebuild, and layer-caching friction.

#### D. Workbench Maturity: Level 3 Grounded Workbench
Unlike disposable container setups (Level 1) that wipe everything upon test completion, each MirrorCache slot is an autonomous, first-class workbench:
* Tests act as dumb external clients, not process supervisors.
* The workbench stays warm and interactive on exit, enabling instant human and AI agent triage.
* First-class control wrappers (`$SLOT/curl`, `$SLOT/db/sql`, `$SLOT/backstage/`) eliminate the need for container exec hops or manual port tracking.

#### E. Built-in Dual-Mode & Cross-Project Template Sharing
MirrorCache pioneered a critical architectural frontier: **publishing slot templates for external ecosystem composition**:
1. **In-Tree Built-in Workbench:** MirrorCache maintains its own slot templates directly in-tree (`t/environ/lib/environ/mc`), providing a native Level 3 workbench for core developers without external dependencies.
2. **Inherent Zero AI Closed-Loop Tax:** Because MirrorCache features built-in **Dual-Mode Execution**, containerized execution is strictly an optional packaging vehicle whose base layers are pre-cached. In its primary native development mode, it runs directly in user space, completely eliminating container build, boot, and log-dumping overhead to achieve **Zero AI Closed-Loop Tax**.
3. **External Template Distribution (`environ-mirrorcache`):** Rather than forcing downstream projects (such as client tools, distribution pipelines, or openQA) to write mocks or hack together Docker Compose files, the project distributes its templates via `environ-mirrorcache` (installing to `/usr/share/environ.d/mc`).
4. **Producer-Owned Runtime Contracts:** Downstream consumers simply run `mc=$(environ mc)` to get an authoritative, production-accurate, unprivileged MirrorCache instance. The service producer owns and guarantees the local execution contract.

---

### 5. Architectural Scorecard

| Metric | Virtualized Container Harness (Docker Compose) | Grounded Production Harness (`environ-mirrorcache`) |
| :--- | :--- | :--- |
| **First-Class Workbench Presence** | **Level 1 (Disposable Container)**: Ephemeral containers wiped on exit | **Level 3 (Grounded Workbench)**: 4 autonomous interactive slots warm on exit |
| **Host Privileges Required** | Mandatory `root` / `sudo` / Docker daemon | **100% Unprivileged user space** |
| **Topology Footprint** | Massive CPU/memory overhead per container | Lightweight OS processes sharing system libraries |
| **Post-Failure Diagnostics** | `docker logs`, `docker exec` container hops | Native host tools (`curl`, `tail`, `mysql`, `strace`) |
| **Flakiness & Network Jitter** | High (Virtual bridge MTU, socket leaks) | **Zero** (Standard OS loopback & Unix domain sockets) |
| **AI Closed-Loop Tax** | **Severe Tax** (Multi-container orchestration lag, opaque Docker logs) | **Zero Tax** (Native user-space execution, Level 3 warm triage, wire ground truth) |

---

### 6. Architectural Takeaway

MirrorCache proves that Grounded Systems is not a theoretical critique of other people’s software. It is a battle-tested operational discipline that allowed an open-source infrastructure project to test high-concurrency, multi-tier distributed routing with **zero root privileges, zero virtualization cages, and 100% deterministic wire reproducibility.**
