# Case Study: openQA & os-autoinst
## The Distributed Control/Data Plane Split and the "Dummy Engine" Mocking Trap

> **Repositories:** [os-autoinst/openQA](https://github.com/os-autoinst/openQA) & [os-autoinst/os-autoinst](https://github.com/os-autoinst/os-autoinst)  
> **Scale:** Core OS validation infrastructure for openSUSE, SUSE Linux Enterprise, Fedora, and Debian  
> **Primary Evaluation Archetype:** Companion Service Splitting, Mock Engine Drift, and Unprivileged Virtualization Boundaries  
> **Grounded Reference Harness:** [andrii-suse/environ-openqa](https://github.com/andrii-suse/environ-openqa)

---

### 1. Executive Summary

openQA and os-autoinst together form the premier automated operating system testing ecosystem in the Linux world. Unlike standard application test frameworks, openQA validates full operating system images from raw bootloader and kernel initialization to desktop GUI interactions via optical character recognition (OCR) and visual needle matching.

Architecturally, the platform is divided into two companion systems:
* **openQA (The Control Plane):** Handles web UI, PostgreSQL database state, job scheduling, MinIO/S3 asset distribution, real-time WebSockets, and worker management.
* **os-autoinst (The Execution / Data Plane):** The underlying `isotovideo` engine driving QEMU/KVM virtual machines, capturing serial and VNC consoles, matching screen needles, and executing test modules.

An architectural audit of their integration testing strategy reveals **the classic dilemma of companion project boundaries**:
1. To test its scheduler, worker daemons, and web UI in `t/24-worker-*.t`, **openQA mocks out the entire `os-autoinst` engine using a shell script (`dummy-isotovideo.sh`) that writes fake JSON files to disk**.
2. When full end-to-end integration is attempted locally (`openQA/t/full-stack.t`), the test is explicitly gated behind `plan skip_all => 'set FULLSTACK=1 (be careful)'` because it relies on ambient host state and risks colliding with orphaned QEMU instances or active background daemons.
3. The companion Grounded Systems slot harness (**`environ-openqa`**) demonstrates how to model both systems as **co-designed, unprivileged companion slots (`qa` and `ai`)**, enabling deterministic full-stack verification without mocks or ambient host collisions.

---

### 2. Current Verification Architecture

openQA and os-autoinst test their distributed boundary across three distinct tiers:

```
┌────────────────────────────────────────────────────────────────────────┐
│                        openQA (Control Plane)                          │
│     WebUI (Mojolicious) │ Scheduler │ PostgreSQL │ WebSocket Server    │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                         WebSocket / REST API
                                    │
┌───────────────────────────────────▼────────────────────────────────────┐
│                        openQA Worker Daemon                            │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                          Process Execution Loop
                                    │
┌───────────────────────────────────▼────────────────────────────────────┐
│                      os-autoinst (Data Plane)                          │
│        isotovideo │ QEMU / KVM │ Needle Matching │ VNC / Serial        │
└────────────────────────────────────────────────────────────────────────┘
```

* **Tier 1: In-Process Unit Tests (`Test::MockModule`):** Both repositories feature rich unit test suites using Perl's `Test::MockModule` to mock database calls, config readers, and subprocess invocations.
* **Tier 2: Worker Orchestration Tests with `dummy-isotovideo.sh`:** In `openQA/t/`, tests verifying that workers can download assets, claim jobs, and report status run against a synthetic shell script stubbing `isotovideo`.
* **Tier 3: Ambient Full-Stack Test (`openQA/t/full-stack.t`):** A single monolithic script attempts to launch the real WebUI, WebSocket server, worker, and database on host loopback, but warns developers of high failure rates due to ambient daemon and process leaks.

---

### 3. Forensic Code Citations: The Architectural Blind Spots

#### A. The "Dummy Engine" Compromise (`dummy-isotovideo.sh`)
In `openQA/t/dummy-isotovideo.sh`, openQA's worker integration suite mocks out the entire os-autoinst test engine:

```bash
# openQA/t/dummy-isotovideo.sh (lines 11-18)
# create fake test results so the web UI thinks we ran at least one test module successfully and considers
# the test as passed
mkdir -p testresults
echo '[{"category":"dummy","name":"fake","script":"none","flags":{}}]' > testresults/test_order.json
echo '{"dents":0,"details":[],"result":"ok"}' > testresults/result-fake.json
echo '{"current_test":"fake","status":"finished","test_execution_paused":0}' > autoinst-status.json.tmp
mv autoinst-status.json{.tmp,}
```

To validate that the worker can process job lifecycles, openQA replaces the real QEMU/needle-matching engine with a shell script that vomits static JSON structures onto the disk.

#### B. Ambient State & Host Process Collisions (`t/full-stack.t`)
When openQA attempts to verify its stack without synthetic doubles, the test runner immediately encounters ambient host pollution. In the header of `openQA/t/full-stack.t`:

```perl
# openQA/t/full-stack.t (lines 6-11)
# possible reasons why this tests might fail if you run it locally:
#  * the web UI or any other openQA daemons are still running in the background
#  * a qemu instance is still running (maybe leftover from last failed test
#    execution)
```

And at line 62:
```perl
# openQA/t/full-stack.t (line 62)
plan skip_all => 'set FULLSTACK=1 (be careful)' unless $ENV{FULLSTACK};
```

The test author warns developers to *"be careful"* because:
* The test drops existing database schemas (`drop_schema => 1`).
* Unreaped QEMU instances from previous failed runs leave VNC or serial ports locked.
* Ambient background openQA daemons running on standard ports cause unpredictable socket collisions.

---

### 4. First-Class Workbench Presence Audit

Applying the Grounded Systems Workbench Maturity Model:

* **Level 0/1 Captive & Fragile Fullstack:** In `openQA/t/`, integration tests are captive to `prove` or `perl -Ilib`. The fullstack test attempts to launch real daemons, but because it lacks directory-slot containment, any assertion failure leaves zombie QEMU instances, unreaped background WebSockets, and dirty database schemas on the host.
* **The Developer Workaround:** Because running `FULLSTACK=1` locally is intimidating and hazardous to active development environments, developers fall back to running unit tests with `dummy-isotovideo.sh` and delegate full validation to upstream CI runners.

---

### 5. The Three Taxes Paid

#### 1. The Ambient Collision Barrier (The "Be Careful" Trap)
When an integration test requires a warning label (`set FULLSTACK=1 (be careful)`), developers stop running it locally. Every change touching worker-to-engine communication or WebSocket streaming is pushed to remote CI, turning local verification into an asynchronous context switch.

#### 2. The Blind Spot Tax (The Wire WebSocket / Engine Boundary)
`dummy-isotovideo.sh` substitutes live engine execution with static JSON dumps. It completely bypasses:
* Real-time WebSocket backpressure when `isotovideo` streams live console events and image frames.
* Process signal cascades (`SIGTERM`, `SIGKILL`) when a user cancels a running job in the web UI while QEMU is mid-instruction.
* Asset locking and disk cache eviction while `isotovideo` holds active file descriptors on multi-gigabyte ISO images.

#### 3. The AI Autonomous Agent Tax
* **The Zombie Process Trap:** If an autonomous AI agent executes `FULLSTACK=1` and an assertion fails midway, the test runner exits, leaving QEMU daemons and WebSocket listeners bound to ambient ports. When the agent attempts its next iteration, it hits immediate `EADDRINUSE` errors and hallucinates that its code changes broke network binding.
* **Mock Engine Hallucinations:** When an agent inspects `dummy-isotovideo.sh`, it can easily reward-hack the test suite by altering the static JSON schema output rather than fixing underlying worker communication logic.

---

### 6. The Grounded Systems Transformation (`environ-openqa`)

The **[environ-openqa](https://github.com/andrii-suse/environ-openqa)** harness resolves this dilemma by modeling `openQA` and `os-autoinst` as **companion directory slots (`qa` and `ai`)** bound to unprivileged user space:

```bash
# 1. Spin up an unprivileged, isolated openQA control plane
qa1=$(environ qa1)
$qa1/start                     # Starts WebUI, PostgreSQL, Gru scheduler
$qa1/status
$qa1/db/sql '\dt'              # Inspect clean, isolated database tables

# 2. Spin up live worker daemons in the same slot
$qa1/worker1/start
$qa1/worker1/status

# 3. Schedule and run real end-to-end jobs (Zero dummy-isotovideo!)
$qa1/example/start_job
$qa1/client jobs

# 4. Companion os-autoinst execution slot
ai1=$(environ ai1)
$ai1/example/isotovideo        # Executes real isotovideo engine against live assets!
```

#### What This Architecture Solves:
1. **Total Process Hygiene:** All PostgreSQL databases, Mojolicious WebSockets, worker daemons, and `isotovideo` executions run inside `$SLOT_DIR/`. Terminating a slot cleanly stops all child daemons and removes locks without touching ambient host processes.
2. **Deterministic Port Offsets:** Multiple openQA instances (`qa1`, `qa2`) run concurrently without port collisions or database drops.
3. **Clean on Entry, Warm on Exit:** If an end-to-end job fails, `$qa1` stays live. Developers and AI agents can open the web UI at `$($qa1/print_address)`, query database state with `$qa1/db/sql`, or inspect worker logs directly.

---

### 7. Architectural Scorecard

| Metric | openQA Native (`t/24-worker-*.t` & `full-stack.t`) | Grounded Companion Harness (`environ-openqa`) |
| :--- | :--- | :--- |
| **First-Class Workbench Presence** | **Level 1 (Disposable / Fragile)**: Ambient host pollution; zombie processes | **Level 3 (Grounded Workbench)**: Autonomous companion slots (`qa1`, `ai1`) warm on exit |
| **Execution Boundary** | Synthetic shell scripts (`dummy-isotovideo.sh`) | Real `isotovideo` engine communicating with real WebSockets |
| **Host Process Isolation** | Uncontained (Collides with ambient daemons and QEMU) | **100% Directory-Scoped** (Dedicated PIDs, sockets, and ports) |
| **Concurrency & Parallelism** | Single-run only (`FULLSTACK=1 (be careful)`) | **Multi-Slot Concurrent** (`qa1`, `qa2`, `qa3` in parallel) |
| **Privilege Requirements** | User-space with ambient port/DB collisions | **100% Unprivileged user space** |
| **Post-Failure Diagnostics** | Manual process cleanup required; dirty DB | **Warm on Exit** (`$qa1/db/sql`, live WebUI, log wrappers) |
| **AI Closed-Loop Tax** | **Extreme Tax** (Zombie QEMU/WebSocket process leaks, reward-hacking via dummy JSON) | **Zero Tax** (Deterministic POSIX companion slots, wire ground truth) |
