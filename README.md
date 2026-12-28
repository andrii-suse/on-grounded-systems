# Grounded Systems

> **Real primitives over synthetic mocks. Unprivileged local execution over mandatory containers. O(1) proof harnesses over O(n) code policing.**

Modern software engineering faces an integration crisis:
- Tests pass against synthetic in-memory mocks while real services fail on the wire.
- Functional debugging is separated from the developer's native tools by layers of virtualization and rebuild friction.
- Hardened CI/CD runners struggle with heavy container infrastructure when straightforward user-space execution is all that is needed.
- Senior engineers spend countless hours manually auditing thousands of lines of generated code instead of validating system-level behavior against real boundaries.

---

## The *"Are We the Baddies?"* Moment

Every systems engineer eventually hits the breaking point:

> *“Wait... I just spent four hours debugging Docker-in-Docker socket permissions, virtual bridge MTU packet drops, and an `apk add gdb` failure inside a dying container... **just to run `SELECT 1` against a PostgreSQL database on my own machine**.”*
>
> *“Hans... are we the baddies?”*

* **The Infrastructure Trap:** How did testing simple user-space software come to demand mandatory virtualization, elevated privileges, and hypervisors?
* **The Integration Trap:** How did integration testing turn into maintaining thousands of lines of drifting synthetic mocks while real wire bugs slip into production?
* **The Automation Trap:** How did senior engineering become manual line-by-line PR babysitting for AI code generators instead of enforcing grounded, automated boundary gates?

**Grounded Systems** is the collective realization that modern engineering built an opaque, fragile bureaucracy to solve problems that plain directories and unprivileged Unix binaries solved thirty years ago.

---

## The Trilogy

The core principles of Grounded Systems are articulated across three foundational manifestos:

| Manifesto | Operational Scope | The Industry Trap | The Grounded Alternative |
| :--- | :--- | :--- | :--- |
| **[Manifesto I](MANIFESTO-1.md)** | **Host & Process** | Mandatory elevated privileges, virtualization opacity, rebuild taxes | 100% unprivileged execution, direct `gdb`/`strace`, directory containment |
| **[Manifesto II](MANIFESTO-2.md)** | **Systems Integration** | Captive test runners, in-memory mocks, boolean wipeouts | Autonomous first-class workbench, real binaries, zero runtime complexity |
| **[Manifesto III](MANIFESTO-3.md)** | **AI Scale & Review** | $O(n)$ line-by-line manual PR auditing ($n$ = diff size), agent reward-hacking | $O(1)$ boundary verification (review effort tracking boundary changes rather than diff volume), closed loops, blast-radius gates |

### [Manifesto I: Against the Epistemic Prison in Software Engineering](MANIFESTO-1.md)
* **Core Principle:** *Containers are a delivery and packaging format—not an epistemic boundary for systems discovery.*
* **Focus:** 100% unprivileged execution, zero host pollution, direct process visibility, and systems discovery and troubleshooting without mandatory container boundaries.

### [Manifesto II: In Defense of Grounded Systems](MANIFESTO-2.md)
* **Core Principle:** *Multi-service integration must not be held captive by monolithic test runners. It must be an autonomous, first-class workbench with zero runtime moving parts.*
* **Focus:** Scenario verifiability over static test coverage, autonomous first-class workbenches, ground-truth boundaries over synthetic doubles, zero runtime complexity, and the compounding dividends of universal operational fluency and one-click verifiable bug reports.

### [Manifesto III: The Right to High-Freedom Automation](MANIFESTO-3.md)
* **Core Principle:** *The bottleneck of software engineering is no longer writing code—it is proving that real systems still work.*
* **Focus:** Transitioning from $O(n)$ line-by-line code policing to $O(1)$ boundary verification (review effort tracking boundary-touching changes rather than internal diff volume; delegating mechanical wire verification to grounded test gates), establishing sub-second feedback loops for agents and humans, and focusing human vigilance on non-negotiable blast-radius boundaries.

---

## Scope & Positioning: When to Use Grounded Systems

Grounded Systems targets the "missing middle" of software integration:

* **What it solves:** Functional multi-service integration of internal infrastructure (databases, web servers, message queues, API gateways, local daemons, CLI tools) directly on developer workstations and unprivileged CI runners without hypervisors.
* **What it complements:**
  * *In-memory unit tests:* Fast in-process tests remain the best tool for pure domain algorithms, business logic, and schema validation.
  * *End-of-line release packaging:* Staging pipelines still verify final RPM/DEB packages, container image builds, and systemd service unit hardening.
