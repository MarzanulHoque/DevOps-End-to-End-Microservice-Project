# DevOps End-to-End Microservice Project

Taking a 14-service, 9-language e-commerce application from source code to cloud-ready infrastructure. Each step follows written production rules and adds the matching security controls.

![Docker](https://img.shields.io/badge/Docker-multi--stage-2496ED?logo=docker&logoColor=white)
![Compose](https://img.shields.io/badge/Compose-24_containers-2496ED?logo=docker&logoColor=white)
![OpenTelemetry](https://img.shields.io/badge/OpenTelemetry-traces%20%7C%20metrics%20%7C%20logs-425CC7?logo=opentelemetry&logoColor=white)
![Terraform](https://img.shields.io/badge/Terraform-AWS%20VPC%20%2B%20EKS-844FBA?logo=terraform&logoColor=white)
![AWS](https://img.shields.io/badge/AWS-EKS%201.36-FF9900?logo=amazonwebservices&logoColor=white)
![Kubernetes](https://img.shields.io/badge/Kubernetes-next-326CE5?logo=kubernetes&logoColor=white)

The application is the [OpenTelemetry Astronomy Shop](https://github.com/open-telemetry/opentelemetry-demo), a realistic polyglot microservice system. **The DevOps work in this repository is my own:** Dockerfiles, Compose stack, observability setup, Terraform and security hardening.

---

## At a glance

| | |
|---|---|
| **Services** | 14 microservices in 9 languages (Go, Java, Kotlin, C#, C++, Rust, Python, Ruby, PHP, Node.js/Next.js) + Envoy, nginx, Kafka, Valkey, flagd |
| **Containers** | 19 for the app, 24 with the observability stack |
| **Communication** | gRPC, HTTP, Kafka events |
| **Tooling** | Docker (BuildKit, multi-stage), Docker Compose, OpenTelemetry, Jaeger, Prometheus, Grafana, OpenSearch, Terraform, AWS (S3, VPC, EKS, KMS, IAM, CloudWatch, Budgets), tflint, Trivy |
| **Work style** | One step at a time, small commits; written production rules per technology, applied and checked before each commit |

---

## Contents

- [Architecture](#architecture)
- [Services](#services)
- [What has been built](#what-has-been-built)
- [Key engineering decisions](#key-engineering-decisions)
- [Security (DevSecOps)](#security-devsecops)
- [Run it locally](#run-it-locally)
- [Demo walkthrough](#demo-walkthrough)
- [Problems found and solved](#problems-found-and-solved)
- [Infrastructure on AWS](#infrastructure-on-aws)
- [Repository layout](#repository-layout)
- [Roadmap](#roadmap)

---

## Architecture

```mermaid
flowchart LR
    user([Browser]) -->|"127.0.0.1:8080"| envoy[frontend-proxy<br/>Envoy]

    subgraph app[Application]
        envoy --> frontend[frontend<br/>Next.js]
        envoy --> imgp[image-provider<br/>nginx]
        envoy --> flagdui[flagd-ui]
        frontend --> ad[ad<br/>Java]
        frontend --> cart[cart<br/>.NET]
        frontend --> catalog[product-catalog<br/>Go]
        frontend --> reco[recommendation<br/>Python]
        frontend --> currency[currency<br/>C++]
        frontend --> shipping[shipping<br/>Rust]
        frontend --> checkout[checkout<br/>Go]
        reco --> catalog
        shipping --> quote[quote<br/>PHP]
        checkout --> cart
        checkout --> catalog
        checkout --> currency
        checkout --> shipping
        checkout --> payment[payment<br/>Node.js]
        checkout --> email[email<br/>Ruby]
        cart --> valkey[(Valkey)]
        checkout -->|order events| kafka[(Kafka)]
        kafka --> accounting[accounting<br/>.NET]
        kafka --> fraud[fraud-detection<br/>Kotlin]
    end

    subgraph obs[Observability profile]
        otel[OpenTelemetry<br/>Collector] --> jaeger[Jaeger]
        otel --> prom[Prometheus]
        otel --> os[(OpenSearch)]
        grafana[Grafana] --> prom & jaeger & os
    end

    app -. OTLP .-> otel
    envoy -->|/jaeger, /grafana| obs
```

- **gRPC** between most services, **HTTP** for email and quote, **Kafka** for asynchronous order processing.
- **Feature flags** (flagd) let you inject failures (e.g. a memory leak in recommendation, payment errors) to practise troubleshooting with traces and metrics.
- **One entry point:** only Envoy is published, bound to `127.0.0.1`. Everything else is internal.

---

## Services

| Service | Language | Runtime image | Image size | Port |
|---|---|---|---|---|
| product-catalog | Go | alpine:3.22 | 41.8 MB | 8088 |
| checkout | Go | alpine:3.22 | 45.7 MB | 5050 |
| currency | C++ | alpine:3.22 | 71.1 MB | 7001 |
| shipping | Rust | debian:bookworm-slim | 123 MB | 50050 |
| cart | C# (.NET 8) | runtime-deps:8.0-alpine | 156 MB | 7070 |
| quote | PHP 8.3 | php:8.3-cli-alpine | 175 MB | 8090 |
| recommendation | Python 3.12 | python:3.12-slim | 258 MB | 1010 |
| email | Ruby 3.3 | ruby:3.3-slim | 267 MB | 6060 |
| flagd-ui | Next.js | node:24-alpine | 323 MB | 4000 |
| payment | Node.js | node:24-alpine | 325 MB | 50051 |
| frontend | Next.js | node:24-alpine | 342 MB | 8080 |
| accounting | C# (.NET 8) | aspnet:8.0 | 384 MB | Kafka consumer |
| fraud-detection | Kotlin | temurin:17-jre | 448 MB | Kafka consumer |
| ad | Java 21 | temurin:21-jre | 449 MB | 9099 |

Plus: **frontend-proxy** (Envoy 1.35), **image-provider** (nginx 1.28), **Kafka** 3.9 (KRaft, no ZooKeeper), **Valkey** 8.1, **flagd**.

---

## What has been built

| # | Phase | Result |
|---|---|---|
| 1 | **Containerization** | 14 production-grade Dockerfiles across 9 languages: multi-stage builds, non-root users, pinned bases, supported runtimes only |
| 2 | **Docker Compose** | Full stack in one command: health-gated startup, memory limits, log rotation, read-only filesystems where possible |
| 3 | **Observability** | OpenTelemetry Collector → Jaeger (traces), Prometheus (metrics + RED metrics from spans), OpenSearch (logs), Grafana dashboards. Optional profile |
| 4 | **Terraform on AWS** | Remote state (S3), modular VPC and EKS, cost-controlled defaults, budget alert. Validated, linted and security-scanned |
| 5 | Kubernetes manifests | *In progress* |
| 6 | Ingress, ALB, Route 53, TLS | *Planned* |
| 7 | CI with GitHub Actions | *Planned* |
| 8 | Continuous delivery | *Planned* |

---

## Key engineering decisions

### Containers

- **Multi-stage builds everywhere.** Compilers, SDKs and source code never reach the runtime image. Example: product-catalog went from **56.4 MB to 41.8 MB** (stripped Go binary on Alpine).
- **Runtimes upgraded off end-of-life versions:** Go 1.22 → 1.25, Node 20/22 → 24, Ruby 3.2 → 3.3, Alpine 3.18 → 3.22.
- **Container-aware JVMs:** `MaxRAMPercentage=75` sizes the heap from the container limit, not the host, which avoids OOM kills in Kubernetes.
- **App is PID 1** (exec form, `exec` in wrappers), so `SIGTERM` reaches the process and shutdowns are graceful.
- **No unverified downloads:** removed `releases/latest` installers and unpinned agents from the original builds.

### Compose

- **Works on a fresh clone.** Defaults live in `compose.yaml`; `.env` is only for local overrides (an `.env.example` is committed).
- **Image names come from `IMAGE_REPO` / `IMAGE_TAG`**, so Compose and CI share one naming scheme. Images will be published to Docker Hub by the CI pipeline.
- **Startup ordered by health, not by start time:** consumers wait for Kafka to be healthy. Apps still retry, because Kubernetes has no `depends_on`.
- **Memory limits on every container** become the starting point for Kubernetes `resources.limits`.

### Observability

- **Apps know one endpoint, the Collector.** Backends can be swapped (for example to AWS managed services) by changing Collector config, without rebuilding 14 images.
- **spanmetrics connector** turns traces into request rate, errors and duration per service, without instrumenting metrics in every service.
- **`memory_limiter`** in the Collector drops data under pressure instead of crashing. Losing some telemetry beats losing all of it.
- **Grafana built as an immutable image** with a pinned plugin and provisioned dashboards: no runtime downloads, same artifact for Kubernetes.

### Terraform

- **S3 native state locking** (`use_lockfile`), not the deprecated DynamoDB table.
- **`for_each` keyed by AZ** and subnets calculated with `cidrsubnet()`. Adding or removing an AZ never recreates unrelated subnets.
- **/19 private subnets:** the EKS VPC CNI gives every pod a VPC IP address.
- **Cost-first defaults** with production settings one flag away:

| Default (learning) | Production flag |
|---|---|
| No NAT gateway, nodes in public subnets (inbound blocked) | `enable_nat_gateway = true` → private nodes |
| 2 AZs, 2 × t3.large **Spot** | `one_nat_gateway_per_az`, on-demand node groups |
| Authenticator logs only | `cluster_log_types = ["audit", ...]` |
| EKS **standard** support only (extended support costs 6× per hour) | n/a |

Estimated running cost with defaults (us-east-1):

| Item | Cost |
|---|---|
| EKS control plane | $0.10/h |
| 2 × t3.large Spot nodes | ~$0.06/h (on-demand would be ~$0.17/h) |
| Public IPv4 on nodes (instead of NAT) | $0.01/h |
| NAT gateway (only if enabled) | +$0.045/h each + data |
| **Total** | **~$0.18/h (~$4.30/day)**, destroyed after each session |

---

## Security (DevSecOps)

Security is applied at every phase, not added at the end.

| Layer | Controls |
|---|---|
| **Git** | No secrets in the repo (`.env`, keys, state, tfvars, kubeconfigs ignored); `.env.example` / `*.example` files only; lockfiles committed for every language |
| **Images** | Non-root users, multi-stage, minimal pinned bases, no secrets in layers, `.dockerignore` excludes `.git` and `.env` |
| **Runtime (Compose)** | `cap_drop: ALL`, `no-new-privileges`, read-only root filesystems where verified, read-only mounts, only Envoy published on `127.0.0.1`, Envoy admin API not exposed, **no Docker socket** (removed from the upstream Collector setup) |
| **Terraform state** | Versioned, encrypted, public access blocked, TLS-only bucket policy, `prevent_destroy`, bucket name/account ID kept out of Git |
| **Network** | Default security group stripped, no SSH to nodes, NAT/private-node layout available |
| **EKS** | API endpoint restricted to allowed CIDRs, Kubernetes Secrets encrypted with KMS (key rotation), access entries instead of the `aws-auth` ConfigMap, IMDSv2 with hop limit 1 (pods can't steal node credentials), encrypted node disks |
| **Supply chain** | Provider checksums committed (`.terraform.lock.hcl`), `tflint` + `trivy config` clean, accepted findings documented inline with a reason |
| **Cost guardrail** | AWS Budget alert at 50 % / 80 % actual and 100 % forecast spend |

Planned with CI: image scanning (Trivy), SBOM and signing (cosign), secret scanning, Actions pinned by SHA, OIDC to AWS (no static keys).

---

## Run it locally

Requirements: Docker with Compose v2. Container memory limits total ~2.9 GB for the app, plus ~2.2 GB with observability.

```bash
git clone https://github.com/MarzanulHoque/DevOps-End-to-End-Microservice-Project.git
cd DevOps-End-to-End-Microservice-Project

# App only
docker compose up -d --build

# App + observability (Collector, Jaeger, Prometheus, Grafana, OpenSearch)
docker compose --profile observability up -d --build
```

| URL | What |
|---|---|
| http://localhost:8080 | Shop |
| http://localhost:8080/feature | Feature flags (inject failures) |
| http://localhost:8080/jaeger/ui | Traces |
| http://localhost:8080/grafana | Dashboards |

If port 8080 is taken (or reserved by Windows), set `SHOP_PORT` in `.env` (see `.env.example`).

```bash
docker compose --profile observability down    # stop and remove containers
```

---

## Demo walkthrough

A short scenario that shows the whole stack working together (start with `--profile observability`):

1. **Use the shop** at `http://localhost:8080`: browse, add to cart, check out. The order goes through checkout → payment, shipping (→ quote), email, and is published to Kafka, where accounting and fraud-detection consume it.
2. **Follow one request in Jaeger** (`/jaeger/ui`): pick `frontend-proxy` and open a checkout trace to see every service hop, across 9 languages, with timings.
3. **Break something on purpose** at `/feature`: enable `paymentFailure` (or `adFailure`, `cartFailure`, `productCatalogFailure`, `recommendationCacheFailure`).
4. **Detect it in Grafana** (`/grafana`): the spanmetrics dashboard shows the error rate rising for the affected service. The RED metrics are derived from traces by the Collector; no service exports them itself.
5. **Find the cause in Jaeger**: failed spans are marked with the error and the exact downstream call.
6. **Turn the flag off** and watch the error rate recover.

---

## Problems found and solved

Real issues hit while building this, and the fixes:

| Problem | Root cause | Fix |
|---|---|---|
| Email service exited silently on start | Stale `Gemfile.lock`; Sinatra 3.1 not compatible with Ruby 3.3 | Refreshed the lockfile (Sinatra 3.2) and enforced frozen installs |
| Fraud-detection build downloaded a broken URL | Empty `ARG` used inside `ADD` for the OTel Java agent | Removed the unpinned agent download (no unverified downloads in builds) |
| Kafka image `ADD`ed an agent with an empty version | Same pattern: broken URL, no checksum | Agent removed; upgraded to Kafka 3.9 KRaft |
| Envoy couldn't bind `127.0.0.1:8080` on Windows | Windows reserves some ports (8080, 8081, 8088, 8090) even when nothing listens | Host port made configurable (`SHOP_PORT`) |
| Checkout failed: `too many colons` in address | Newer upstream config uses `http://shipping:50050`; this version calls shipping over gRPC (`host:port`) | Corrected the address; HTTP services keep `http://` |
| nginx: `open() "/tmp/mime.types" failed` | Config moved to `/tmp` for a read-only root filesystem; relative `include` paths followed it | Absolute paths for `include` and `load_module` |
| Parallel `docker compose build` failed in a .NET service | BuildKit cache mounts are shared by path; two .NET builds wrote the NuGet cache at once | `sharing=locked` on the NuGet and Gradle cache mounts |
| OpenTelemetry Collector crash-loop | Regex in a transform statement wasn't escaped for OTTL | Escaped correctly (`"\\?.*"`) |
| OpenSearch at 799.9 / 800 MiB | 400 MB heap plus JVM off-heap memory | Limit raised to 1 GiB, measured rather than guessed |

---

## Infrastructure on AWS

```
terraform/
├── bootstrap/        S3 state bucket + optional budget alert (run once)
├── cluster/          VPC + EKS environment (state in S3)
└── modules/
    ├── vpc/          subnets per AZ, optional NAT
    └── eks/          control plane, node groups, add-ons
```

```bash
cd terraform/bootstrap && terraform init && terraform apply
terraform output -raw backend_hcl > ../cluster/backend.hcl
cd ../cluster && terraform init -backend-config=backend.hcl
terraform plan -out=tfplan && terraform apply tfplan
```

Full steps, cost table and teardown: [terraform/README.md](terraform/README.md).

---

## Repository layout

```
.
├── compose.yaml            Local stack (core + observability profile)
├── .env.example            Local overrides (image repo/tag, shop port)
├── pb/                     Shared gRPC/protobuf definitions
├── src/
│   ├── <service>/          Source + Dockerfile for each microservice
│   ├── otel-collector/     Collector pipeline config
│   ├── jaeger/ prometheus/ Backend configs
│   ├── grafana/            Grafana image: config, datasources, dashboards
│   └── opensearch/         Slimmed OpenSearch image (logs only)
└── terraform/              AWS infrastructure (see above)
```

---

## Roadmap

- [x] Containerize all 14 services
- [x] Docker Compose stack
- [x] Observability stack (OpenTelemetry, Jaeger, Prometheus, Grafana, OpenSearch)
- [x] Terraform: remote state, VPC, EKS
- [ ] Kubernetes manifests (Kustomize base + overlays, Pod Security `restricted`, probes, resource requests/limits)
- [ ] AWS Load Balancer Controller, Ingress, Route 53 custom domain, TLS with ACM
- [ ] CI with GitHub Actions: lint, test, build, scan, push to Docker Hub
- [ ] Continuous delivery to EKS
- [ ] Deploy the Terraform stack to AWS

---

## Author

**Marzanul Hoque** · [GitHub](https://github.com/MarzanulHoque)

## Credits

Application source: [OpenTelemetry Demo](https://github.com/open-telemetry/opentelemetry-demo) (Apache License 2.0), via the course *Ultimate DevOps Project* by Abhishek Veeramalla. Containerization, Compose, observability, infrastructure and security work: [Marzanul Hoque](https://github.com/MarzanulHoque).
