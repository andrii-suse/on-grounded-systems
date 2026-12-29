# Real-World Architectural Case Studies: The AI Closed-Loop Tax

> **Measuring Verification Friction, Workbench Maturity, and Autonomous Agent Velocity Across Production Codebases**
>
> The Grounded Systems manifestos define an operational standard: unprivileged user-space execution, real wire primitives, warm workbenches, and $O(1)$ boundary verification.
>
> This directory contains forensic architectural audits measuring the **AI Closed-Loop Tax** across major open-source systems. Rather than debating testing philosophy in the abstract, these studies inspect concrete codebases to evaluate where modern verification pipelines accelerate or paralyze autonomous AI agents, and how grounded patterns eliminate artificial complexity.

---

## The Case Study Index

| System | Primary Archetype | Status & Taxonomy | Key Forensic Finding |
| :--- | :--- | :--- | :--- |
| **[Mojolicious & Minion](MOJOLICIOUS_MINION.md)** | Real Sockets at the Edge vs. The "TEST_ONLINE" Silent Skip | **Cross-Repo Compatibility Teardown** | `Test::Mojo` got real loopback TCP sockets right, but Minion's database tests silently skip on unconfigured machines; grounded slots (`pg` + `ma`) enable instant cross-repo release gating for `Minion-Backend-mysql` and `DBD-MariaDB`. |
| **[Apache Kafka](KAFKA.md)** | 14-Node Container Pools vs. Unprivileged KRaft Slots | **The Container Sprawl Teardown** | System tests spawn a 14-node Docker SSH pool on `ducknet` (`ducker-ak`); downstream consumers rely on heavy Testcontainers rigs for what is natively a standalone user-space KRaft JVM process. |
| **[PostgreSQL](POSTGRESQL.md)** | The Externalization Gap & Unix Socket Isolation | **Ecosystem Externalization Teardown** | Internal Perl TAP harness (`Test::Cluster`) pioneered unprivileged Unix domain socket clusters, but remaining locked in Perl forced downstream consumers into Docker. |
| **[Redis](REDIS.md)** | Native Sentinel Clusters vs. Downstream Mock Drift | **The Synthetic Double Teardown** | Native Tcl suite spawns 10-node Sentinel clusters without virtualization; downstream consumers retreat into drifting doubles (`fakeredis`/`miniredis`) or heavy Testcontainers. |
| **[MariaDB](MARIADB.md)** | Heterogeneous Multi-Product Composition | **The 2017 Grounded Genesis** | Pioneered unprivileged slots, deterministic port arithmetic (`3306 + $wid`), and m4 generation on Travis CI (`sudo: false`) to orchestrate multi-master Galera, MaxScale, and XtraBackup. |
| **[MirrorCache](MIRRORCACHE.md)** | Multi-Tier Distributed Routing & Geo-Topology | **Production Reference** *(Where Grounded Systems Was Matured)* | 4-node subsidiary hierarchy (`mc6..mc9`) instantiated on loopback in unprivileged user space without containers or root. |
| **[OpenSSH](OPENSSH.md)** | Historical Pioneer & Unprivileged Daemon Verification | **Historical Unix Precedent** | 25+ years verifying compiled `sshd`, ciphers, and multiplexing in unprivileged user space via POSIX shell (`regress/test-exec.sh`). |
| **[Gitea](GITEA.md)** | In-Process Captivity & Single-Node Blind Spots | **External Open-Source Teardown** | Package-level global singletons force remote push mirroring tests to mirror *to itself* on the same loopback port (`mirror_push_test.go:49`). |
| **[GitLab](GITLAB.md)** | Multi-Service Federation & Ambient GDK Locks | **The Monolithic Federation Teardown** | Local tests demand an ambient GDK monolith with static ports and in-test Go compilation; full CI verification requires an astounding 184 parallel container runner shards. |
| **[openQA & os-autoinst](OPENQA.md)** | Companion Service Split & Mock Engine Drift | **External Open-Source Teardown** | Worker integration tests mock the test engine via `dummy-isotovideo.sh` dumping static JSON; fullstack tests warn `set FULLSTACK=1 (be careful)`. |
| **[Kubernetes](KUBERNETES.md)** | Infrastructure Kernel Demarcation & Native Host UI Verification | **Scope Demarcation & Layer Boundaries** | Does not qualify in scope for unprivileged grounded slots because full cluster verification requires kernel namespaces, cgroups, root, and CNI/CRI virtualization; by contrast, its official UI (`kubernetes/dashboard`) verifies its frontend suite natively in unprivileged user space using Node.js, Jest, and Cypress without containers. |

