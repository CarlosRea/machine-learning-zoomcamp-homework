# Runtime evidence

This directory initially contains no Docker or Kubernetes execution results.

Run `bash scripts/run.sh` from the project directory in the Codespace terminal. It creates the actual responses, versions, Kubernetes objects, environment detection and a run-status file here. Only a final `SUCCESS` in `run-status.txt` indicates that the full scripted Docker/kind workflow completed.

The initial Python-only verification is stored separately in `../verification/`.

The kubeconfig and local cluster ownership marker are kept in `.state/`, excluded from Git. Detailed build/container/port-forward logs also remain local. The selected JSON and text evidence can be committed after review.
