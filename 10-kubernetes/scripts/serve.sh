#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

for tool in docker kind kubectl python3; do
    command -v "$tool" >/dev/null || hw10_fail "Falta $tool. Ejecuta primero install-tools.sh y run.sh."
done
docker info >/dev/null 2>&1 || hw10_fail "Docker no es accesible en este entorno."
if hw10_cluster_exists; then
    hw10_assert_owned_cluster
elif [[ "$?" == 2 ]]; then
    hw10_fail "No se pudo consultar la lista de clústeres kind."
else
    hw10_fail "El clúster $HW10_CLUSTER no está disponible. Ejecuta primero bash scripts/run.sh."
fi
[[ -s "$HW10_STATE/kubeconfig" ]] || hw10_fail "Falta el kubeconfig del proyecto. Ejecuta bash scripts/run.sh."
python3 - "$HW10_PORT" <<'PY'
import sys

try:
    port = int(sys.argv[1])
    if not 1024 <= port <= 65535:
        raise ValueError()
except ValueError:
    raise SystemExit('HW10_PORT debe ser un puerto entre 1024 y 65535.')
PY
hw10_kubectl --request-timeout=10s get service subscription >/dev/null
printf 'API disponible mientras esta terminal permanezca abierta: http://127.0.0.1:%s/docs\n' "$HW10_PORT"
printf 'En Codespaces, abre Ports, añade el puerto %s si no aparece y conserva su visibilidad Private.\n' "$HW10_PORT"
printf 'Abre la dirección reenviada y añade /docs. Pulsa Ctrl+C para cerrar el acceso.\n'
exec kubectl --kubeconfig "$HW10_STATE/kubeconfig" --context "$HW10_CONTEXT" \
    port-forward --address 127.0.0.1 service/subscription "$HW10_PORT:80"
