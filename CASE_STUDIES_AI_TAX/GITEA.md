# Case Study: Gitea
## In-Process Captivity, Package Singletons, and the "Mirroring to Yourself" Blind Spot

> **Repository:** [go-gitea/gitea](https://github.com/go-gitea/gitea)  
> **Scale:** 45,000+ GitHub Stars, 1,000+ Contributors, Multi-tenant Git Forge  
> **Primary Evaluation Archetype:** In-Process Captive Runner & Static 1-Node Topology Cage  
> **Grounded Reference Harness:** [andrii-suse/environ-gitea](https://github.com/andrii-suse/environ-gitea)

---

### 1. Executive Summary

Gitea is an exceptionally popular, lightweight, single-binary Git forge built in Go. From a developer experience standpoint, it has many strengths: single-binary compilation, embedded SQLite support for local development, and fast in-memory unit tests.

However, an architectural audit of Gitea's integration test suite reveals **the classic dilemma of in-process test captivity**:
* Over 90% of Gitea's "integration tests" do not run against an operating system process; they invoke routing logic in memory via `testWebRoutes.ServeHTTP()`.
* Package-level global configuration singletons (`setting.AppURL`, `setting.HTTPPort`) structurally prohibit running more than one Gitea instance inside the Go test runner.
* Because multi-node execution is impossible in-process, tests for distributed features resort to synthetic compromises—most notably, **verifying remote push mirroring by having Gitea mirror to itself on the same loopback port** (`mirror_push_test.go:49`).
* When true end-to-end multi-service tests are run in CI, the pipeline relies on heavy, multi-container Docker orchestration (`postgres`, `ldap`, `minio`, `elasticsearch`), imposing heavy container orchestration friction.

---

### 2. Current Verification Architecture

Gitea verifies itself across three disconnected tiers:

```
1. Developer "Play" Mode:        2. Automated Integration:      3. CI Pipeline:
   (Ad-Hoc & Messy)                 (Synthetic & Captive)          (Heavy & Complex)

   ┌───────────────────────┐        ┌───────────────────────┐      ┌────────────────────────┐
   │ ./gitea web           │        │ go test               │      │ GitHub Actions         │
   │ (Runs in source tree, │        │ testWebRoutes.        │      │ 4 Docker containers:   │
   │  pollutes git checkout│        │   ServeHTTP()         │      │ Postgres, MinIO, LDAP, │
   │  with data/ & custom/)│        │ (In-memory, no wire)  │      │ Elasticsearch          │
   └───────────────────────┘        └───────────────────────┘      │ Multi-container Docker │
                                                                   └────────────────────────┘
```

#### The In-Memory Handler Loop
In `tests/integration/integration_test.go`, integration tests do not communicate over TCP sockets. Instead, they construct mock requests and dispatch them in-memory:

```go
// tests/integration/integration_test.go (line 284)
func MakeRequest(t testing.TB, rw *RequestWrapper, expectedStatus int) *httptest.ResponseRecorder {
    ...
    testWebRoutes.ServeHTTP(recorder, req)
    ...
    return recorder
}
```

This avoids external server startup overhead and allows fast execution of pure HTTP routing logic. Real database engines (SQLite, PostgreSQL, or MySQL) are initialized via fixtures (`unittest.InitFixtures()`), so Gitea largely avoids ORM/SQL mock drift.

However, because the server is not a standalone operating system process, it operates in a simulated transport vacuum.

---

### 3. Forensic Code Citations: The Architectural Blind Spots

#### A. The "Mirroring to Yourself" Compromise
In production, Git mirroring is inherently a multi-node distributed operation: Gitea Instance 1 pushes commits, LFS objects, and metadata over the network to Gitea Instance 2 (or an external GitLab/GitHub host).

In Gitea's test suite (`tests/integration/mirror_push_test.go`), because the test runner cannot instantiate a second Gitea daemon, it configures remote push mirroring to target **itself**:

```go
// tests/integration/mirror_push_test.go (lines 49-50)
pushMirrorURL := fmt.Sprintf("%s%s/%s", u.String(), url.PathEscape(user.Name), url.PathEscape(mirrorRepo.Name))
testCreatePushMirror(t, session, user.Name, srcRepo.Name, pushMirrorURL, user.LowerName, userPassword, "0")
```

`repoA` mirrors to `repoB` on the exact same loopback port, sharing the exact same process space, global settings, database connection pool, and local filesystem.

#### B. Package-Level Global Singletons Lock the Topology
Why does the test suite mirror to itself? Because Gitea's architecture binds configuration to global variables in `modules/setting`:

```go
// modules/setting/setting.go
var (
    AppURL        string
    AppSubURL     string
    HTTPPort      string
    RepoRootPath  string
    ...
)
```

#### C. Workbench Presence Audit: The Level 0 / Level 2 Split
Gitea exhibits a strict architectural divide between manual play and automated testing:
* **In Automated Testing (Level 0 Captive):** The runtime exists only as an in-memory memory structure inside `go test`. Developers and autonomous agents cannot run exploratory `curl` commands, attach debuggers to live ports, or inspect SQL state after a failure; everything evaporates on test exit.
* **In Manual Development (Level 2 Ad-Hoc):** Running `./gitea web` launches a real server, but pollutes the working tree with `data/` and `gitea.db`, collides on static port 3000, and cannot be scripted or orchestrated into multi-node topologies.
* **The Result:** There is zero parity between how developers explore the system and how tests verify it.

---

### 4. The Three Taxes Paid

#### 1. The Orchestration & Friction Tax
Because local integration tests run in-memory against SQLite, full multi-service validation is deferred to GitHub Actions (`.github/workflows/pull-db-tests.yml`). 

The CI matrix boots four external Docker service containers (`postgres:14`, `gitea/test-openldap`, `bitnamilegacy/minio`, `elasticsearch:8.19.21`). Managing containerized services and running extensive migration suites under virtualization requires elevated daemon privileges, virtual bridge network configuration, and complex service synchronization across containers.

#### 2. The Blind Spot Tax (Wire and Distributed Catastrophes)
Testing distributed features on a single node sharing one memory space leaves critical production failure domains completely blind:
* **Network Partitioning & Dropped Packets:** What happens when an external push mirror connection drops mid-way through a 2GB Git LFS packfile?
* **Authentication Expiration & Key Rotation:** How does Gitea handle target mirror HTTP 401/403 renegotiation without deadlocking its internal worker queue?
* **Federation & Version Skew:** How does Gitea v1.22 federate (ActivityPub) or push mirror to Gitea v1.23?
* **Transport Realities:** In-process `ServeHTTP()` tests are completely blind to reverse proxy buffering (Nginx/Caddy), chunked HTTP/2 framing, and TLS handshake timeouts.

#### 3. The AI Autonomous Agent Tax
* **The Dead Workbench on Exit:** When an in-memory `go test` completes, the test runtime vanishes. An autonomous AI agent attempting to fix a bug receives only a post-mortem error string. It cannot run exploratory `curl`, `git clone`, or database inspection commands against the failed state.
* **Working Tree Pollution:** When an agent attempts to run Gitea manually via `./gitea web`, the daemon pollutes the git working tree with `data/`, `custom/`, and `gitea.db`, causing subsequent git status and diff operations to hallucinate state changes.

---

### 5. The Grounded Systems Transformation (`environ-gitea`)

The **[environ-gitea](https://github.com/andrii-suse/environ-gitea)** slot harness demonstrates how Grounded Systems breaks Gitea out of this captive prison without requiring Docker, root permissions, or complex orchestration frameworks:

```bash
# 1. Unprivileged Directory Slots: Real binaries on real sockets
gt=$(environ gt ~/mygiteasrc)
$gt/start
$gt/status

# 2. First-Class Control Wrappers & Interactive Warm Diagnostics
$gt/admin/create
$gt/bob/create
$gt/db/sql 'SELECT id, name, num_watches FROM repository;'

# 3. Dynamic Multi-Node Topologies (Testing Real Mirrors on Loopback)
gt1=$(environ gt1 ~/mygiteasrc)   # Primary node bound to port 18000
gt2=$(environ gt2 ~/mygiteasrc)   # Mirror target bound to port 18001
$gt1/start
$gt2/start

# Configure real wire push mirror from Node 1 to Node 2
$gt1/curl -X POST /api/v1/repos/MyOrg/RepoA/push_mirrors \
    -d "remote_address=http://localhost:18001/MyOrg/RepoB.git"

# Grounded Chaos Verification:
$gt2/stop                                    # Simulate peer outage
git -C /tmp/local-clone push origin main      # Push commit to Node 1
$gt1/curl /api/v1/repos/MyOrg/RepoA/push_mirrors | grep "status.*retrying"
$gt2/start                                   # Recover peer node
# Assert wire convergence and automatic queue recovery!
```

#### What This Unlocks:
1. **Zero Source Tree Pollution:** All databases, git repositories, and configs reside strictly in isolated slot directories (`gt1/`, `gt2/`), keeping the source checkout 100% pristine.
2. **True In-Flight Binary Verification:** Developers and AI agents compile Gitea (`go build`) and immediately test their modified binary in a live multi-node environment.
3. **Clean on Entry, Warm on Exit:** If an assertion fails, the daemons stay live. An agent or engineer can immediately inspect database rows (`$gt/db/sql`) or test endpoints (`$gt/curl`) to diagnose the exact root cause.

---

### 6. Architectural Scorecard

| Metric | Gitea Native (`tests/integration/`) | Grounded Harness (`environ-gitea`) |
| :--- | :--- | :--- |
| **First-Class Workbench Presence** | **Level 0 (Captive)**: In-memory simulation; evaporates on test exit | **Level 3 (Grounded Workbench)**: Autonomous directory slot with `$gt/start`, `$gt/curl`, `$gt/db/sql` |
| **Execution Boundary** | In-process synthetic `ServeHTTP()` | Real standalone binary over OS sockets |
| **Host Privileges Required** | Rootless local; Docker services in CI | **100% Unprivileged user-space (Zero sudo)** |
| **Topology Freedom** | **Strictly 1 Node** (Self-mirroring compromise) | **Arbitrary Multi-Node** (`gt1`, `gt2`, `gt3` on loopback) |
| **Post-Failure Diagnostics** | None (Runtime destroyed on test exit) | **Warm on Exit** (`curl`, `git`, `$gt/db/sql` live triage) |
| **AI Closed-Loop Tax** | **Severe Tax** (In-process captivity; Level 0 zero post-failure triage) | **Zero Tax** (Wire ground truth, warm Level 3 triage, multi-node loopback) |
