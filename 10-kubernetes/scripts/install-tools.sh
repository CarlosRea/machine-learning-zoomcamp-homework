#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

# These pins match the Kubernetes node image in kind-config.yaml.
kind_version=v0.33.0
kubectl_version=v1.37.0
[[ "$(uname -s)" == Linux ]] || hw10_fail "Este instalador admite Linux."
case "$(uname -m)" in
    aarch64|arm64) arch=arm64 ;;
    x86_64|amd64) arch=amd64 ;;
    *) hw10_fail "Arquitectura no soportada: $(uname -m)." ;;
esac
for tool in curl sha256sum install awk; do
    command -v "$tool" >/dev/null || hw10_fail "Falta $tool."
done
mkdir -p "$HW10_ROOT/.tools/bin"
download_dir="$(mktemp -d "$HW10_ROOT/.tools/download.XXXXXX")"
trap 'rm -rf -- "$download_dir"' EXIT
fetch() { curl --fail --location --retry 3 --connect-timeout 15 --max-time 180 "$1" -o "$2"; }
verify() {
    local expected
    expected="$(awk 'NR == 1 {print $1}' "$2")"
    [[ "$expected" =~ ^[[:xdigit:]]{64}$ ]] || hw10_fail "Checksum SHA-256 no válido para $1."
    printf '%s  %s\n' "$expected" "$1" | sha256sum --check --status || hw10_fail "Checksum incorrecto para $1."
}
kind_url="https://github.com/kubernetes-sigs/kind/releases/download/$kind_version/kind-linux-$arch"
fetch "$kind_url" "$download_dir/kind"
fetch "$kind_url.sha256sum" "$download_dir/kind.sha256sum"
verify "$download_dir/kind" "$download_dir/kind.sha256sum"
kubectl_url="https://dl.k8s.io/release/$kubectl_version/bin/linux/$arch/kubectl"
fetch "$kubectl_url" "$download_dir/kubectl"
fetch "$kubectl_url.sha256" "$download_dir/kubectl.sha256"
verify "$download_dir/kubectl" "$download_dir/kubectl.sha256"
install -m 0755 "$download_dir/kind" "$HW10_ROOT/.tools/bin/kind"
install -m 0755 "$download_dir/kubectl" "$HW10_ROOT/.tools/bin/kubectl"
"$HW10_ROOT/.tools/bin/kind" --version
"$HW10_ROOT/.tools/bin/kubectl" version --client
printf 'Binarios verificados e instalados en %s/.tools/bin. Los scripts los encuentran automáticamente.\n' "$HW10_ROOT"
