#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"
for tool in docker kind; do
    command -v "$tool" >/dev/null || hw10_fail "Falta $tool."
done
docker info >/dev/null 2>&1 || hw10_fail "Docker no es accesible."
export KUBECONFIG="$HW10_STATE/kubeconfig"
if hw10_cluster_exists; then
    hw10_assert_owned_cluster
    kind delete cluster --name "$HW10_CLUSTER" --kubeconfig "$KUBECONFIG"
    rm -f -- "$HW10_STATE/cluster-container-id" "$HW10_STATE/kubeconfig"
    printf 'Eliminado únicamente el clúster %s. Las evidencias y la imagen Docker se conservan.\n' "$HW10_CLUSTER"
elif [[ "$?" == 2 ]]; then
    hw10_fail "No se pudo consultar la lista de clústeres kind."
else
    printf 'El clúster %s ya no existe; no se ha eliminado ningún otro recurso.\n' "$HW10_CLUSTER"
fi