* **When not to use it:**
  * *Closed-source external SaaS:* Testing boundaries against proprietary third-party cloud APIs (Stripe, Twilio, AWS) where no local binary exists (use wire-level recording stubs or tested fakes).
  * *Kernel & OS driver development:* Low-level kernel modules, eBPF probes, and device drivers that inherently require elevated hardware access.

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
  *(Note: The container is used strictly as a disposable sandbox for your convenience; execution inside runs as unprivileged user `dev` with zero `sudo`).*

* **Option B (Native Packages — RPM / DEB):** Install pre-built packages for your distribution from the [Open Build Service repository](https://download.opensuse.org/repositories/home:/andriinikitin:/environ/):
  ```bash
  # Follow repository setup instructions for your distribution (openSUSE, Fedora, Debian, Ubuntu)
  # and ensure underlying service packages (e.g. postgresql-server, nginx) are installed
  ```

* **Option C (From Source — User-Space or System-Wide):** Build directly onto a workstation or runner (installing packages onto a machine is a standard one-time setup; running test environments requires zero sudo):
  ```bash
  git clone https://github.com/andrii-suse/environ.git /tmp/environ
  # Install unprivileged into ~/.local/bin (zero sudo required):
  PREFIX=~/.local make -C /tmp/environ install
  # Or install system-wide into /usr/local/bin:
  # sudo make -C /tmp/environ install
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
```bash
ng=$(environ ng)
$ng/start
curl -Is "http://$($ng/print_address)" | grep "HTTP"
$ng/status
$ng/stop
```

---

## Audit Your Own Project

Curious how much verification friction and **AI Closed-Loop Tax** your codebase imposes on autonomous coding agents?

Don't take our word for it—let your own AI agent diagnose your repository. Clone this project alongside yours and paste our turnkey audit prompt into your favorite agent (Gemini CLI, Claude Code, Cursor, Devin, Aider):

👉 **[Audit Your Project with AI (Step-by-Step Guide)](AUDIT_YOUR_PROJECT.md)**

---

## Reading & Contributing

* Start with **[Manifesto I](MANIFESTO-1.md)**, **[Manifesto II](MANIFESTO-2.md)**, and **[Manifesto III](MANIFESTO-3.md)**.
* Explore the architectural blueprints in **[PATTERNS.md](PATTERNS.md)**.
* Read the **[FAQ](FAQ.md)** for common questions and practical clarifications.
* Review **[CTO Hints on AI ROI](CTO_HINTS_ON_AI_ROI.md)** for executive heuristics on unlocking autonomous agent velocity through noise-free verification and topology freedom.
* Read forensic architectural teardowns in **[Case Studies: The AI Closed-Loop Tax](CASE_STUDIES_AI_TAX/README.md)**.
* Audit your own repository using our turnkey AI agent prompt in **[AUDIT_YOUR_PROJECT.md](AUDIT_YOUR_PROJECT.md)**.
* Explore active research questions, topology caching, and concurrency frontiers in **[Future Explorations](FUTURE_EXPLORATIONS.md)**.
* Inspect **[andrii-suse/environ](https://github.com/andrii-suse/environ)** for a minimal, unprivileged Unix reference implementation of these Grounded Systems patterns built entirely on standard system tools (`bash`, `m4`).

---

## License

This project and its manifestos are released under the [Creative Commons Attribution 4.0 International License (CC-BY-4.0)](LICENSE). You are free to share, copy, quote, adapt, and build upon this work, provided appropriate credit is given.

---

## Disclaimer

* **Personal Capacity & Employers:** The views, architectural analyses, patterns, and opinions expressed in this project represent solely the personal technical perspectives of the author(s) acting as individual open-source contributors. They do not represent, reflect, or speak for any current, former, or future employer, nor do they constitute the official position, architecture, or policy of SUSE or any other organization.
* **Independent Technical Research & Nominative Fair Use:** All architectural case studies and evaluations contained in this repository (including analyses of MariaDB, PostgreSQL, Redis, Gitea, openQA, OpenSSH, and others) are based entirely on publicly available open-source repositories, documentation, and commit histories. These evaluations are conducted strictly for independent technical, architectural, and educational research. All trademarks, service marks, product names, and company logos mentioned belong to their respective owners and are used solely under nominative fair use for identification and descriptive purposes.
* **AI-Assisted Research & Continuous Verification:** Case studies incorporate human-directed, AI-assisted code analysis of public source repositories. Citations are verified against specific repository checkouts, and community contributions to update evolving upstream patterns are welcomed.
* **No Confidential Information:** This work contains no proprietary, confidential, or non-public information of any commercial entity or organization.
