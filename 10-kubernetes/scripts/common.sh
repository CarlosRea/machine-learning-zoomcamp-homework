#!/usr/bin/env bash
# Shared paths; all cluster commands use this project's private kubeconfig.
HW10_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
HW10_STATE="$HW10_ROOT/.state"
HW10_RESULTS="$HW10_ROOT/results"
HW10_CLUSTER="mlzoomcamp-2026"
HW10_CONTEXT="kind-$HW10_CLUSTER"
HW10_NODE="$HW10_CLUSTER-control-plane"
HW10_IMAGE="zoomcamp-model:2026-hw10"
HW10_CONTAINER="mlzoomcamp-2026-hw10-api"
HW10_PORT="${HW10_PORT:-19696}"
export PATH="$HW10_ROOT/.tools/bin:$PATH"
export KIND_EXPERIMENTAL_PROVIDER=docker

hw10_fail() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
hw10_kubectl() {
    kubectl --kubeconfig "$HW10_STATE/kubeconfig" --context "$HW10_CONTEXT" "$@"
}
hw10_cluster_exists() {
    local name clusters
    clusters="$(kind get clusters)" || return 2
    while IFS= read -r name; do
        [[ "$name" != "$HW10_CLUSTER" ]] || return 0
    done <<< "$clusters"
    return 1
}
hw10_assert_owned_cluster() {
    local actual_id recorded_id
    [[ -s "$HW10_STATE/cluster-container-id" ]] || hw10_fail \
        "Ya existe $HW10_CLUSTER sin un marcador de este proyecto. No se modificará."
    actual_id="$(docker inspect --type container --format '{{.Id}}' "$HW10_NODE")"
    recorded_id="$(cat "$HW10_STATE/cluster-container-id")"
    [[ "$actual_id" == "$recorded_id" ]] || hw10_fail \
        "El clúster actual no coincide con el creado por este proyecto. No se modificará."
}
