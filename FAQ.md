# Grounded Systems FAQ

**1. Doesn't "Zero Teardown" mean my test environments will bleed state into each other and get slow?**
No. Grounded Systems establishes a clear lifecycle contract: **Clean on Entry, Warm on Exit**.
* **On Entry (Isolation):** Each test run or test suite is responsible for establishing its clean data slate—whether by having the slot generator re-initialize a fresh directory (`pg=$(environ pg1)`), or by using standard test runner database isolation (e.g., dropping/recreating schemas, truncating tables, or using transactional rollbacks).
* **On Exit (Interactive Workbench):** When a test finishes (pass or fail), daemons are not killed and directories are not wiped. Sockets, databases, and logs remain live and warm. If an assertion fails, the developer or agent can immediately inspect the failure with native tools (`$SLOT/sql`, `$SLOT/curl`, live logs) without having to reproduce from scratch.
* **In CI Workflows:** In headless CI pipelines where interactive terminals are not attached, test runners can exit immediately on failure (fail-fast), and the CI workflow simply archives the slot directory (`$SLOT/log/`, runtime configs, and data) as build artifacts for post-run triage.

**2. If we use predictable port offsets for local testing, won't that cause `EADDRINUSE` collisions when multiple CI jobs run concurrently on a shared runner?**
No. Grounded Systems achieves complete concurrency without requiring container runtimes:
* **Unique Per-Run Slot Roots:** Each concurrent test run sets its own dedicated working directory root (e.g., `WORK_DIR=/tmp/job-$CI_JOB_ID`), completely isolating configs, locks, and data paths.
* **Unix Domain Sockets by Default:** Because Unix domain sockets live in the filesystem namespace under the per-run root (`/tmp/job-$CI_JOB_ID/pg.sock`), concurrent jobs never suffer network port collisions.
* **Safe TCP Port Allocation:** When services must bind to TCP, jobs either assign deterministic worker offsets based on the runner index (`PORT = BASE_PORT + (WORKER_INDEX * OFFSET)`), or bind dynamically to ephemeral port 0 and publish the bound port via `$SLOT/print_address`.
* **Optional Container Isolation:** If your team already runs CI inside containerized runners, Pattern 6 ("Dual-Mode Execution") runs the exact same unprivileged test scripts inside the container's network namespace. Containers are an available option for network namespaces, not a mandatory prerequisite for concurrency.

**3. I integrate with external SaaS APIs (Stripe, AWS, Twilio). "Real implementations first" is impossible here. Am I forced to hit production APIs in my tests?**
No. Grounded Systems focuses on **internal service infrastructure**—your databases, API gateways, cache daemons, message brokers, and peer services that your team owns, compiles, and can execute as real binaries. Testing boundaries against proprietary, closed-source third-party cloud APIs is naturally where wire-level stubs, recording proxies, or tested fakes belong. The goal is to eliminate synthetic mocks for software you control, not to mandate running proprietary cloud SaaS locally.

**4. How does Grounded Systems compare to Testcontainers?**
Testcontainers is a popular approach for managing containerized service dependencies in tests. While useful for heterogeneous environments where local binaries are not installed, it introduces distinct architectural trade-offs:
* **Familiar Tooling & Direct Access:** Testcontainers isolates services behind container boundaries, separating processes from the developer's native shell, aliases, and direct profiling or debugging tools (`gdb`, `strace`, `valgrind`). Grounded Systems keeps daemons in local user-space directories where native tools interact directly.
* **Unprivileged Execution:** Testcontainers relies on an external container runtime engine. Grounded Systems requires only standard user-space binaries and POSIX utilities, executing cleanly on locked-down environments without administrative privileges or background management engines.

