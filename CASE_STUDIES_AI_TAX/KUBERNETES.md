# Case Study: Kubernetes
## Infrastructure Demarcation and Native Host UI Verification

> **Repositories:** [kubernetes/kubernetes](https://github.com/kubernetes/kubernetes), [kubernetes/dashboard](https://github.com/kubernetes/dashboard)  
> **Reference:** `kubernetes/dashboard` (`modules/web/`, `.github/workflows/frontend.yml`)

---

### 1. General Note: Scope Demarcation

Kubernetes is a distributed cluster orchestration platform operating at the host kernel and infrastructure layer. Full cluster verification requires low-level kernel primitives, elevated privileges, and virtualization (such as KinD, Minikube, or dedicated virtual machine nodes).

As a result, Kubernetes cluster orchestration falls outside the scope of Grounded Systems, which focuses strictly on application-level services running as unprivileged user-space processes over standard operating system sockets.

---

### 2. UI Suite Note: Kubernetes Dashboard

While cluster orchestration requires virtualization, application-layer components in the ecosystem demonstrate native user-space verification. Specifically, the official web interface, **[Kubernetes Dashboard](https://github.com/kubernetes/dashboard)**, verifies its UI suite without containerization or elevated privileges.

Rather than executing browser automation inside container runtimes, the Dashboard's frontend (`modules/web`) executes component and end-to-end tests directly on the host runner in unprivileged user space using **Node.js, Jest, and Cypress**:

* **Unit & Component Tests:** Executed via Jest (`yarn test`).
* **Browser Integration Tests:** Executed via headless Cypress (`yarn cypress:run`).
* **Host CI Pipeline:** Defined in `.github/workflows/frontend.yml`, running directly on the runner host:

Frontend verification runs as standard user-space processes communicating over local loopback sockets (`localhost:4200`), with zero virtualization layers required.