---

## Evaluation Framework

Each case study applies a standardized Staff+ architectural audit:

1. **System Profile:** Language runtime, process architecture, and operational dependencies.
2. **Current Verification Topology:** How the project verifies itself today across unit, integration, and CI tiers.
3. **Forensic Code Citations:** Verifiable line-by-line evidence of testing compromises (e.g., in-process socket bypass, global state singletons, heavy container-in-container tax).
4. **First-Class Workbench Presence:** Evaluation of whether the verification environment exists as an autonomous, interactive workbench or remains captive to test runners (Level 0 to Level 3).
5. **The AI Closed-Loop Tax Evaluation (Empirically Estimated):** Measurement of the cognitive, context, and operational tax extracted from autonomous AI agents during automated repair loops, empirically derived from verifiable architectural invariants (see Rubric & Methodology below).
6. **The Three Taxes Paid:**
   * **The Orchestration & Friction Tax:** Heavy container initialization, remote CI dependency gating, and ambient host setup friction.
   * **The Blind Spot Tax:** Multi-node, wire, or edge-case failure modes the current harness structurally cannot exercise.
   * **The Human OpEx Tax:** Senior engineering hours spent babysitting brittle verification tooling.
7. **The Grounded Systems Transformation:** How unprivileged directory slots model the topology cleanly with real binaries and zero sudo.
8. **Executive Scorecard:** Standardized metrics on execution boundary, privilege requirements, topology freedom, workbench presence, harness dependencies, and AI closed-loop tax.

---

## The Workbench Maturity Model

Manifesto II asserts: *"Multi-service integration must not be held captive by monolithic test runners. It must be an autonomous, first-class workbench with zero runtime moving parts."*

We evaluate workbench presence across four discrete maturity levels:

| Tier | Workbench Type | Architectural Characteristics | Developer & AI Agent Reality |
| :--- | :--- | :--- | :--- |
| **Level 0** | **Captive / In-Process** *(e.g., Gitea `go test`)* | The environment exists only as transient memory inside the test runner process. | **Zero Workbench.** Sockets cannot be interrogated; external CLI/curl tools cannot connect; everything evaporates on test completion. |
| **Level 1** | **Disposable Container** *(e.g., `docker run --rm`)* | The environment runs in a virtualized container, but is killed immediately on test completion (`trap cleanup EXIT`). | **Opaque Post-Mortem.** Cannot triage live state after an assertion failure; forced to diagnose blindly from raw text log dumps. |
| **Level 2** | **Ad-Hoc Manual** *(e.g., `./gitea web`)* | Developers can run a standalone daemon locally, but it pollutes the working tree and collides on static ports. | **Unscriptable.** Humans can manually click in a browser, but automated suites cannot orchestrate multi-node topologies. |
| **Level 3** | **First-Class Grounded Workbench** *(e.g., `environ-*` slots)* | Autonomous, directory-scoped slot independent of any test runner. Stays warm on exit and provides executable control wrappers (`$SLOT/start`, `$SLOT/curl`, `$SLOT/sql`). | **Full Parity.** Identical environment for manual human exploration, automated CI assertion, and closed-loop AI agent self-healing. |

---

## The AI Closed-Loop Tax: Evaluation Rubric & Empirical Methodology

Manifesto III asserts: *"The bottleneck in autonomous software engineering has shifted from code generation to automated verification. Granting freedom behind grounded gates requires an O(1) closed feedback loop."*

### Empirical Estimation Methodology

Rather than relying on single-instance synthetic model benchmarks that fluctuate with prompt phrasing, temperature, or LLM version bumps, the **AI Closed-Loop Tax** across these case studies is **empirically estimated from deterministic architectural invariants**:

