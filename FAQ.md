# Grounded Systems FAQ

**1. Doesn't "Zero Teardown" mean my test environments will bleed state into each other and get incredibly slow if I have to re-provision before every test?**
No. "Zero Teardown" applies to the *infrastructure* (the daemons, sockets, and ports), ensuring the workbench stays warm for interactive debugging and that the state is preserved on failure. Most modern test suites already have internal "warm modes" and optimizations to handle fast data isolation between individual test cases. You are free to use whatever optimizations matter for your test runner. The focus of Grounded Systems is establishing that warm workbench as a common shared reality for verification, bug reports, and feature design, rather than dictating how your test framework manages its internal data.

**2. If we use predictable port offsets for local testing, won't that cause `EADDRINUSE` collisions when multiple CI jobs run concurrently on a shared runner?**
Grounded Systems advocates for unprivileged execution, not necessarily abandoning network namespaces where they add value. For shared CI environments, Pattern 6 ("Dual-Mode Execution") explicitly supports running the exact same test scripts inside a "golden standard" reference container. This gives you network isolation in CI while preserving the fast, container-free loop locally.

**3. I integrate with external SaaS APIs (Stripe, AWS, Twilio). "Real implementations first" is impossible here. Am I forced to hit production APIs in my tests?**
No. The manifestos explicitly state that real binaries should be used in "95% of cases." Testing boundaries against external, closed-source APIs naturally falls into the 5% where wire-level mocks or fakes are necessary. The goal is to eliminate mocks for *internal* infrastructure (like your database or local services), not to mandate impossible tasks.

**4. If we replace process managers like Docker or systemd with bash wrappers, aren't we just reinventing the wheel and risking resource leaks?**
The manifestos advocate for a *mindset* of isolated, unprivileged lifecycle management, not a strict ban on existing tools. The bash wrappers in the reference implementation are just an example of how minimal this can be. If you want to use rootless `supervisord`, user-level `systemd`, or similar unprivileged process managers, or any other tool that fits the mindset: it should not be a problem.

**5. If we rely on the O(1) test harness to verify AI-generated code, won't the codebase turn into unmaintainable spaghetti or suffer from "reward hacking" as long as the tests pass?**
The goal is to eliminate *line-by-line manual policing*, not all human oversight. Furthermore, humans are notoriously poor at spotting non-functional bugs (like resource leaks or file descriptor exhaustion) merely by reading diffs. A robust O(1) harness and the warm workbench provide mechanical proof that the system works. You still rely on static analysis, linters, secondary AI reviews, and brief human sanity checks to ensure code quality and idiomatic style. The harness frees the human to review for architecture and intent rather than syntax and basic correctness.

**6. Doesn't relying on local host binaries ("Binary Hunger") lead to "works on my machine" bugs if developers have different versions installed?**
The philosophy prioritizes developer freedom and speed. Developers are free to test against a "golden image" (via Dual-Mode Execution) and compare their fast local results to the deterministic CI image whenever they suspect a version mismatch or OS-level quirk. The critical distinction is that they are *not forced* to use the golden image for every iteration. This preserves the sub-second inner loop while keeping the deterministic reference available on demand.

**7. Isn't using `m4` for templating archaic and adding unnecessary complexity to the setup?**
In the reference implementations, `m4` is used purely as a ubiquitous, zero-dependency tool for basic string replacement. The templates themselves are just simple shell wrappers around the standard commands (e.g., `pg_ctl`, `curl`) that developers already use and should be testing anyway. There is no complex macro logic involved; it simply maps dynamic paths (like slot directories or ports) into standard scripts, ensuring the framework remains lightweight without requiring heavy external templating engines.
