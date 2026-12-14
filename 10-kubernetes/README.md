# Homework 10 — Kubernetes and Model Serving

Machine Learning Zoomcamp 2026 · Carlos Rea

## Objective

My goal in this homework is to run the lead-scoring API from Homework 5 in a local Kubernetes cluster. I use my existing GitHub Codespace as the development environment and `kind` to create the cluster inside Docker.

The model, preprocessing, request payload and dependency lock are the official 2026 artifacts. I keep a small, self-contained copy in `app/`; these files match the existing `05-deployment` project in my repository. I do not retrain the model for this exercise.

The 2026 homework requires a local kind cluster. The cluster runs inside the existing Codespace without a separate managed Kubernetes service. Its model is a lead-conversion classifier, while the older lessons and the updated workshop use clothing classifiers.

## Validation status

The reference API has been checked through a real local HTTP request using Python 3.11.15 and the exact `uv.lock`. Both the official `q6_test.py` and the additional API checker returned:

```json
{
  "conversion_probability": 0.769799,
  "conversion": true
}
```

**Q1: `0.770`**, rounded to three decimal places.

The supplied validation was performed on Linux x86_64 in a Python environment. It is recorded in `verification/local-python.json`. Docker and Kubernetes execution in my GitHub Codespace are **pending** in the initial package. The Python and uv image indexes were inspected and include Linux AMD64 and ARM64.

Running `bash scripts/run.sh` in the Codespace terminal creates fresh Docker and Kubernetes evidence in `results/` and updates `answers_hw10_2026.json`. A complete run ends with `SUCCESS` in `results/run-status.txt`. Configuration of the HPA is recorded separately from observing an actual scaling event.

## Architecture

| Component | Configuration |
|---|---|
| Environment | Existing GitHub Codespace; architecture detected automatically |
| Cluster | `mlzoomcamp-2026`, one kind control-plane node |
| Application | FastAPI + scikit-learn lead-scoring pipeline |
| Image | `zoomcamp-model:2026-hw10`, built on the host |
| Deployment | `subscription`, initially one replica |
| Application port | `9696` |
| Service | `subscription`, type `ClusterIP`, port `80` → `9696` |
| Local access | `127.0.0.1:19696`, using port forwarding |
| Readiness | `GET /health` |
| Pod resource requests | CPU `100m`, memory `64Mi` |
| Pod resource limits | CPU `500m`, memory `256Mi` |
| HPA | `autoscaling/v2`, minimum 1, maximum 3, CPU target 20% |
| Kubernetes credentials | Project-local `.state/kubeconfig`, excluded from Git |

The Service's port 80 is internal to Kubernetes. The API test binds to localhost on port 19696. An optional browser preview uses the Codespaces Ports tab with private visibility. The API server also binds to loopback on a dynamically assigned port.

## Reproduce the homework

Requirements: the existing GitHub Codespace, its local Docker daemon, Python 3, curl, internet access for the first downloads, and enough free memory and disk space. The default Codespaces image includes Docker-in-Docker. If `docker info` already works, no devcontainer rebuild is required. The scripts use the current Docker context and detect the native architecture; they also support compatible Linux environments outside Codespaces.

In the Codespace terminal, from `/workspaces/machine-learning-zoomcamp-homework/10-kubernetes`:

```bash
bash scripts/install-tools.sh
bash scripts/preflight.sh
bash scripts/run.sh
cat results/ANSWERS.md
cat results/run-status.txt
```

The installer selects the native architecture (`amd64` in the standard x86-64 Codespaces image), verifies the official download checksums, and puts kind v0.33.0 and kubectl v1.37.0 in `.tools/bin`. It does not require sudo. The node image is pinned to the digest listed in the matching kind release.

`preflight.sh` checks Docker, architecture, rootless cgroups, the local port, existing task resources, available disk space and RAM. Its thresholds of 6 GiB free disk and 2 GiB available RAM are practical minimums for this small lab. It considers finite cgroup memory limits as well as available VM memory. The existing 2-core Codespace is a reasonable starting point when these checks pass.

The execution script:

1. Verifies the reference-file checksums and records the actual tool versions and Codespaces environment detection.
2. Builds the application image for the host's native architecture.
3. Starts a temporary Docker container and runs the official client and the API checker.
4. Creates the named kind cluster with its own kubeconfig, or reuses only a cluster previously created by this project.
5. Loads the image into kind and applies the three official workload manifests.
6. Waits for the application rollout and tests the Service through localhost port forwarding.
7. Compares both responses and generates the answers and runtime evidence.

The temporary API container and port-forward process are stopped when the script exits. The kind cluster remains available for inspection. Previous run outputs are archived locally under `.state/previous-results/` before a new attempt.

For a different unused local port:

```bash
HW10_PORT=19697 bash scripts/run.sh
```

The application still listens on 9696, so **Q6 remains 9696**.

## Commands behind the automation

The underlying operations match the homework:

```bash
export PATH="$PWD/.tools/bin:$PATH"
export KUBECONFIG="$PWD/.state/kubeconfig"

docker build -f Dockerfile -t zoomcamp-model:2026-hw10 app
kind create cluster --name mlzoomcamp-2026 \
  --config kind-config.yaml --kubeconfig "$KUBECONFIG"
kind load docker-image zoomcamp-model:2026-hw10 --name mlzoomcamp-2026

kubectl --context kind-mlzoomcamp-2026 apply -f deployment.yaml
kubectl --context kind-mlzoomcamp-2026 apply -f service.yaml
kubectl --context kind-mlzoomcamp-2026 apply -f hpa.yaml
kubectl --context kind-mlzoomcamp-2026 rollout status deployment/subscription
kubectl --context kind-mlzoomcamp-2026 port-forward \
  --address 127.0.0.1 service/subscription 19696:80
```

