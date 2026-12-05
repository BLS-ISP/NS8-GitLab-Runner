# ns8-gitlab-runner

Isolated, horizontally scalable **[GitLab Runner](https://docs.gitlab.com/runner/)** module for **NethServer 8 (NS8)** with rootless Podman execution.

- **GitHub Repository:** [`https://github.com/BLS-ISP/NS8-GitLab-Runner`](https://github.com/BLS-ISP/NS8-GitLab-Runner)
- **Companion GitLab Server Module:** [`https://github.com/BLS-ISP/NS8-GitLab`](https://github.com/BLS-ISP/NS8-GitLab)
- **Container Image:** `ghcr.io/bls-isp/gitlab-runner`
- **NS8 Software Center Repository URL:** `https://raw.githubusercontent.com/BLS-ISP/ns8-nethforge/repomd/ns8/updates/`
- **License:** [GPL-3.0-or-later](LICENSE)

---

## Why Use Dedicated `NS8-GitLab-Runner` Instances?

1. **Multi-Instance & Multi-Node Horizontal Scaling:**
   Install as many `gitlab-runner` instances (`gitlab-runner1`, `gitlab-runner2`, `gitlab-runner3`, …) as your workload demands, and place them on dedicated high-CPU/RAM worker nodes across your NethServer 8 cluster while keeping the GitLab CE server (`gitlab1`) responsive on its own node.
2. **True OS-Level Rootless Security Isolation:**
   Each `gitlab-runner` instance runs under its **own dedicated Linux user and rootless `podman.socket`**. Even if installed on the same NS8 node as `gitlab1`, CI/CD pipeline jobs **cannot access, inspect, or control `gitlab-app`, PostgreSQL, Git repositories, or `passwords.env`**. By default, CI job containers do not even receive the runner user's own Podman socket unless explicitly enabled (`expose_podman_socket`).
3. **Two Flexible Connection Modes:**
   - **Zero-Touch Cluster Mode (`mode: "cluster"`):** Automatically discovers NS8 GitLab (`v1.2.1+`) instances in the cluster (`srv/http/gitlab`) and requests a fresh `glrt-...` instance runner authentication token via `create-runner-token` (`gitlab@any:runneradm`) with zero copy-pasting. Colocated instances on the same NS8 node communicate directly over host loopback (`10.0.2.2`), bypassing Hairpin NAT and self-signed TLS issues. Cloning (`clone-module`) a cluster runner automatically registers a distinct runner token for the new instance!
   - **Manual URL & Token Mode (`mode: "manual"`):** Connect to **group runners**, **project-specific runners**, external self-hosted GitLab servers, or **`https://gitlab.com`** using either a `glrt-...` runner authentication token or a legacy registration token (automatically exchanged via `/api/v4/runners`), with optional 1-click self-signed TLS certificate trust (`tls_skip_verify`).
4. **Per-Instance Resource & Executor Controls in the NS8 Web UI:**
   Configure job concurrency (`1`–`64`), default container image, pull policy, per-job vCPU and RAM limits, `/dev/shm` size, Podman socket pass-through for container builds, custom trusted Root CA certificates, and persistent `[runners.docker]` `config.toml` overrides.

---

## Install via NethServer 8 Software Center UI

1. Open **NethServer 8 Cluster Admin UI → Software center → Settings → Software repositories → Add repository**:
   - **Name:** `bls-isp`
   - **URL:** `https://raw.githubusercontent.com/BLS-ISP/ns8-nethforge/repomd/ns8/updates/`
   - **Status:** Enabled
2. Open **Software center**, find **GitLab Runner**, click **Install**, and choose the target NS8 cluster node (e.g. your high-CPU worker node).
3. Repeat **Install** to deploy additional parallel runner instances (`gitlab-runner2`, `gitlab-runner3`, …).

---

## Install & Configure via CLI

```bash
add-module ghcr.io/bls-isp/gitlab-runner:1.0.3 1
```

### Example A — Zero-Touch Registration with Cluster `gitlab1`

```bash
api-cli run module/gitlab-runner1/configure-module --data '{
  "mode": "cluster",
  "gitlab_instance": "gitlab1",
  "runner_description": "NS8 High-CPU Runner (Node 2)",
  "runner_tags": "linux,podman,high-cpu",
  "run_untagged": true,
  "protected_only": false,
  "concurrent": 8,
  "check_interval": 3,
  "default_image": "docker.io/library/alpine:latest",
  "pull_policy": "if-not-present",
  "expose_podman_socket": false,
  "privileged": false,
  "job_memory_limit": "4g",
  "job_cpu_limit": "4",
  "shm_size_mb": 512
}'
```

### Example B — Group / Project / External GitLab (`glrt-...` Token)

```bash
api-cli run module/gitlab-runner1/configure-module --data '{
  "mode": "manual",
  "gitlab_url": "https://gitlab.com",
  "runner_token": "glrt-YOUR_RUNNER_AUTHENTICATION_TOKEN",
  "runner_description": "NS8 Dedicated Project Runner",
  "concurrent": 4,
  "default_image": "docker.io/library/alpine:latest",
  "pull_policy": "if-not-present",
  "expose_podman_socket": false,
  "privileged": false,
  "shm_size_mb": 256
}'
```

---

## Architecture, Volumes & Secrets

| Volume / Path | Container Mountpoint | Description | Included in Backup |
|---|---|---|---|
| `volumes/gitlab-runner-config` | `/etc/gitlab-runner` | Rendered `config.toml` (mode `0600`) and `certs/ca.crt` | Yes |
| `volumes/gitlab-runner-cache` | `/cache` | Ephemeral CI/CD job cache volume (selectable disk in NS8) | No |
| `state/passwords.env` | — | `RUNNER_TOKEN` (`glrt-...`) and Base64 `CUSTOM_CA_CERT_B64` (mode `0600`, never stored in Redis) | Yes |
| `state/runner-custom.toml` | — | Optional custom `[runners.docker]` TOML directives (mode `0600`) | Yes |
| `state/environment` | — | Non-secret runner scaling & executor settings | Yes (implicit) |

---

## Testing

```bash
./test-module.sh <NODE_ADDR> ghcr.io/bls-isp/gitlab-runner:1.0.3
```

---

## Data Privacy & Terms

- **100% Self-Hosted Execution:** All CI/CD job containers, build caches, and runner credentials remain on your NethServer 8 node inside the isolated rootless module user (`gitlab-runnerN`).
- **License:** Distributed under the **GNU General Public License v3.0 or later (`GPL-3.0-or-later`)** without warranty of any kind. See [`LICENSE`](LICENSE).
- **Support & Issues:** [GitHub Issues](https://github.com/BLS-ISP/NS8-GitLab-Runner/issues) or [NethServer Community Forum](https://community.nethserver.org/).
