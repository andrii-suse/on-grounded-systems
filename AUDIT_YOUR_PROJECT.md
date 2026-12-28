# Audit Your Own Project: The AI Closed-Loop Tax Assessment
## A Turnkey Prompt for Your Favorite AI Coding Agent

> **Don't take our word for it. Let your own AI coding agent diagnose your repository.**
>
> In 2026, engineering organizations are discovering that the primary rate-limiting step for autonomous coding agents (Gemini CLI, Claude Code, Cursor, Devin, Aider) is not LLM intelligence—it is **verification architecture**. 
>
> If your test suite demands root privileges, hides behind Docker-in-Docker cages, evaporates on exit, or takes 30 minutes in CI, your AI agents will inevitably burn tokens, flail in loops, and hallucinate regressions.

This guide provides a turnkey, standardized prompt that you can paste into your favorite AI agent to **forensically audit your own codebase against Grounded Systems principles and measure your AI Closed-Loop Tax**.

---

## Step 1: Set Up Your Agent Workspace

Open your favorite AI coding agent in a workspace where it has read access to **both** this repository (`on-grounded-systems`) and **your target project**:

```bash
# Example workspace layout
mkdir -p my-audit-workspace && cd my-audit-workspace

# 1. Clone Grounded Systems (for principles, patterns, and rubrics)
git clone https://github.com/andrii-suse/on-grounded-systems

# 2. Clone your project
git clone https://github.com/YourOrg/YourProject

# 3. Launch your CLI agent in this directory
gemini
# or: claude / cursor / aider
```

---

## Step 2: Copy and Run the Audit Prompt

Paste the following prompt directly into your AI coding agent:

```markdown
You are a Staff Systems Architect. You have access to two repositories in this workspace:
1. `on-grounded-systems`: The Grounded Systems architecture manifestos, patterns, and case studies.
2. `YourProject`: The target codebase under evaluation.

Your task is to conduct an objective, forensic architectural audit of `YourProject` against Grounded Systems principles and evaluate its **AI Closed-Loop Tax**.

### Research Steps:
1. Read `on-grounded-systems/MANIFESTO-1.md`, `MANIFESTO-2.md`, `MANIFESTO-3.md`, `PATTERNS.md`, and `CASE_STUDIES_AI_TAX/README.md` to ground your architectural criteria.
2. Inspect `YourProject`'s test architecture: examine its test directories, test runners (e.g. pytest, go test, cargo test, npm test), mock setups, container configurations (Dockerfile, docker-compose.yml, Testcontainers), and CI workflows (e.g. `.github/workflows/`).
3. Identify forensic code citations (file paths and line numbers) demonstrating how tests are executed, where mocks are used, and how external dependencies (databases, caches, queues, third-party APIs) are spun up or simulated.

### Deliverable:
Produce a structured Staff+ Architectural Teardown following the exact format in `on-grounded-systems/CASE_STUDIES_AI_TAX/`:

1. **System Profile:** Language, runtime, operational dependencies, and scale.
2. **Current Verification Topology:** How the project verifies itself across unit, integration, and CI tiers.
3. **Forensic Code Citations:** Specific file paths and line numbers showing testing compromises (in-process socket bypass, heavy container rigs, drifting mocks, or ambient port collisions).
4. **First-Class Workbench Presence Audit:** Classify the project's workbench on the Workbench Maturity Model (Level 0 Captive, Level 1 Disposable Container, Level 2 Ad-Hoc Manual, or Level 3 Grounded Workbench).
5. **The AI Closed-Loop Tax Audit:** Quantify the tax across all 5 dimensions:
   - *Loop Tick Rate (Iteration Latency):* Wall-clock seconds per test run.
   - *Context Window Pollution:* Log noise vs. surgical assertion diffs.
   - *Role Distortion Risk:* Does the agent spend budget debugging Docker/ports/cgroups vs. domain code?
   - *Post-Failure State Triage:* Does live state survive for interactive inspection, or is it dead on exit?
   - *Verification Gate Integrity:* Can the agent reward-hack by altering mocks, or is it evaluated against wire ground truth?
6. **The Grounded Systems Transformation:** Outline how unprivileged directory slots (`environ`) would model this system cleanly on loopback with zero sudo and zero mandatory containers.
7. **Architectural Scorecard:** A side-by-side comparison table of Current Native vs. Grounded Slots.
```

---

## Step 3: Interpret Your Scorecard

Your agent will generate an objective evaluation. Pay special attention to these diagnostic warning signs:

* **If your agent reports Level 0 (Captive Runner):** Your tests only run inside memory (e.g., `ServeHTTP` or in-memory SQLite). Your agents cannot troubleshoot wire failures or multi-node behaviors.
* **If your agent reports Level 1 (Disposable Container / Script):** Your test runner tears down the environment on failure (`trap cleanup EXIT` or `docker-compose down`). Your agents are blind on failure and forced into speculative brute-force mutation loops.
* **If your agent reports High Role Distortion:** Your agent spent multiple turns diagnosing port collisions (`EADDRINUSE`), volume permission errors, or Docker daemon timeouts instead of working on your product features.

---

## Step 4: Contribute Your Teardown

Did your AI agent uncover a compelling architectural case study? 

We actively welcome community case studies! Open a Pull Request to add your project to **`CASE_STUDIES_AI_TAX/`**:
1. Save your agent's generated report as `CASE_STUDIES_AI_TAX/YOUR_PROJECT.md`.
2. Ensure all citations reference public, verifiable open-source code.
3. Add your project to the index table in `CASE_STUDIES_AI_TAX/README.md`.
4. Submit your PR!