In a second terminal, from this directory:

```bash
python3 app/q6_test.py http://127.0.0.1:19696/predict
```

These commands explain the process. The automated script also handles collision checks, ownership markers and cleanup; use it for the first run instead of mixing both workflows.

## Browser preview in Codespaces

The test script stops its temporary port forward when it finishes. To inspect the running API afterwards:

```bash
bash scripts/serve.sh
```

Keep that terminal open. In **Ports**, add port **19696** if needed, keep visibility **Private**, open it in the browser and append `/docs` for the FastAPI interface. The terminal prints the local URL as well. Press Ctrl+C to stop the preview.

## Codespaces usage

This homework uses the Codespace already running the repository. Kubernetes itself does not require a separate subscription. Codespaces compute and storage count toward the GitHub account's included usage. Personal Free accounts currently include 120 core-hours and 15 GB-month; Pro accounts include 180 core-hours and 20 GB-month. A 2-core instance consumes two core-hours per elapsed hour. Earlier homeworks share the same monthly quota.

After saving and pushing the work, use **Stop codespace**. Closing the browser tab alone does not immediately stop compute usage. A stopped Codespace still occupies storage; deleting it is a separate choice after preserving all wanted files.

## Homework answers

| Question | Answer |
|---|---|
| Q1 | `0.770` — reference API response `0.769799` |
| Q2 | Actual outputs of `kind --version` and `kubectl version --client`, recorded in `results/versions.txt` |
| Q3 | `Pod` |
| Q4 | `ClusterIP` |
| Q5 | `kind load docker-image` |
| Q6 | `9696` |
| Q7 | `app: subscription` |
| Q8 | `3` |
| Q9 | A short reflection; draft in `docs/RESPUESTAS.md` |

Q2 is an environment diagnostic, not a version-specific graded answer. The homework accepts an absolute error of 0.005 for the probability. Actual versions and execution evidence must come from the host where the lab is run.

## Autoscaling

The HPA manifest declares a maximum of three application replicas. CPU-based scaling requires a metrics API, normally supplied by metrics-server. A fresh kind cluster may report CPU as `<unknown>`; in that state the HPA is configured but cannot decide how to scale from CPU utilization.

The 2026 question checks the declared `maxReplicas`, so installing metrics-server and running a load test are optional for the assessed answer. This project applies the required HPA but does not automatically add metrics-server or run a stress test.

The CPU target is relative to the request: 20% of `100m` is `20m`, or 0.02 of one CPU core. HPA scales application Pods. Node autoscaling is a separate mechanism.

## Results and cleanup

| Output | Purpose |
|---|---|
| `results/versions.txt` | Actual host architecture and versions |
| `results/environment.json` | Codespaces detection without credentials or account identifiers |
| `results/docker-response.json` | Response from the standalone container |
| `results/kubernetes-response.json` | Response through the Kubernetes Service |
| `results/docker-q6.txt`, `results/kubernetes-q6.txt` | Official client outputs |
| `results/default-service.json` | Evidence for Q4 |
| `results/pods.json`, `deployment.json`, `service.json`, `hpa.json` | Runtime Kubernetes objects |
| `results/ANSWERS.md` | Answers from the completed run |
| `results/run-status.txt` | Overall success or failure |
| `verification/` | Checks performed while preparing this package |

After saving the evidence:

```bash
bash scripts/cleanup.sh
```

Cleanup verifies the task cluster's recorded container ID and removes only that cluster. It keeps the application image and evidence. It does not perform a global Docker cleanup.

## Project notes

- [Codespaces execution and submission guide in Spanish](GUIA_CODESPACES.md)
- [Review of all module sections](docs/REVISION_MODULO.md)
- [Answers and explanations](docs/RESPUESTAS.md)
- [Reference files and SHA-256 checksums](source_info.json)

## References and attribution

The model, API, preprocessing, dependency lock, official test client and workload manifests originate from [DataTalksClub/machine-learning-zoomcamp](https://github.com/DataTalksClub/machine-learning-zoomcamp), pinned to commit `f5c2dce89d462d8086fc42798d51a042fb7f3c65`. Source URLs for individual files are recorded in `source_info.json`. My repository was inspected at `7e413dd4dca4cc174967dad058c628270f40e527`.

- [Module 10](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes)
- [Homework 2026](https://datatalks.club/courses/ml-zoomcamp/10-kubernetes/homework)
- [Updated workshop](https://github.com/DataTalksClub/machine-learning-zoomcamp/tree/main/10-kubernetes/workshop)
- [kind quick start](https://kind.sigs.k8s.io/docs/user/quick-start/)
- [kind v0.33.0 release and supported images](https://github.com/kubernetes-sigs/kind/releases/tag/v0.33.0)
- [kind rootless requirements](https://kind.sigs.k8s.io/docs/user/rootless/)
- [Kubernetes HPA](https://kubernetes.io/docs/tasks/run-application/horizontal-pod-autoscale/)

- [Codespaces default environment](https://github.com/devcontainers/images/blob/main/src/universal/.devcontainer/devcontainer.json)
- [Codespaces port forwarding](https://docs.github.com/en/codespaces/developing-in-a-codespace/forwarding-ports-in-your-codespace)
- [Included GitHub usage](https://docs.github.com/en/billing/reference/product-usage-included)
- [Codespaces lifecycle](https://docs.github.com/en/codespaces/about-codespaces/understanding-the-codespace-lifecycle)
