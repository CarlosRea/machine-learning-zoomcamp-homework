"""Download and verify the exact assets required by ML Zoomcamp HW09 2026."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parent
ASSETS = {
    "model": "hair_classifier_v1.onnx",
    "external_data": "hair_classifier_v1.onnx.data",
    "sample_image": "sample.jpeg",
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as stream:
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def manifest() -> dict:
    return json.loads((ROOT / "asset_manifest.json").read_text(encoding="utf-8"))


def verify_assets() -> dict:
    checks = {}
    definitions = manifest()
    for key, name in ASSETS.items():
        path = ROOT / name
        if not path.is_file():
            raise FileNotFoundError(f"Falta {name}. Ejecuta primero prepare.py.")
        actual = sha256(path)
        expected = definitions[key]["sha256"]
        if actual != expected:
            raise ValueError(f"SHA-256 incorrecto: {name}\nEsperado: {expected}\nReal: {actual}")
        checks[name] = {"sha256": actual, "bytes": path.stat().st_size}
    return checks


def main() -> None:
    definitions = manifest()
    for key, name in ASSETS.items():
        target = ROOT / name
        expected = definitions[key]["sha256"]
        if target.exists():
            if sha256(target) != expected:
                raise ValueError(
                    f"{name} ya existe pero no coincide con el manifiesto. "
                    "Revisa o aparta ese archivo antes de volver a descargarlo."
                )
            print(f"OK (existente): {name}")
            continue

        partial = target.with_name(target.name + ".part")
        print(f"Descargando {name}...", flush=True)
        try:
            with urlopen(definitions[key]["url"], timeout=120) as response:
                with partial.open("wb") as stream:
                    while chunk := response.read(1024 * 1024):
                        stream.write(chunk)
            actual = sha256(partial)
            if actual != expected:
                raise ValueError(f"SHA-256 incorrecto al descargar {name}: {actual}")
            partial.replace(target)
        except Exception:
            partial.unlink(missing_ok=True)
            raise
        print(f"OK: {name} ({target.stat().st_size:,} bytes)")

    print(json.dumps(verify_assets(), indent=2))
    print("Los tres archivos coinciden con el manifiesto oficial.")


if __name__ == "__main__":
    main()