**5. How does Grounded Systems compare to Nix or Devbox?**
Nix and Grounded Systems are natural complements:
* **What Nix solves:** Nix excels at hermetic, reproducible binary acquisition without container virtualization. It solves the *"how do I get PostgreSQL 16 on my workstation without polluting `/usr`"* problem cleanly.
* **What Grounded Systems solves:** Grounded Systems defines how those binaries are orchestrated at runtime: isolated instance slots, deterministic port/socket binding, unprivileged control wrappers, and the warm workbench lifecycle.
You can use Nix to supply the underlying binaries, and use Grounded Systems slot patterns to run and debug multi-service integration suites.

**6. How does Grounded Systems compare to Devcontainers?**
Devcontainers standardize developer toolchains and editor extensions inside a container. They work seamlessly alongside Grounded Systems:
* A devcontainer can serve as the "golden reference environment" (Pattern 6: Dual-Mode Execution).
* Grounded Systems slot wrappers run unprivileged *inside* that devcontainer, allowing developers to spin up multiple PostgreSQL, Nginx, or Redis slots without needing elevated privileges or nested container runtimes.

**7. If we replace process managers like Docker or systemd with bash wrappers, aren't we just reinventing the wheel and risking resource leaks?**
The manifestos advocate for a *mindset* of directory-isolated, unprivileged lifecycle management, not a strict ban on existing tools. The shell wrappers in the reference implementation demonstrate how minimal and dependency-free this pattern can be using standard POSIX utilities. If your team prefers using rootless `supervisord`, user-level `systemd --user`, or language-native process managers, that fits the grounded philosophy completely.

**8. If we rely on automated harnesses to verify AI-generated code, won't the codebase suffer from "reward hacking" or subtle architectural drift?**
The goal is to eliminate *O(n) line-by-line manual code policing*, not human oversight. Humans are notoriously poor at catching concurrency flaws, wire framing errors, or resource leaks merely by reading large text diffs. Software will always have problems. The mindset is to shift investment into convenient ways to reproduce problems and prove that software works in particular scenarios. This frees human reviewers to focus their cognitive budget strictly on **high-blast-radius boundaries**: architectural alignment, public API contracts, security policies, and test suite integrity (ensuring agents do not loosen assertions or skip tests to achieve a green run).

**9. Doesn't relying on local host binaries ("Binary Hunger") lead to "works on my machine" bugs if developers have different versions installed?**
Grounded Systems decouples binary acquisition from test execution. Developers are free to test against a "golden image" (via Dual-Mode Execution) and compare their fast local results to the deterministic CI image whenever they suspect a version mismatch or OS-level quirk. The critical distinction is that they are *not forced* to pay container virtualization taxes for every routine iteration. This preserves the sub-second inner loop while keeping the deterministic reference available on demand.

**10. Isn't using `m4` for templating archaic and adding unnecessary complexity?**
In the reference implementation (`environ`), `m4` is used purely as a ubiquitous, zero-dependency tool for basic string replacement. The templates themselves are simple wrappers around the standard commands (`pg_ctl`, `nginx`, `curl`) that developers already use. There is no complex macro programming involved; it simply injects dynamic runtime paths (such as slot directories and ports) into plain shell scripts, ensuring the harness remains lightweight without requiring heavy external dependencies.

**11. My team uses macOS or Windows laptops. Does Grounded Systems require everyone to switch to Linux?**
No. Grounded Systems is an architectural pattern, not an operating system mandate:

* **For native Windows or macOS development:** The pattern works directly on the host OS—confining service instances to isolated directory slots using unprivileged control wrappers (e.g. PowerShell scripts on Windows or shell scripts on macOS) and communicating via loopback ports, Unix sockets, or named pipes, completely free of container runtimes or administrative elevation.
* **For Linux-targeted services developed on macOS or Windows:** Using a lightweight virtual machine or devcontainer (WSL2, OrbStack, Lima) is a standard way to bridge kernel boundaries. The crucial distinction is what happens inside that environment: instead of running nested container runtimes and synthetic bridge networks, services run directly as unprivileged directory slots (`pg1/`, `ng1/`).

Developers on any host platform retain sub-second daemon startup, direct access to logs and sockets, and the freedom to inspect and test arbitrary topologies without container-in-container friction.
