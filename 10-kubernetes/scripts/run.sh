#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
cd "$HW10_ROOT"
mkdir -p "$HW10_STATE" "$HW10_RESULTS"
chmod 700 "$HW10_STATE"
# Keep old evidence privately, so a failed new attempt cannot reuse old answers.
archive_dir="$HW10_STATE/previous-results/$(date -u '+%Y%m%dT%H%M%SZ')-$$"
shopt -s nullglob dotglob
for previous_file in "$HW10_RESULTS"/*; do
    [[ "${previous_file##*/}" != README.md ]] || continue
    mkdir -p "$archive_dir/results"
    mv -- "$previous_file" "$archive_dir/results/"
done
shopt -u nullglob dotglob
if [[ -f "$HW10_ROOT/answers_hw10_2026.json" ]]; then
    mkdir -p "$archive_dir"
    mv -- "$HW10_ROOT/answers_hw10_2026.json" "$archive_dir/"
fi
export KUBECONFIG="$HW10_STATE/kubeconfig"
api_url="http://127.0.0.1:$HW10_PORT"
container_id=""
forward_pid=""
cluster_reused=false
printf 'RUNNING %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" > "$HW10_RESULTS/run-status.txt"

finish() {
    local status=$?
    trap - EXIT INT TERM
    if [[ -n "$forward_pid" ]]; then
        kill "$forward_pid" 2>/dev/null || true
        wait "$forward_pid" 2>/dev/null || true
    fi
    if [[ -n "$container_id" ]]; then
        docker logs "$container_id" > "$HW10_RESULTS/docker-container.log" 2>&1 || true
        docker stop "$container_id" >/dev/null 2>&1 || true
    fi
    if (( status == 0 )); then
        printf 'SUCCESS %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" > "$HW10_RESULTS/run-status.txt"
    else
        printf 'FAILED exit=%s %s\n' "$status" "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" > "$HW10_RESULTS/run-status.txt"
        printf 'La ejecución falló. Revisa results/; el clúster se conserva para diagnosticarlo.\n' >&2
        if [[ -s "$HW10_STATE/kubeconfig" ]]; then
            hw10_kubectl --request-timeout=10s get pods >&2 || true
        fi
    fi
    exit "$status"
}
trap finish EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
python3 - "$HW10_RESULTS/environment.json" <<'PY'
import json
import os
import pathlib
import platform
import sys

codespaces = os.environ.get('CODESPACES') == 'true'
environment = {
    'environment': 'github-codespaces' if codespaces else 'linux',
    'codespaces_detected': codespaces,
    'architecture': platform.machine(),
}
pathlib.Path(sys.argv[1]).write_text(json.dumps(environment, indent=2) + '\n')
PY
bash "$HW10_ROOT/scripts/preflight.sh"
python3 "$HW10_ROOT/verify_sources.py" | tee "$HW10_RESULTS/source-verification.txt"
wait_for_health() {
    python3 - "$api_url/health" <<'PY'
import json
import time
import sys
from urllib.request import urlopen

deadline = time.monotonic() + 120
last_error = 'sin respuesta'
while time.monotonic() < deadline:
    try:
        with urlopen(sys.argv[1], timeout=2) as response:
            if json.load(response).get('status') == 'ok':
                break
    except (OSError, ValueError) as exc:
        last_error = str(exc)
    time.sleep(0.5)
else:
    raise SystemExit(f'La API no respondió correctamente a /health: {last_error}')
PY
}
{
    date -u '+UTC: %Y-%m-%dT%H:%M:%SZ'
    if [[ "${CODESPACES:-}" == true ]]; then
        printf 'Environment: GitHub Codespaces\n'
    else
        printf 'Environment: Linux\n'
    fi
    printf 'Host architecture: %s\n' "$(uname -m)"
    docker version --format 'Docker client: {{.Client.Version}}; server: {{.Server.Version}}'
    kind --version
    kubectl version --client
} | tee "$HW10_RESULTS/versions.txt"

printf '\nConstruyendo la API para la arquitectura nativa...\n'
docker build -f "$HW10_ROOT/Dockerfile" -t "$HW10_IMAGE" "$HW10_ROOT/app" 2>&1 | tee "$HW10_RESULTS/docker-build.log"
docker image inspect "$HW10_IMAGE" --format '{{json .}}' > "$HW10_RESULTS/docker-image.json"
container_id="$(docker run -d --rm --name "$HW10_CONTAINER" \
    --label org.mlzoomcamp.hw10=2026 \
    --cpus=0.5 --memory=256m --memory-swap=256m \
    -e OPENBLAS_NUM_THREADS=1 -e OMP_NUM_THREADS=1 -e MKL_NUM_THREADS=1 \
    -p "127.0.0.1:$HW10_PORT:9696" "$HW10_IMAGE")"
