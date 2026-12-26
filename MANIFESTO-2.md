# Manifesto II: In Defense of Grounded Systems
## The Right to Real Primitives in Systems Integration

> ### **No synthetic cocoons. No drifting test libraries. No wall between developers and users.**
>
> We, the undersigned engineers, assert a simple principle:  
> **A multi-service integration harness must never become an alternate reality that separates developers from how real users and operators run the software.**

---

Let us be completely clear about scope:

* **Unit tests belong in-process:** Fast in-memory unit tests (`make test`, `pytest`) are invaluable for verifying domain business logic, data models, and schema validation. Keep them fast, lightweight, and local. But simulating cross-service wire interactions with in-memory mocks should be an exception requiring strong justification, not the default architecture.
* **System tests belong in release packaging:** Heavy deployment tests belong at the end of the release pipeline to verify RPM packaging, systemd hardening, and production deployments.

**This manifesto addresses the missing middle: Functional Systems Integration.**

When services cross process, network, and socket boundaries—like OpenSSH dispatching shells, Git forking hooks, and daemons communicating over Unix domain sockets—modern engineering routinely makes a fatal mistake: it attempts to simulate operating system boundaries using in-memory mocks and sprawling test-runner plugins.

Empirical research on testing practices (such as Spadini et al.) demonstrates that test doubles introduce substantial maintenance debt and behavioral divergence: mocked dependencies risk drifting out of sync with evolving real implementations while production software fails on real wire protocols, serialization schemas, and socket handshakes.

When integration harnesses substitute mocks for real systems, they build a high wall between developers and users:
- The mocked integration suite is 100% green, but the software fails on the wire.
- Developers and operators speak completely different languages—mock fixture objects vs. real CLI commands and wire protocols.
- Teams spend days debugging test runner quirks, signal handling edge cases, and package lockfile churn that have nothing to do with product code.

We ask every project to ground multi-service integration in durable systems primitives:

1. **Ground truth over synthetic mocks:** Real cross-boundary behavior—subprocess forks, Unix domain sockets, and wire-protocol framing—cannot be simulated by in-process mocks. Follow the industry-standard hierarchy formalized in *Software Engineering at Google* (Chapter 13: *Test Doubles*): prefer real implementations whenever dependencies can be run fast and deterministically; use tested fakes when real implementations are infeasible; and treat mock/stub interaction testing as a constrained fallback. Verify systems against real, unmodified binaries (`sshd`, `postgres`, `git`).
2. **Zero dependency treadmill:** An integration harness should not bloat `pyproject.toml`, churn lockfiles, or introduce fragile runtime DSLs. By shifting configuration and path resolution into template generation, runtime execution is stripped of complex shell abstractions—leaving only transparent, direct invocations of system binaries that have decades of backward-compatible stability.
3. **A single lingua franca:** The commands used to diagnose an issue interactively in a terminal must be the exact same grounded primitives that run in automated verification and production troubleshooting (`curl`, `psql`, `git`, `ssh`). When testing harnesses wrap wire interactions in proprietary test-double objects or runner-specific DSLs, operators and developers lose the ability to communicate using shared, executable reality. This lingua franca does not end at the repo boundary: it establishes an invariant operational contract across every codebase that aligns with it, turning heterogeneous multi-service ecosystems into instantly familiar, composable territory.
4. **The warm workbench over boolean wipeouts:** A test runner's job is to compute a boolean and wipe state. An engineer's job is to diagnose and build. When a verification step fails, daemons, sockets, and databases must stay warm and accessible for immediate triage with native tools (`psql`, `curl`).

---

## Empirical Grounding & Precedents

1. **Mock Maintenance Burden & Implementation Coupling**  
   * **Spadini et al. (IEEE/ACM MSR 2017 — *To Mock or Not to Mock? An Empirical Study on Mocking Practices*):** Mining over 2,000 test dependencies and surveying professional developers revealed that keeping mocks synchronized with evolving dependencies is a primary testing challenge—frequently creating a false sense of security where tests pass against divergent mock behavior—while tightly coupling tests to internal implementation details rather than public contracts.
2. **Real Implementations First Hierarchy**  
   * **Google Engineering Practice (*Software Engineering at Google*, O'Reilly):** Formalized the testing mandate (Chapter 13: *Test Doubles*) directing engineers to prioritize real implementations over test doubles wherever dependencies can be run fast and deterministically, noting that overuse of mocking frameworks causes tests to fall out of sync with production code and impedes refactoring.
3. **Multi-Node Failures Manifest at Small Scale**  
   * **Yuan et al. (USENIX OSDI 2014 — *Simple Testing Can Prevent Most Critical Failures*):** An empirical study of 198 production distributed-system failures demonstrating that 98% of catastrophic failures can be reproduced on 3 or fewer nodes (and 84% on no more than 2). Multi-service integration does not require massive cloud clusters; small, multi-instance topologies on a single host catch the overwhelming majority of cross-node wire bugs.

---

*Signed,*  
*Everyone who has ever spent three days debugging their test runner while production was broken on the wire.*

*(See also: **[MANIFESTO-1.md](MANIFESTO-1.md)** — The Right to Debug Outside the Container; **[MANIFESTO-3.md](MANIFESTO-3.md)** — The Right to High-Freedom Automation; **[PATTERNS.md](PATTERNS.md)** — Architectural Patterns)*
