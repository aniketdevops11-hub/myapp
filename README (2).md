# myapp: CI/CD + GitOps Pipeline (Docker, GitHub Actions, Kubernetes, ArgoCD)

A small Flask app deployed through a fully automated pipeline, running at zero cost on a local machine.
Every `git push` builds a container image, publishes it to GitHub Container Registry, and ArgoCD syncs the Kubernetes cluster to whatever is in Git.

## Architecture

```
Developer
   |  git push
   v
GitHub repo (main)
   |
   |--> GitHub Actions ---> build image ---> ghcr.io/aniketdevops11-hub/myapp:<sha>
   |                   '--> commit new tag into k8s/deployment.yaml
   |
   '--> ArgoCD (watches k8s/ folder)
            |  auto-sync
            v
     Kubernetes cluster (Kind) ---> myapp pods (2 replicas)
```

## Tech Stack

| Area | Tool |
|---|---|
| App | Python, Flask |
| Containerization | Docker |
| CI | GitHub Actions |
| Registry | GitHub Container Registry (ghcr.io) |
| Security | Trivy image scanning (CI gate) |
| Orchestration | Kubernetes (Kind, local) |
| GitOps / CD | ArgoCD |
| Environment | WSL2 (Ubuntu) on Windows |

## Project Structure

```
myapp/
|-- app.py                      # Flask application
|-- requirements.txt
|-- Dockerfile
|-- k8s/
|   '-- deployment.yaml         # Kubernetes Deployment (watched by ArgoCD)
|-- argocd/
|   '-- application.yaml        # ArgoCD Application definition
'-- .github/workflows/
    '-- ci.yml                  # Build and push image on every push to main
```

## How It Works

1. **CI:** On every push to `main`, GitHub Actions builds the Docker image, scans it with Trivy, and only if the scan passes pushes it to `ghcr.io` tagged with the commit SHA and commits that tag into `k8s/deployment.yaml`. Changes under `k8s/` do not re-trigger CI, so there is no loop.
2. **GitOps:** ArgoCD monitors the `k8s/` folder. When `deployment.yaml` changes in Git, ArgoCD applies it to the cluster automatically.
3. **Self-healing:** `selfHeal: true` reverts manual cluster changes to the state declared in Git. `prune: true` removes resources deleted from Git.
4. **Kubernetes:** The Deployment keeps the desired number of pods running, replaces failed pods, and performs rolling updates without downtime.

## Run Locally

### Prerequisites
Docker, kubectl, Kind (WSL2 + Ubuntu if on Windows).

### Run with Docker
```bash
docker build -t myapp .
docker run -p 5000:5000 myapp
# open http://localhost:5000
```

### Run on Kubernetes (Kind)
```bash
kind create cluster
kubectl apply -f k8s/deployment.yaml
kubectl port-forward deployment/myapp 5000:5000
```

### Set up GitOps with ArgoCD
```bash
kubectl create namespace argocd
kubectl apply -n argocd --server-side -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl apply -f argocd/application.yaml
kubectl get applications -n argocd
```

ArgoCD UI:
```bash
kubectl port-forward svc/argocd-server -n argocd 8080:443
# open https://localhost:8080 (user: admin)
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d; echo
```

## Security Scanning

Trivy scans every image before it is pushed and fails the pipeline on **fixable HIGH/CRITICAL** vulnerabilities (`--ignore-unfixed --exit-code 1`).

- The Dockerfile patches OS packages (`apt-get upgrade`) and removes `setuptools`/`wheel` from the runtime image.
- `.trivyignore` holds one documented false positive (CVE-2025-47273): setuptools 70.3.0 appears only in pip's vendored SBOM, and no installed setuptools exists in the image.

## Full CI/CD Demo

Change the message in `app.py` and push. CI builds a new image, updates the tag in Git, and ArgoCD rolls it out. No manual `kubectl` needed.

```bash
git pull --rebase   # CI commits to the repo, so pull before pushing
sed -i 's/Hello DevOps!/Hello DevOps v2!/' app.py
git add . && git commit -m "change message" && git push
```

## GitOps Demo

Change `replicas` in `k8s/deployment.yaml`, commit and push. No `kubectl apply` needed; ArgoCD scales the pods automatically.

```bash
sed -i 's/replicas: 2/replicas: 3/' k8s/deployment.yaml
git add . && git commit -m "scale to 3" && git push
kubectl get pods
```

## What I Learned

- Containerizing an app with Docker
- Building a CI pipeline with GitHub Actions and publishing to a container registry
- Core Kubernetes concepts: pods, deployments, replicas, self-healing, rolling updates
- GitOps with ArgoCD: Git as the single source of truth
- Debugging WSL2, Docker and Kubernetes setup issues

## Roadmap

- [x] Auto-update image tag (commit SHA) in `deployment.yaml` from CI
- [ ] Kubernetes Service and Ingress
- [ ] Prometheus and Grafana monitoring
- [x] Trivy image security scan in CI
- [ ] Helm chart
- [ ] Unit tests and linting in CI