wait_for_health
python3 "$HW10_ROOT/app/q6_test.py" "$api_url/predict" | tee "$HW10_RESULTS/docker-q6.txt"
python3 "$HW10_ROOT/check_api.py" --url "$api_url" --output "$HW10_RESULTS/docker-response.json"
docker logs "$container_id" > "$HW10_RESULTS/docker-container.log" 2>&1
docker stop "$container_id" >/dev/null
container_id=""

if hw10_cluster_exists; then
    hw10_assert_owned_cluster
    kind export kubeconfig --name "$HW10_CLUSTER" --kubeconfig "$KUBECONFIG"
    cluster_reused=true
elif [[ "$?" == 2 ]]; then
    hw10_fail "No se pudo consultar la lista de clústeres kind."
else
    kind create cluster --name "$HW10_CLUSTER" \
        --config "$HW10_ROOT/kind-config.yaml" --kubeconfig "$KUBECONFIG" --wait 180s
    docker inspect --type container --format '{{.Id}}' "$HW10_NODE" > "$HW10_STATE/cluster-container-id"
fi
chmod 600 "$KUBECONFIG"
hw10_kubectl cluster-info | tee "$HW10_RESULTS/cluster-info.txt"
hw10_kubectl wait --for=condition=Ready node --all --timeout=180s
hw10_kubectl get service kubernetes -o json > "$HW10_RESULTS/default-service.json"
kind load docker-image "$HW10_IMAGE" --name "$HW10_CLUSTER"
hw10_kubectl apply -f "$HW10_ROOT/deployment.yaml"
hw10_kubectl apply -f "$HW10_ROOT/service.yaml"
# Reusing a tag does not restart an existing Pod; force it to use the loaded image.
if [[ "$cluster_reused" == true ]]; then
    hw10_kubectl rollout restart deployment/subscription
fi
hw10_kubectl rollout status deployment/subscription --timeout=180s
hw10_kubectl apply -f "$HW10_ROOT/hpa.yaml"

kubectl --kubeconfig "$HW10_STATE/kubeconfig" --context "$HW10_CONTEXT" \
    port-forward --address 127.0.0.1 service/subscription "$HW10_PORT:80" \
    > "$HW10_RESULTS/port-forward.log" 2>&1 &
forward_pid=$!
wait_for_health
python3 "$HW10_ROOT/app/q6_test.py" "$api_url/predict" | tee "$HW10_RESULTS/kubernetes-q6.txt"
python3 "$HW10_ROOT/check_api.py" --url "$api_url" --output "$HW10_RESULTS/kubernetes-response.json"
python3 - "$HW10_RESULTS" <<'PY'
import json
import pathlib
import sys

results = pathlib.Path(sys.argv[1])
local = json.loads((results / 'docker-response.json').read_text())
cluster = json.loads((results / 'kubernetes-response.json').read_text())
difference = abs(local['conversion_probability'] - cluster['conversion_probability'])
if difference > 0.005 or local['conversion'] != cluster['conversion']:
    raise SystemExit(f'Las predicciones de Docker y Kubernetes no coinciden: diferencia={difference}.')
print(f'Predicciones equivalentes: diferencia absoluta={difference:.9f}.')
PY
hw10_kubectl get pods -o json > "$HW10_RESULTS/pods.json"
hw10_kubectl get service subscription -o json > "$HW10_RESULTS/service.json"
hw10_kubectl get deployment subscription -o json > "$HW10_RESULTS/deployment.json"
hw10_kubectl get hpa subscription-hpa -o json > "$HW10_RESULTS/hpa.json"
hw10_kubectl get pods,services,hpa | tee "$HW10_RESULTS/kubernetes-summary.txt"
python3 "$HW10_ROOT/generate_answers.py"
printf '\nEjecución completada. Evidencias en results/. HPA puede mostrar <unknown> sin metrics-server; la pregunta evalúa maxReplicas=3.\n'
printf 'Para abrir la API desde Ports en Codespaces: bash scripts/serve.sh\n'
printf 'Para eliminar únicamente este clúster: bash scripts/cleanup.sh\n'
