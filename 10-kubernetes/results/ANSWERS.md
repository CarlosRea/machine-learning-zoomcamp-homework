# Homework 10 — answers from this execution

| Question | Answer |
|---|---|
| Q1 | 0.770 |
| Q3 | Pod |
| Q4 | ClusterIP |
| Q5 | kind load docker-image |
| Q6 | 9696 |
| Q7 | app: subscription |
| Q8 | 3 |

## Q2 — actual environment

```text
UTC: 2026-12-14T12:21:40Z
Environment: GitHub Codespaces
Host architecture: x86_64
Docker client: 29.8.0-1; server: 29.8.0-1
kind version 0.33.0
Client Version: v1.37.0
Kustomize Version: v5.8.1
```

Detected environment: github-codespaces (x86_64).

## Q9 — reflection draft

A practical takeaway is that I can test an ML deployment inside GitHub Codespaces using kind, without creating a managed Kubernetes cluster. Deployments manage the application Pods, while a ClusterIP Service provides a stable endpoint selected by labels. I can validate the API through port-forwarding and keep resource requests and autoscaling limits in version-controlled YAML files.

Docker and kind returned matching predictions. This does not claim that HPA scaling was observed.

Submit the real time spent and the URL of the published repository folder.
