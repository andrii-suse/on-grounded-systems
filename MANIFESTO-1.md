# Manifesto I: Against the Epistemic Prison in Software Engineering
## Why "Works in Container" Limits Systems Discovery & Troubleshooting

> ### **No mandatory containers. No mandatory sudo. No host pollution.**
>
> We assert a simple principle:  
> **Containers are a delivery and packaging format—not an epistemic boundary for systems discovery.**

---

We built containers, virtual machines, and declarative packaging to tame deployment complexity. They are indispensable for distribution, dependency bundling, and cross-platform development—especially for engineers on non-Linux workstations who must bridge kernel boundaries.

The mistake is not using containers; the mistake is making them **the only option**.

When an engineering project treats a container runtime—whether by formal mandate or de facto inertia—as the only supported path for verification, it erects an **epistemic prison**. On paper, direct execution may not be forbidden; in practice, as scripts, test harnesses, and CI ossify around container images, the chasm widens until running natively becomes an undocumented, high-friction ordeal. It forces every engineer into the slowest, least transparent common denominator, penalizing those who are willing to explore system boundaries, attach native debuggers, or test edge-case wire behaviors.

The earlier a project invests in container-independent verification, the lower that investment is. Established early, unprivileged directory containment and native wrappers require minimal effort. Deferred, container-coupling debt compounds like interest—hardcoding internal paths, synthetic network bridges, and ambient root permissions—until breaking out of the container feels impossibly expensive.

Lowering this barrier pays dividends far beyond routine test runs: it dramatically lowers the cumulative cost of verifying software across the entire organization, unlocking the countless exploratory attempts that currently never happen because the setup barrier is too intimidating. It actively invites experimentation—empowering anyone who cares, especially operators, security researchers, and contributors outside the direct development team, to investigate anomalies, profile performance, and explore edge cases without asking permission from a monolithic container engine.

When packaging boundaries are confused with discovery environments, troubleshooting and experimentation break down:

* **The High Cost of Hypothesis Testing:** Investigating an upstream patch, profiling under load, or simulating version skew requires fighting image rebuilds, layer caches, and synthetic networking bridges. The friction is so high that engineers stop asking exploratory questions.
* **Sterile Physics & Masked Boundaries:** Packaging environments strip away or artificially simulate real operating system mechanics. Running daemons under containerized ambient authority hides basic file permissions, signal propagation, socket limits, and concurrency timing under synthetic isolation.
* **Diagnostic Blindfolds:** Native inspection tools (`strace`, `gdb`, `perf`, Unix domain sockets) face persistent friction, missing utilities, and permission boundaries across container and hypervisor walls.

---

We ask every project and test harness to uphold four standards:

1. **An available option, never the only option:** Container runtimes and virtual appliances are essential for distribution, deployment, and cross-OS virtualization. But a container must never be the *only* way to run software, execute test suites, or troubleshoot failures. User-space software must remain directly runnable and verifiable as unprivileged processes on plain operating system primitives.
2. **User-space autonomy & zero privilege escalation:** Functional verification of user-space software belongs in user space. If running test environments requires `root`, `sudo`, administrative escalation, or background daemon engines to bind sockets or launch standard services, the architecture is flawed.
3. **Direct process visibility & uninhibited diagnostics:** Sockets, logs, configurations, and PIDs must reside in plain, inspectable directory paths, immediately accessible to the engineer's native shell and diagnostic tools (`gdb`, `strace`, `tail`, profilers) without virtualization friction or container barriers.
4. **Directory containment & zero host pollution:** Escaping the container must not mean polluting `/etc` or `/var`. Runtime state belongs in clean, directory-scoped boundaries, with binary acquisition decoupled from test execution to allow instant verification of in-flight source trees and arbitrary versions.

---

*A container should be an available option, never the only option. Ground your execution. Preserve the right to explore.*

---

*Signed,*  
*Everyone who has ever typed `apk add vim strace gdb` inside a dying container at 4:55 PM.*

*(See also: **[MANIFESTO-2.md](MANIFESTO-2.md)** — In Defense of Grounded Systems; **[MANIFESTO-3.md](MANIFESTO-3.md)** — The Right to High-Freedom Automation; **[PATTERNS.md](PATTERNS.md)** — Architectural Patterns)*
