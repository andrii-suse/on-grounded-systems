# Case Study: OpenSSH
## The 25-Year Pioneer of Unprivileged Daemon Verification

> **Repository:** [openssh/openssh-portable](https://github.com/openssh/openssh-portable)  
> **Scale:** Ubiquitous Security Infrastructure powering global remote shell access across Linux, BSD, macOS, and Windows  
> **Primary Evaluation Archetype:** Historical Pioneer / Foundational Unix Precedent & Unprivileged Loopback Daemons  
> **Evaluation Reference:** `openssh-portable/regress/` test driver (`test-exec.sh`)

---

### 1. Executive Summary

When modern software engineering teams justify adopting multi-gigabyte Docker-in-Docker harnesses, heavy virtual machines, or mock libraries, the most common justification is:  
> *“Our service is complex, binds privileged ports, and needs root access. We have no choice but to use containers.”*

**OpenSSH is the ultimate historical counterproof.**

`sshd` is one of the most security-critical, root-owned, PAM-authenticating, multi-process privilege-separated daemons on Earth. Yet for over **25 years**, OpenSSH’s regression test suite (`regress/`) has verified compiled `sshd`, `ssh-agent`, `sftp-server`, and client binaries **entirely in unprivileged user space using plain POSIX `/bin/sh` scripts and dynamic configuration generation.**

An architectural audit of OpenSSH's test suite reveals:
1. **The Precedent:** Real compiled C binaries communicating over real TCP and Unix domain sockets on loopback. Zero mocks. Zero synthetic stubs. Zero Docker.
2. **The Modern Scaling Friction:** Because the harness predates modern directory slot patterns, it relies on a static default port (`PORT=4242`) and a disposable teardown model (`cleanup()` kills `sshd` and deletes temporary keys on exit).
3. **The Grounded Evolution:** OpenSSH demonstrates that Grounded Systems is not a novel modern invention; it is the **rediscovery and formalization of sound Unix engineering principles** that built the internet before the industry fell into the container trap.

---

### 2. Current Verification Architecture

OpenSSH Portable runs its regression suite via `test-exec.sh`, which orchestrates individual test scripts (`regress/*.sh`):

```
┌────────────────────────────────────────────────────────────────────────┐
│                        test-exec.sh (Test Driver)                      │
│   Generates: $OBJ/sshd_config, $OBJ/ssh_config, host keys, user keys   │
└───────────────────────────────────┬────────────────────────────────────┘
                                    │
                         Starts Unprivileged Daemon
                                    │
┌───────────────────────────────────▼────────────────────────────────────┐
│                    Unprivileged sshd (Port 4242)                       │
│    Runs under standard user UID │ Binds loopback │ Custom pidfile      │
└───────────────────────────────────▲────────────────────────────────────┘
                                    │
                         Direct Wire Interaction
                                    │
┌───────────────────────────────────┴────────────────────────────────────┐
│                   Test Scripts (regress/*.sh)                          │
│   connect.sh │ rekey.sh │ multiplex.sh │ forwarding.sh │ proxyjump.sh  │
└────────────────────────────────────────────────────────────────────────┘
```

#### The Zero-Virtualization Invariant
Every test in `regress/` executes genuine wire protocols:
* Host key generation and rotation (`ssh-keygen`).
* Cryptographic key exchange algorithms (`kextype.sh`).
* Connection multiplexing and master control sockets (`multiplex.sh`).
* Remote port and dynamic SOCKS forwarding (`forwarding.sh`, `dynamic-forward.sh`).
* Subprocess pipes and proxy commands (`connect.sh`).

---

### 3. Forensic Code Citations: How OpenSSH Solved It 25 Years Ago

#### A. Direct Wire Connections in 15 Lines of Pure Shell
In `openssh-portable/regress/connect.sh`, OpenSSH verifies direct TCP handshakes and `ProxyCommand` Unix domain socket piping without a single container:

```bash
# openssh-portable/regress/connect.sh (lines 1-17)
tid="simple connect"

start_sshd

trace "direct connect"
${SSH} -F $OBJ/ssh_config somehost true
if [ $? -ne 0 ]; then
	fail "ssh direct connect failed"
fi

trace "proxy connect"
${SSH} -F $OBJ/ssh_config -o "proxycommand $NC %h %p" somehost true
if [ $? -ne 0 ]; then
	fail "ssh proxycommand connect failed"
fi
```

#### B. Dynamic Configuration on Demand
In `regress/test-exec.sh`, rather than mounting pre-baked configuration files from container volumes, the driver generates custom configuration directives tailored specifically to the current user's unprivileged environment:

```bash
# openssh-portable/regress/test-exec.sh
# Binds unprivileged port without root:
if [ ! -z "$TEST_SSH_PORT" ]; then
	PORT="$TEST_SSH_PORT"
else
	PORT=4242
fi
```

The server configuration (`sshd_config`) disables root-only capabilities (such as binding port 22 or strict ownership checks on `/etc/ssh`) while enabling real public-key authentication, key exchange, and ciphers.

---

### 4. First-Class Workbench Presence Audit: Level 1 (Disposable)

Applying the Grounded Systems Workbench Maturity Model to OpenSSH:

* **Level 1 Disposable Workbench:** While OpenSSH runs real binaries on real sockets, its lifecycle is strictly **disposable**. In `regress/test-exec.sh`:
  ```bash
  # regress/test-exec.sh (lines 510-522)
  cleanup ()
  {
      if [ "x$SSH_PID" != "x" ]; then
          kill $SSH_PID
      fi
      if [ "x$SSH_REGRESS_TMP" != "x" ]; then
          rm -rf "$SSH_REGRESS_TMP"
      fi
      stop_sshd
  }
  ```
* **The Failure Reality:** The moment a test script fails, `cleanup()` immediately kills `sshd` and deletes `$SSH_REGRESS_TMP`. 
* **The Post-Mortem Friction:** An engineer or AI agent cannot immediately run `${SSH} somehost` against the failed state. The socket is dead. Triage requires sifting through raw text logs (`$OBJ/failed-sshd.log`) or re-running the test with verbose shell tracing (`sh -x test-exec.sh ...`).

---

### 5. The Three Taxes Paid & Modern Scaling Hurdles

#### 1. The Static Port Collision Trap
Because `test-exec.sh` defaults to static `PORT=4242`, running parallel tests across multiple CPU cores or concurrent CI jobs requires explicit external orchestration of `$TEST_SSH_PORT`. Without deterministic slot arithmetic, concurrent runs on shared machines collide with `EADDRINUSE`.

#### 2. The SUDO Boundary Trap
In `regress/README.regress`:
```
SUDO: path to sudo/doas command, if desired. Note that some systems
	(notably systems using PAM) require sudo to execute some tests.
```
Tests validating PAM integration, user switching (`setresuid`), or `sftp-chroot` fall back to `SUDO=sudo` instead of using modern unprivileged user namespaces (`unshare -Urm`), creating friction on hardened CI runners.

#### 3. The AI Autonomous Agent Tax
* **The Dead Workbench Barrier:** When an autonomous agent attempts to fix a regression in SSH protocol negotiation, the test runner kills the server upon failure. The agent is starved of live introspection tools and must rely solely on stdout log captures.
* **The High-Signal Blessing:** Despite the dead workbench, OpenSSH’s suite is far more agent-friendly than containerized suites like `osc/behave`: tests emit clean return codes and do not suffer from container layer caching or systemd timeouts.

---

### 6. The Grounded Systems Modernization

Grounded Systems takes OpenSSH's 25-year-old unprivileged loopback model and elevates it to a **Level 3 Grounded Workbench**:

```bash
# 1. Directory-Scoped Slot with Collision-Free Port Arithmetic
ssh1=$(environ ssh1)         # Port 18022 (Offset +1)
ssh2=$(environ ssh2)         # Port 18032 (Offset +2)

# 2. First-Class Executable Control Wrappers
$ssh1/start                  # Starts unprivileged sshd
$ssh1/status                 # Verifies socket responsiveness
$ssh1/ssh whoami             # Pre-configured client wrapper using slot's hostkeys

# 3. Clean on Entry, Warm on Exit
# If an assertion fails, sshd remains running for live interactive debugging:
$ssh1/ssh -vvv whoami        # Real-time protocol negotiation triage!
$ssh1/stop
```

#### What Modern Grounded Patterns Add:
1. **Deterministic Concurrency:** Automatic port calculation (`PORT = BASE_PORT + (SLOT_ID * 10)`) allows 16 parallel workers to test OpenSSH without port collisions.
2. **Warm on Exit:** Sockets stay bound after assertion failures, giving developers and AI agents instant, interactive triage.
3. **Multi-Node Topologies:** Seamlessly running `ssh1` and `ssh2` side-by-side unlocks instant multi-hop `ProxyJump` and certificate federation testing without shell script gymnastics.

---

### 7. Architectural Scorecard

| Metric | Modern Container Rig (The Anti-Pattern) | OpenSSH Regress (`test-exec.sh`) | Grounded Slot Harness (`environ`) |
| :--- | :--- | :--- | :--- |
| **First-Class Workbench Presence** | **Level 1 (Disposable Container)**: Heavy image wiped on exit | **Level 1 (Disposable Script)**: Real daemons killed on exit | **Level 3 (Grounded Workbench)**: Autonomous slot warm on exit |
| **Execution Boundary** | Virtualized container / VM hypervisor | **Real compiled C binary over OS sockets** | **Real compiled C binary over OS sockets** |
| **Host Privileges Required** | Mandatory `root` / `sudo` / Docker | **100% Unprivileged user space** *(optional sudo for PAM)* | **100% Unprivileged user space** |
| **Concurrency & Port Safety** | Network namespace bridge isolation | Manual port offset (`$TEST_SSH_PORT`) | **Deterministic Slot Arithmetic** (`port_base.cnf`) |
| **Post-Failure Diagnostics** | `docker logs`, container exec hops | Post-mortem log files (`failed-sshd.log`) | **Warm on Exit** (Live socket interrogation) |
| **AI Closed-Loop Tax** | **Severe Tax** (Container daemon lock-in, image build friction) | **Low Tax** (Clean POSIX signals, but dead workbench on exit) | **Zero Tax** (Clean POSIX wrappers, Level 3 warm triage, zero sudo) |

---

### 8. Architectural Takeaway

OpenSSH proves that the modern obsession with wrapping simple user-space daemons in heavy virtual containers is an unnecessary historical aberration. Twenty-five years of OpenSSH releases have secured the global digital economy using nothing more than unprivileged loopback binaries, dynamic configuration files, and plain POSIX shell scripts. 

Grounded Systems simply takes OpenSSH's proven foundation and provides the directory isolation, collision-free concurrency, and warm workbenches required for the modern multi-core and AI agent era.
