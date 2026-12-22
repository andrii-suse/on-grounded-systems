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
2. **Zero privilege escalation:** Testing user-space software should never demand `root`, `sudo`, or access to privileged daemon sockets (`/var/run/docker.sock`). Granting test runners access to the Docker socket is functionally equivalent to granting passwordless host root access (CIS Docker Benchmark 5.31; MITRE ATT&CK T1611). In enterprise environments, requiring Docker-in-Docker (`dind`) or privileged socket mounts is a major security liability and frequently forbidden on hardened Kubernetes runners. While rootless container runtimes eliminate the host root escalation hazard, they inherit all the operational opacity of container virtualization: subordinate UID translation quirks, user-mode network proxies (`slirp4netns`), and namespace walls that isolate running processes from standard host diagnostic tools. If a test suite requires root or container daemon orchestration just to launch a database or bind an SSH daemon to a local port, the architecture is broken. Developers and locked-down CI runners must be able to verify multi-service integration 100% unprivileged.
3. **Direct process access:** Developers must be able to run real service binaries under their own unprivileged user, with configs, logs, sockets, and PIDs sitting in a plain directory—ready for `gdb`, `strace`, `tail`, and quick edits without `exec` gymnastics or hypervisor boundary hurdles.
4. **Zero host side effects & orthogonal binary acquisition:** Keeping the local loop simple shouldn't mean polluting `/etc` or `/var`. Runtime state (configs, sockets, data clusters, logs) belongs in clean, directory-isolated slots. Binary acquisition—whether sourced from system packages, user-space package managers, isolated prefixes, or freshly compiled local source trees—is decoupled from test execution, giving developers multi-version flexibility without container runtime overhead.

---

## Empirical Grounding & Precedents

1. **Privilege Escalation via Daemon Sockets**  
   * **CIS Docker Benchmark (Control 5.31 / 5.32) & MITRE ATT&CK (Technique T1611: Container Escape):** Documents that mounting `/var/run/docker.sock` inside testing runners or requiring root daemon execution bypasses user boundaries, allowing unprivileged processes to achieve full host compromise. Testing harnesses must run unprivileged by default.
2. **Debugging Opacity & Kernel Tooling Restrictions**  
   * **Process Tracing & Introspection (`ptrace`, `strace`, `gdb`):** Standard container runtimes apply default `seccomp` profiles and drop `CAP_SYS_PTRACE`, intentionally crippling native process tracing and kernel debugging tools unless containers are granted elevated privileges or complex capability overrides.

---

*Signed,*  
*Everyone who has ever typed `apk add vim strace gdb` inside a dying container at 4:55 PM.*

*(See also: **[MANIFESTO-2.md](MANIFESTO-2.md)** — In Defense of Grounded Systems; **[MANIFESTO-3.md](MANIFESTO-3.md)** — The Right to High-Freedom Automation; **[PATTERNS.md](PATTERNS.md)** — Architectural Patterns)*