* **Feedback Loop Autonomy (Self-Containment):** Derived from whether an agent can independently execute and close its verification loop locally against real primitives or is held hostage by heavy orchestrators, remote CI pipelines, or ambient multi-daemon supervisors.
* **Context Window Pollution (Noise Tax):** Calculated from the token volume of standard failure dumps (e.g., thousands of lines of container build logs, Log4j noise, and orchestrator traces vs. targeted 5-line wire assertion diffs).
* **Role Distortion Risk (Sysadmin Trap):** Derived from harness isolation failures—measuring turns where an agent must diagnose port collisions (`EADDRINUSE`), cgroup/volume permissions, or container network timeouts rather than domain code.
* **Post-Failure State Triage (Workbench Parity):** Derived from process lifecycle mechanics—measuring whether sockets survive test completion for live CLI interrogation (Level 3 Warm Workbench) or evaporate on exit, forcing the agent into speculative trial-and-error loops.
* **Verification Gate Integrity (Reward-Hacking Risk):** Derived from code audits of test gating and synthetic doubles (e.g., silent skips via environment variables, incomplete in-memory stubs, or full wire execution).
* **Harness Cognitive Load & Dependency Tax:** Calculated from the architectural footprint and dependencies of the test driver itself—measuring whether tests execute via standard, universal primitives (POSIX shell, standard HTTP/SQL client libraries) or are trapped behind proprietary, monolithic test supervisors (e.g., MTR's 6,255-line Perl driver, custom macro DSLs, or GDK's Go compilation wrappers) requiring heavy auxiliary dependency matrices.

### Operational Tax Rubric

| Dimension | Severe AI Tax (The Anti-Pattern) | Low / Zero AI Tax (Grounded Systems) |
| :--- | :--- | :--- |
| **1. Feedback Loop Autonomy** *(Self-Containment)* | **Captive / Gated:** Execution requires remote CI queues, heavy hypervisors, or complex multi-container orchestrators. Agent context decays. | **Autonomous & Local:** Self-contained unprivileged execution against real local primitives. Immediate, uninterrupted closed loop. |
| **2. Context Window Pollution** *(Noise Tax)* | **50,000+ tokens** of container build layers, systemd notices, and unformatted daemon logs. | **Surgical 5-line diff** of failing wire assertions; zero infrastructure noise. |
| **3. Role Distortion Risk** *(Sysadmin Trap)* | Agent spends reasoning tokens debugging Docker volumes, port collisions, and cgroups. | **Zero runtime moving parts**; agent spends 100% of reasoning budget on domain logic. |
| **4. Post-Failure State Triage** *(Workbench)* | Environment killed on exit; agent forced to guess blindly from stdout post-mortem. | **Level 3 Warm Workbench**; agent runs live `curl`, `psql`, or `cli` against failed state. |
| **5. Verification Integrity** *(Reward Hacking)* | High cheat risk via synthetic mocks (`fakeredis`, `dummy-isotovideo.sh`, silent skips). | **Wire ground truth** on real OS sockets; impossible to reward-hack. |
| **6. Harness Cognitive Load** *(Dependency Tax)* | **Proprietary Monoliths & Toolchain Sprawl:** Massive dependency matrices, custom macro DSLs, or in-test compilation wrappers (Go daemons in Ruby runners). Agent burns turns learning the test framework. | **Standard Primitives & Zero Moving Parts:** Standard POSIX shell wrappers or native HTTP/SQL client libraries. Zero proprietary harness to learn. |

---

## Research Methodology & Transparency

These case studies were produced through collaborative, human-directed architectural research utilizing generative AI code analysis tools to inspect public open-source repository trees.

* **Snapshot Verification:** All forensic code citations (file paths, line numbers, test harnesses, and configurations) were directly inspected and verified against specific public repository checkouts at the time of writing.
* **Upstream Evolution & Nuance:** Large open-source systems evolve rapidly across branches and releases. While these audits strive for technical precision, specific internal test subtleties, newly introduced flags, or alternate configurations in upstream branches may not be fully captured.
* **Continuous Community Refinement:** These documents are intended as constructive architectural discussions, not hostile audits. If you are an upstream contributor or maintainer and notice an outdated citation, evolving pattern, or missed nuance, **pull requests and issues are warmly welcomed** to help refine and update these studies.
