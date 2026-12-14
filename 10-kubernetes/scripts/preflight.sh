#!/usr/bin/env bash
set -euo pipefail
source "$(dirname -- "${BASH_SOURCE[0]}")/common.sh"

[[ "$(uname -s)" == Linux ]] || hw10_fail "Estos scripts están preparados para Linux."
if [[ "${CODESPACES:-}" == true ]]; then
    printf 'Entorno detectado: GitHub Codespaces. Se usará el Docker de este Codespace.\n'
else
    printf 'Entorno detectado: Linux. La ejecución también es compatible fuera de Codespaces.\n'
fi
for tool in docker kind kubectl python3; do
    command -v "$tool" >/dev/null || hw10_fail \
        "Falta $tool. install-tools.sh instala kind/kubectl; el Codespace debe tener Docker disponible."
done
docker info >/dev/null 2>&1 || hw10_fail \
    "Docker no es accesible para este usuario. Comprueba docker context ls y docker info en la terminal del Codespace. Si falta Docker, consulta GUIA_CODESPACES.md."
if [[ -n "${DOCKER_CONTEXT:-}" ]]; then
    docker_endpoint="$(docker context inspect "$DOCKER_CONTEXT" --format '{{(index .Endpoints "docker").Host}}')"
else
    docker_endpoint="${DOCKER_HOST:-$(docker context inspect --format '{{(index .Endpoints "docker").Host}}')}"
fi
[[ "$docker_endpoint" == unix://* ]] || hw10_fail \
    "Usa Docker dentro del entorno actual mediante socket unix. El daemon remoto no comparte necesariamente localhost con el Codespace."
[[ "$(docker info --format '{{.OSType}}')" == linux ]] || hw10_fail "El daemon Docker debe usar contenedores Linux."
host_arch="$(uname -m)"
docker_arch="$(docker info --format '{{.Architecture}}')"
case "$host_arch:$docker_arch" in
    aarch64:aarch64|aarch64:arm64|arm64:aarch64|arm64:arm64|x86_64:x86_64|x86_64:amd64) ;;
    *) hw10_fail "Arquitecturas incompatibles: host=$host_arch, Docker=$docker_arch." ;;
esac
case "$host_arch" in
    aarch64|arm64) native_platform=linux/arm64 ;;
    x86_64) native_platform=linux/amd64 ;;
esac
if [[ -n "${DOCKER_DEFAULT_PLATFORM:-}" && "$DOCKER_DEFAULT_PLATFORM" != "$native_platform" ]]; then
    if [[ "$native_platform:$DOCKER_DEFAULT_PLATFORM" != linux/arm64:linux/arm64/v8 ]]; then
        hw10_fail "DOCKER_DEFAULT_PLATFORM=$DOCKER_DEFAULT_PLATFORM fuerza otra arquitectura. En este host corresponde $native_platform. Ejecuta unset DOCKER_DEFAULT_PLATFORM en esta terminal y vuelve a intentar."
    fi
fi
security_options="$(docker info --format '{{json .SecurityOptions}}')"
if [[ "$security_options" == *rootless* ]]; then
    [[ "$(docker info --format '{{.CgroupVersion}}')" == 2 ]] || hw10_fail \
        "kind con Docker rootless necesita cgroup v2. Revisa https://kind.sigs.k8s.io/docs/user/rootless/"
    cgroup_driver="$(docker info --format '{{.CgroupDriver}}')"
    [[ -n "$cgroup_driver" && "$cgroup_driver" != none ]] || hw10_fail \
        "Docker rootless no tiene un driver de cgroups activo; los límites de recursos no serían fiables. Revisa la delegación de systemd."
    printf 'Docker rootless detectado: cgroup v2 y driver activo.\n'
fi
docker_root="$(docker info --format '{{.DockerRootDir}}')"
python3 - "$docker_root" "$HW10_PORT" <<'PY'
import os
import pathlib
import socket
import sys

storage_paths = [pathlib.Path(sys.argv[1])]
containerd_path = pathlib.Path('/var/lib/containerd')
try:
    if containerd_path.is_dir():
        storage_paths.append(containerd_path)
except OSError:
    pass
checked_devices = set()
for path in storage_paths:
    while True:
        try:
            disk = os.statvfs(path)
            device = path.stat().st_dev
            break
        except OSError:
            if path == path.parent:
                raise SystemExit('No se pudo comprobar el espacio libre para Docker.')
            path = path.parent
    if device in checked_devices:
        continue
    checked_devices.add(device)
    free_gib = disk.f_bavail * disk.f_frsize / 2**30
    print(f'Espacio libre en {path}: {free_gib:.1f} GiB.')
    if free_gib < 6:
        raise SystemExit(f'Se necesitan al menos 6 GiB libres en {path} para las imágenes y la construcción. No se ha borrado ningún archivo.')
memory = dict(line.split(':', 1) for line in pathlib.Path('/proc/meminfo').read_text().splitlines())
available_bytes = int(memory['MemAvailable'].split()[0]) * 1024
# /proc/meminfo can describe the VM rather than the development container.
for limit_file, usage_file, stat_file, cache_key in (
    ('/sys/fs/cgroup/memory.max', '/sys/fs/cgroup/memory.current',
     '/sys/fs/cgroup/memory.stat', 'inactive_file'),
    ('/sys/fs/cgroup/memory/memory.limit_in_bytes', '/sys/fs/cgroup/memory/memory.usage_in_bytes',
     '/sys/fs/cgroup/memory/memory.stat', 'total_inactive_file'),
):
    try:
        limit = pathlib.Path(limit_file).read_text().strip()
        if limit != 'max':
            cache = 0
            try:
                stats = dict(line.split() for line in pathlib.Path(stat_file).read_text().splitlines())
                cache = int(stats.get(cache_key, 0))
            except (OSError, ValueError):
                pass
            remaining = max(0, min(int(limit), int(limit) - int(pathlib.Path(usage_file).read_text()) + cache))
            available_bytes = min(available_bytes, remaining)
    except (OSError, ValueError):
        continue
available_gib = available_bytes / 2**30
print(f'RAM disponible para el entorno: {available_gib:.1f} GiB.')
if available_gib < 2:
    raise SystemExit('Se necesitan al menos 2 GiB de RAM disponible para el laboratorio.')
try:
    port = int(sys.argv[2])
    if not 1024 <= port <= 65535:
        raise ValueError()
except ValueError:
    raise SystemExit('HW10_PORT debe ser un puerto entre 1024 y 65535.')
with socket.socket() as sock:
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    try:
        sock.bind(('127.0.0.1', port))
    except OSError as exc:
        raise SystemExit(f'El puerto local {port} no está disponible ({exc}). Usa otro HW10_PORT.')
PY
if docker inspect --type container "$HW10_CONTAINER" >/dev/null 2>&1; then
    hw10_fail "Ya existe el contenedor $HW10_CONTAINER. Revísalo antes de continuar; no se eliminará automáticamente."
fi
if hw10_cluster_exists; then
    hw10_assert_owned_cluster
elif [[ "$?" == 2 ]]; then
    hw10_fail "No se pudo consultar la lista de clústeres kind."
fi
docker info --format 'Docker {{.ServerVersion}} · {{.OSType}}/{{.Architecture}} · cgroup {{.CgroupVersion}}'
kind --version
kubectl version --client
printf 'Comprobaciones previas correctas. API local: 127.0.0.1:%s.\n' "$HW10_PORT"
