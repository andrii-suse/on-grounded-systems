# Manifesto II: In Defense of Grounded Systems
## The Right to Real Primitives in Systems Integration

> ### **No synthetic cocoons. No drifting test libraries. No wall between developers and users.**
>
> We, the undersigned engineers, assert a simple principle:  
> **A multi-service integration harness must never become an alternate reality that separates developers from how real users and operators run the software.**

---

Let us be completely clear about scope:

* **Unit tests belong in-process:** Fast in-memory unit tests (`make test`, `pytest`) are invaluable for verifying domain business logic, data models, and API schema validation. Keep them fast, lightweight, and local. There should be strong reasoning to use them in straightforward interaction of complex services.
* **System tests belong in release packaging:** Heavy deployment tests belong at the end of the release pipeline to verify RPM packaging, systemd hardening, and production deployments.

**This manifesto addresses the missing middle: Functional Systems Integration.**

When services cross process, network, and socket boundaries—like OpenSSH dispatching shells, Git forking hooks, and daemons communicating over Unix domain sockets—modern engineering routinely makes a fatal mistake: it attempts to simulate operating system boundaries using in-memory mocks and sprawling test-runner plugins.

Large-scale empirical software engineering studies (such as Spadini et al. and Trautsch et al.) demonstrate that in-memory test doubles suffer from inevitable **behavioral drift**: tests remain green against outdated synthetic assumptions while production software crashes on real wire protocols, serialization schemas, and socket handshakes.

When integration harnesses substitute mocks for real systems, they build a high wall between developers and users:
- The mocked integration suite is 100% green, but the software fails on the wire.
- Developers and operators speak completely different languages—mock fixture objects vs. real CLI commands and wire protocols.
- Teams spend days debugging test runner quirks, signal handling edge cases, and package lockfile churn that have nothing to do with product code.

We ask every project to ground multi-service integration in durable systems primitives:

1. **Ground truth over synthetic mocks:** Real cross-boundary behavior—subprocess forks, Unix domain sockets, and wire-protocol framing—cannot be simulated by in-process mocks. Follow the industry-standard hierarchy (*Software Engineering at Google*): **"Real implementation first, fakes second, mocks last."** Verify systems against real, unmodified binaries (`sshd`, `postgres`, `git`).
2. **Zero dependency treadmill:** An integration harness should not bloat `pyproject.toml`, churn lockfiles, or introduce fragile runtime DSLs. By shifting configuration and path resolution into template generation, runtime execution is stripped of complex shell abstractions—leaving only transparent, direct invocations of system binaries that have decades of backward-compatible stability.
3. **A single lingua franca:** The commands used to diagnose an issue interactively in a terminal must be the exact same grounded primitives that run in automated verification and production troubleshooting (`curl`, `psql`, `git`, `ssh`). When testing harnesses wrap wire interactions in proprietary test-double objects or runner-specific DSLs, operators and developers lose the ability to communicate using shared, executable reality.
4. **The warm workbench over boolean wipeouts:** A test runner's job is to compute a boolean and wipe state. An engineer's job is to diagnose and build. When a verification step fails, daemons, sockets, and databases must stay warm and accessible for immediate triage with native tools (`psql`, `curl`).

---

## Empirical Grounding & Precedents

1. **Mock Drift & Test Double Maintenance Debt**  
   * **Spadini et al. (ICSE 2017 & *Empirical Software Engineering*, 2019 — *To Mock or Not to Mock?*):** Mining over 2,000 test suites and surveying professional developers revealed that maintaining mock fidelity against evolving dependencies over time is among the hardest testing challenges, resulting in high coupling and fragile test suites.
2. **Blind Spots of Isolated Unit Tests at Seams**  
   * **Trautsch et al. (*Empirical Software Engineering*, 2020):** Evaluated 38,782 test cases with mutation testing, demonstrating that isolated unit tests systematically miss defects that emerge at integration seams (serialization, protocol handshakes, and state transitions).
3. **Silent Test Bugs & False Negatives**  
   * **Vahabzadeh et al. (ACM FSE 2015 — *An Empirical Study of Bugs in Test Code*):** Analysis of 5,556 test bugs across 211 Apache projects identified flawed test doubles and synthetic fixture setups as primary causes of silent test bugs where suites remain green despite production defects.
4. **Real Implementations First Hierarchy**  
   * **Google Engineering Practice (*Software Engineering at Google*, O'Reilly):** Formalized the testing mandate: *"Real Implementation First, Fakes Second, Mocks Last."* Directs engineers to use real services wherever lightweight and deterministic to eliminate synthetic assumption drift.

---

*Signed,*  
*Everyone who has ever spent three days debugging their test runner while production was broken on the wire.*

*(See also: **[MANIFESTO-1.md](MANIFESTO-1.md)** — The Right to Debug Outside the Container; **[MANIFESTO-3.md](MANIFESTO-3.md)** — The Right to High-Freedom Automation; **[PATTERNS.md](PATTERNS.md)** — Architectural Patterns)*
