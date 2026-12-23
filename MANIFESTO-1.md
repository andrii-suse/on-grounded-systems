# Manifesto I: The Right to Debug Outside the Container
## In Defense of Unprivileged Workstations & Direct Process Access

> ### **No mandatory containers. No mandatory sudo. No host pollution.**
>
> We, the undersigned engineers, assert a simple principle:  
> **Containers are a delivery and runtime isolation tool—not a mandatory debugging environment.**

---

Some debugging problems—like packaging dependencies, cgroup limits, and systemd container hardening—genuinely belong inside containers. But a container should never be the default tax for straightforward functional systems integration. In 95% of cases, cross-product functionality and multi-daemon wire protocols should be effortlessly verifiable directly on a pre-setup workstation.

When containers are forced into the inner development loop, straightforward systems integration becomes an opaque chore. Developers lose direct visibility into running processes, file descriptors, and runtime state—trapped behind layer rebuilds, `docker exec` gymnastics, and synthetic networking bridges for tasks that require nothing more than a plain directory and an unprivileged port.

We ask every project and test pipeline to uphold four standards:

1. **Optional reference, not mandatory runtime:** Defining a deterministic way to build a golden reference container or declarative environment is essential for dependency packaging and CI parity. But spinning up a container runtime must never become a mandatory prerequisite to run verification scenarios, execute test suites, or debug functional integration locally.
2. **Zero privilege escalation:** Running and debugging your own software shouldn't force elevated privileges. If a test suite requires `root`, `sudo`, or administrative privileges just to launch a database, bind an SSH daemon, or start a web server on a local port, the architecture is broken. Testing user-space software belongs in user space. Developers and locked-down CI runners alike must be able to verify multi-service integration 100% unprivileged.
3. **Direct process access & familiar environments:** Having the option to debug in a familiar, customized environment saves a developer time and mental bandwidth. Developers must be able to run real service binaries under their own unprivileged user, using their own shell configurations, aliases, and diagnostic tools—with configs, logs, sockets, and PIDs sitting in a plain directory ready for `gdb`, `strace`, `tail`, and live inspection without virtualization friction or boundary hurdles.
4. **Zero host side effects & orthogonal binary acquisition:** Keeping the local loop simple shouldn't mean polluting `/etc` or `/var`. Runtime state (configs, sockets, data clusters, logs) belongs in clean, directory-isolated slots. Binary acquisition—whether sourced from system packages, user-space package managers, isolated prefixes, or freshly compiled local source trees—is decoupled from test execution, giving developers multi-version flexibility without container runtime overhead.

---

*Signed,*  
*Everyone who has ever typed `apk add vim strace gdb` inside a dying container at 4:55 PM.*

*(See also: **[MANIFESTO-2.md](MANIFESTO-2.md)** — In Defense of Grounded Systems; **[MANIFESTO-3.md](MANIFESTO-3.md)** — The Right to High-Freedom Automation; **[PATTERNS.md](PATTERNS.md)** — Architectural Patterns)*
