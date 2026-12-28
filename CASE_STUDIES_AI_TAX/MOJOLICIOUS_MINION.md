# Case Study: Mojolicious & Minion
## Full-Stack Socket Realism and the Multi-Repo Database Compatibility Puzzle

> **Repositories:** [mojolicious/mojo](https://github.com/mojolicious/mojo), [mojolicious/minion](https://github.com/mojolicious/minion), & [preaction/Minion-Backend-mysql](https://github.com/preaction/Minion-Backend-mysql)  
> **Scale:** The premier real-time web framework, WebSocket engine, and asynchronous distributed job queue ecosystem in Perl  
> **Primary Evaluation Archetype:** Cross-Repository Ecosystem Gating — Verifying Job Queues Across Competing Database Engines (`Mojo::Pg`, `Minion-Backend-mysql`, `DBD-MariaDB`)  
> **Grounded Reference Harness:** `environ/product/pg/` & `environ/product/ma/`

---

### 1. Executive Summary

Mojolicious and Minion together form the canonical full-stack web and distributed background task processing architecture in modern Perl (analogous to FastAPI + Celery in Python, or Rails + Sidekiq in Ruby). Mojolicious handles high-concurrency HTTP/WebSocket routing, while Minion orchestrates persistent background worker queues, job dependencies, advisory locks, and distributed retries.

An architectural audit of this ecosystem uncovers a powerful contrast and a universal open-source release puzzle:
* **The Web Edge Triumph (`Test::Mojo`):** Unlike Go's `httptest.NewRecorder()` or Python's in-memory `TestClient` (which bypass OS sockets completely), `Test::Mojo` got wire transport right: it binds a real `Mojo::Server::Daemon` to an **ephemeral loopback TCP port (`127.0.0.1:$port`)**, transmitting real HTTP/1.1 requests and bi-directional WebSocket frames directly over the operating system kernel network stack.
* **The "TEST_ONLINE" Silent Skip Trap (`Minion`):** The moment the architecture requires persistent database state (PostgreSQL for `FOR UPDATE SKIP LOCKED` and `LISTEN/NOTIFY`), tests hit an external dependency wall. Across `minion/t/`, every single PostgreSQL test is hard-gated behind `plan skip_all => 'set TEST_ONLINE'`. Running `prove -l` outputs "All tests successful" in bright green while **silently skipping 90% of the integration test suite**.
* **The Cross-Repository Gating Puzzle:** Minion core is maintained separately from downstream drivers like `Minion-Backend-mysql` (powered by `DBD-MariaDB`). When Minion core refactors job locking or heartbeat logic, verifying that release candidates do not break downstream MariaDB and MySQL users requires expensive, slow multi-container Docker matrices.
* **The Grounded Solution:** By spinning up unprivileged PostgreSQL (`environ pg`) and MariaDB (`environ ma`) directory slots in parallel, cross-repository release gating executes in a single 10-line bash script with zero Docker, zero root, and zero skipped tests.

---

### 2. Current Architecture: Edge Realism vs. Storage Gating

The Mojolicious and Minion verification landscape spans three distinct tiers:

```
┌────────────────────────────────────────────────────────────────────────┐
│                        Mojolicious Web Edge                            │
│   Test::Mojo │ Mojo::Server::Daemon bound to 127.0.0.1:$port           │
│   Real HTTP/1.1 framing, keep-alive, and WebSocket sockets             │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                       Job Enqueue & Worker Dispatch
                                    │
┌───────────────────────────────────▼────────────────────────────────────┐
│                  Minion Distributed Task Queue                         │
│   Job dependencies │ Worker heartbeats │ Advisory locks │ Retries      │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
               How to test multiple competing engines?
                                    │
         ┌──────────────────────────┴──────────────────────────┐
         ▼                                                     ▼
┌─────────────────────────────────┐   ┌──────────────────────────────────┐
│ PostgreSQL (Mojo::Pg)           │   │ MariaDB / MySQL (DBD-MariaDB)    │
│ • "set TEST_ONLINE to enable"   │   │ • "Require at least MySQL 8.0"   │
│ • Silently skipped by default!  │   │ • Silently skipped by default!   │
└─────────────────────────────────┘   └──────────────────────────────────┘
```

---

### 3. Forensic Code Citations: The Socket Triumph and the Silent Skip

#### A. Real Loopback Sockets at the Web Edge (`Test::Mojo`)
In `mojo/lib/Mojo/UserAgent/Server.pm`:

```perl
# mojo/lib/Mojo/UserAgent/Server.pm (lines 38-44)
my $server = $self->{server} = Mojo::Server::Daemon->new(ioloop => $self->ioloop, silent => 1);
weaken $server->app($self->app)->{app};
my $port = $self->{port} ? ":$self->{port}" : '';
$self->{port} = $server->listen(["$proto://127.0.0.1$port"])->start->ports->[0];
```

`Test::Mojo` establishes a genuine TCP socket on loopback. Every request exercises the operating system's TCP buffers, connection establishment, and WebSocket framing. It achieves wire realism without Docker or root privileges.

#### B. The "TEST_ONLINE" Silent Skip Trap (`minion/t/pg.t`)
In `minion/t/pg.t`:

```perl
# minion/t/pg.t (line 7)
plan skip_all => 'set TEST_ONLINE to enable this test' unless $ENV{TEST_ONLINE};
```

And in `Minion-Backend-mysql/t/mysql.t`:
```perl
# Minion-Backend-mysql/t/mysql.t (lines 20-22)
my $dbh = DBI->connect($mysqld->dsn(dbname => 'test'));
my $mysqld_version = $dbh->{mysql_serverversion};
$mysqld_version >= 80011 or plan skip_all => 'Require at least MySQL 8.0.11';
```

Because neither project automates unprivileged database daemon provisioning:
* A developer or AI agent running `prove -l` executes only basic in-memory unit tests.
* The entire PostgreSQL test suite (77 KB in `pg.t`, plus `pg_worker.t`, `pg_admin.t`, and `command_job.t`) is **silently skipped**.
* The test runner exits with code `0`. An autonomous agent assumes the codebase is healthy when, in reality, zero database transactions were executed.

---

### 4. The Multi-Repo Compatibility Puzzle: `DBD-MariaDB` & `Minion-Backend-mysql`

In production, Minion is deployed across diverse relational engines:
1. **PostgreSQL (`Mojo::Pg`):** Uses transaction-level advisory locks (`pg_advisory_lock`), `LISTEN/NOTIFY` for instant worker push events, and `FOR UPDATE SKIP LOCKED`.
2. **MariaDB & MySQL (`Minion-Backend-mysql`):** Powered by `DBD-MariaDB`, using session-scoped `GET_LOCK()` / `RELEASE_LOCK()`, interval polling, and MySQL 8.0 / MariaDB 10.6+ row locking.

#### The Upstream Release Hazard:
When `mojolicious/minion` refactors core job state transitions, lock acquisition order, or heartbeat timestamps:
* Upstream CI tests only against PostgreSQL (`TEST_ONLINE`).
* Downstream drivers (`Minion-Backend-mysql`) are maintained in an external repository.
* Verifying that an upstream release candidate does not break downstream MariaDB deployments historically required manual QA, multi-stage Docker pulls, or discovering regressions after release.

#### B. The In-Tree Reusability Wall: Why `t/lib/` Cannot Power Downstream Applications
While the test helpers inside `mojo/t/lib/` and `minion/t/lib/` are lightweight (under 2 KB of simple task definitions), they expose an architectural limitation of in-tree test libraries:
* **Private Walled Gardens:** In-tree `t/lib/` code exists strictly within the private Perl process memory of `prove`. It cannot be invoked by external CLI tools, shell scripts, or other languages.
* **Non-Reusable for Downstream Ecosystems:** When major production systems like **MirrorCache** or **openQA** (both built on Mojolicious and Minion) need to orchestrate their integration test suites, they **cannot reuse `minion/t/lib/` or `mojo/t/lib/`**.
* **The Grounded Contrast:** In contrast to private in-tree Perl helpers, Grounded Systems slot wrappers (`$SLOT/start`, `$SLOT/status`, `$SLOT/curl`, `$SLOT/db/sql`) are:
  1. **Completely Language-Agnostic:** Standard POSIX executables callable from Perl, Python, Go, Node, or bash.
  2. **Cross-Project Composable:** Packaged into `/usr/share/environ.d/` so any downstream application (MirrorCache, openQA, or external CI pipelines) can instantiate identical, unprivileged slots without reinventing test harnesses.
  3. **Autonomous Level 3 Workbenches:** They persist independently of test runners, staying warm on exit for instant interactive triage.

---

### 5. The AI Closed-Loop Tax Audit

Evaluating the impact of the "Silent Skip" trap on autonomous AI agents:

```
┌────────────────────────────────────────────────────────────────────────┐
│             AI CLOSED-LOOP TAX: MINION & MULTI-ENGINE QUEUES           │
├───────────────────────┬───────────────────────┬────────────────────────┤
│ Metric Dimension      │ Default Test Suite    │ Grounded Multi-Slot    │
│                       │ (Silent Skip Trap)    │ (environ pg + ma)      │
├───────────────────────┼───────────────────────┼────────────────────────┤
│ 1. Feedback Autonomy  │ Gated (DB skipped)    │ Autonomous local slots │
├───────────────────────┼───────────────────────┼────────────────────────┤
│ 2. Context Window Tax │ High misleading noise │ Surgical wire diff;    │
│    (Signal vs. Noise) │ ("Passed: 5 skipped") │ zero false positives   │
├───────────────────────┼───────────────────────┼────────────────────────┤
│ 3. Verification Gate  │ CRITICAL REWARD HACK: │ 100% GROUND TRUTH:     │
│    Integrity (Cheat)  │ Agent claims victory; │ Both engines executed; │
│                       │ 0% DB code executed   │ zero skipped tests     │
├───────────────────────┼───────────────────────┼────────────────────────┤
│ 4. Post-Failure State │ None (No database was │ Level 3 Warm Workbench;│
│    Triage Parity      │ even initialized)     │ live $pg/sql & $ma/sql │
└───────────────────────┴───────────────────────┴────────────────────────┘
```

* **The False-Positive Disaster:** An autonomous AI agent tasked with modifying Minion's job retry backoff logic runs `prove -l`. Because `TEST_ONLINE` is unset, the agent receives `All tests successful (6 subtests skipped)` with exit code 0. It declares victory and opens a PR, unaware that its change broke PostgreSQL locking.
* **The Multi-Database Concurrency Trap:** If an agent attempts to fix a deadlock in `Minion-Backend-mysql`, it has no way to reproduce the lock state locally without manual database administration.

---

### 6. The Grounded Systems Modernization: Multi-Repository Compatibility Gating

Grounded Systems bridges both the silent skip trap and the multi-repo compatibility puzzle by provisioning unprivileged PostgreSQL and MariaDB slots side-by-side in user space:

```bash
# 1. Spin up isolated, unprivileged PostgreSQL and MariaDB slots in parallel
pg1=$(environ pg1)      # Unix domain socket (__datadir)
ma1=$(environ ma1)      # Loopback port offset (3307)
$pg1/start && $ma1/start

# 2. Execute Minion's full PostgreSQL integration suite (Zero Silent Skips!)
TEST_ONLINE="postgresql:///$($pg1/print_address)?host=$($pg1/print_socket)" prove -l t/pg.t

# 3. Gate upstream Minion release candidate against downstream MariaDB driver!
$ma1/db/sql 'CREATE DATABASE minion_test;'

PERL5LIB="../minion/lib:$PERL5LIB" \
TEST_ONLINE="mysql://127.0.0.1:$($ma1/print_port)/minion_test" \
prove -Ilib t/mysql.t

# 4. Clean on Entry, Warm on Exit
# If an advisory lock deadlocks, inspect live locks immediately:
$ma1/db/sql "SELECT IS_FREE_LOCK('minion_lock');"
$pg1/stop && $ma1/stop
```

#### What This Architecture Unlocks:
1. **Zero Skipped Tests:** Autonomous AI agents and developers run 100% of integration tests locally out of the box.
2. **Instant Multi-Repo Release Gating:** An upstream Minion maintainer can verify an in-flight release branch against downstream `Minion-Backend-mysql` and `DBD-MariaDB` seamlessly on loopback without Docker Compose.
3. **Dual-Engine Concurrency Parity:** Both PostgreSQL and MariaDB run simultaneously on a single machine without port collisions or elevated privileges.

---

### 7. Architectural Scorecard

| Metric | Native Siloed Suites (`TEST_ONLINE` Unset) | Multi-Container Docker Matrix | Grounded Multi-Slot Harness (`environ pg + ma`) |
| :--- | :--- | :--- | :--- |
| **First-Class Workbench Presence** | **Level 0 (Captive)**: Skipped or in-memory | **Level 1 (Disposable Container)**: Destroyed on exit | **Level 3 (Grounded Workbench)**: Autonomous slots warm on exit |
| **Multi-Engine Gating** | Impossible locally without manual DB admin | Heavy CI orchestration (Docker-in-Docker) | **Single-Script Loopback** (`pg1` and `ma1` parallel slots) |
| **Host Privileges Required** | 100% Unprivileged (at cost of skipping tests) | Mandatory `root` / Docker daemon | **100% Unprivileged user space** |
| **Post-Failure Diagnostics** | None (No server ran) | Container logs | **Warm on Exit** (`$pg1/sql` and `$ma1/sql` live triage) |
| **AI Closed-Loop Tax** | **Severe Tax** (Silent skip false-positives, reward-hacking) | **High Tax** (Container orchestration friction, Docker noise) | **Zero Tax** (100% executed wire tests, Level 3 warm triage) |

---

### 8. Architectural Takeaway

Mojolicious proved that web frameworks do not need to mock network sockets; `Test::Mojo` established that real TCP loopback servers can execute natively on loopback. However, Minion reveals the universal failure of modern database integration: defaulting to the "Silent Skip" trap whenever external daemons are required.

By combining unprivileged PostgreSQL and MariaDB directory slots, Grounded Systems eliminates the silent skip pathology and provides an autonomous release gate that guarantees upstream job queues never break downstream database drivers.
