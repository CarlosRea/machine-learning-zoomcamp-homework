"""Invoke the real local Lambda container and record the measured Q6."""
from __future__ import annotations

import argparse
import json
import math
from datetime import datetime, timezone
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=9000)
    args = parser.parse_args()
    if not 1 <= args.port <= 65535:
        parser.error("--port debe estar entre 1 y 65535")

    answers_path = ROOT / "answers_hw09_2026.json"
    results_path = ROOT / "local_results.json"
    if not answers_path.exists() or not results_path.exists():
        raise FileNotFoundError("Ejecuta solve.py antes de invocar el contenedor.")

    manifest = json.loads((ROOT / "asset_manifest.json").read_text(encoding="utf-8"))
    payload = {"image_url": manifest["sample_image"]["url"]}
    endpoint = (
        f"http://127.0.0.1:{args.port}"
        "/2015-03-31/functions/function/invocations"
    )
    request = Request(
        endpoint,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urlopen(request, timeout=120) as response:
        wrapper = json.load(response)
    if wrapper.get("statusCode") != 200:
        raise RuntimeError(f"La invocación no devolvió statusCode=200: {wrapper}")
    if not isinstance(wrapper.get("body"), str):
        raise TypeError("Se esperaba body como string JSON del handler oficial.")
    body = json.loads(wrapper["body"])
    probability = float(body["straight_probability"])
    if not math.isfinite(probability) or not 0 <= probability <= 1:
        raise ValueError(f"Probabilidad inválida: {probability}")
    if type(body.get("straight")) is not bool:
        raise TypeError("La predicción straight debe ser booleana.")

    local = json.loads(results_path.read_text(encoding="utf-8"))
    difference = abs(probability - float(local["q4_raw"]))
    if difference > 0.02:
        raise ValueError(
            f"Q4 y Q6 difieren {difference:.6f}. "
            "Comprueba modelo, imagen y preprocesado antes de entregar."
        )

    evidence = {
        "executed_at_utc": datetime.now(timezone.utc).isoformat(),
        "endpoint": endpoint,
        "request": payload,
        "lambda_response": wrapper,
        "parsed_body": body,
        "difference_from_local": difference,
        "q6": round(probability, 3),
    }
    (ROOT / "container_response.json").write_text(
        json.dumps(evidence, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    answers = json.loads(answers_path.read_text(encoding="utf-8"))
    answers["q6"] = round(probability, 3)
    answers_path.write_text(
        json.dumps(answers, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )
    print(json.dumps(wrapper, indent=2, ensure_ascii=False))
    print(f"Q6 = {probability:.3f}; diferencia respecto a Q4 = {difference:.9f}")
    print("Guardada evidencia en container_response.json y actualizado q6.")


if __name__ == "__main__":
    main()
