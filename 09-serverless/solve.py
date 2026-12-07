"""Measure HW09 Q1-Q5 and test the official handler. Q6 requires invoke.py."""
from __future__ import annotations

import importlib.metadata
import json
import math
import os
import platform
from datetime import datetime, timezone
from pathlib import Path

from prepare import ROOT, verify_assets


def write_json(name: str, data: dict) -> None:
    (ROOT / name).write_text(
        json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8"
    )


def main() -> None:
    # Validate the artifacts before the official module loads the ONNX session.
    assets = verify_assets()
    # Prevent an inherited setting from selecting a different, unverified model.
    os.environ["MODEL_PATH"] = str(ROOT / "hair_classifier_v1.onnx")

    import numpy as np
    from PIL import Image
    from lambda_function import (
        INPUT_NAME, OUTPUT_NAME, lambda_handler, prepare_image, session,
    )

    with Image.open(ROOT / "sample.jpeg") as original:
        image_size = list(original.size)
        image = original.convert("RGB")
    tensor = prepare_image(image)
    if tensor.shape != (1, 3, 200, 200) or tensor.dtype != np.float32:
        raise ValueError(f"Tensor inesperado: {tensor.shape}, {tensor.dtype}")

    output = session.run([OUTPUT_NAME], {INPUT_NAME: tensor})[0]
    probability = float(output.reshape(-1)[0])
    first_red = float(tensor[0, 0, 0, 0])
    if not math.isfinite(probability) or not 0 <= probability <= 1:
        raise ValueError(f"La salida no es una probabilidad: {probability}")

    dockerfile = (ROOT / "Dockerfile").read_text(encoding="utf-8")
    base_line = next(line for line in dockerfile.splitlines() if line.startswith("FROM "))
    base_image = base_line.split()[1].split("@")[0]
    sample_url = json.loads(
        (ROOT / "asset_manifest.json").read_text(encoding="utf-8")
    )["sample_image"]["url"]

    # Exercise both event shapes. These are local calls, NOT Docker invocations.
    payload = {"image_url": sample_url}
    handler_responses = {}
    for label, event in (
        ("direct_event", payload),
        ("api_gateway_event", {"body": json.dumps(payload)}),
    ):
        response = lambda_handler(event, None)
        if response.get("statusCode") != 200:
            raise RuntimeError(f"Handler local fallido: {response}")
        body = json.loads(response["body"])
        if type(body.get("straight")) is not bool:
            raise TypeError("El handler no ha devuelto un booleano straight.")
        if not math.isclose(
            float(body["straight_probability"]), probability, abs_tol=0.00001
        ):
            raise ValueError("El handler local no coincide con la inferencia del archivo.")
        handler_responses[label] = response

    previous = {}
    answers_path = ROOT / "answers_hw09_2026.json"
    if answers_path.exists():
        previous = json.loads(answers_path.read_text(encoding="utf-8"))
    answers = {
        "q1": OUTPUT_NAME,
        "q2": f"{tensor.shape[2]}x{tensor.shape[3]}",
        "q3": round(first_red, 3),
        "q4": round(probability, 3),
        "q5": base_image,
        "q6": None,
        "q7_reflection": previous.get("q7_reflection", ""),
    }
    details = {
        "executed_at_utc": datetime.now(timezone.utc).isoformat(),
        "scope": "local Python inference and handler; Docker not tested by this script",
        "python": platform.python_version(),
        "platform": platform.platform(),
        "versions": {
            name: importlib.metadata.version(name)
            for name in ("numpy", "onnxruntime", "Pillow")
        },
        "assets": assets,
        "image_size": image_size,
        "tensor_shape": list(tensor.shape),
        "tensor_dtype": str(tensor.dtype),
        "inputs": [
            {"name": node.name, "shape": node.shape, "type": node.type}
            for node in session.get_inputs()
        ],
        "outputs": [
            {"name": node.name, "shape": node.shape, "type": node.type}
            for node in session.get_outputs()
        ],
        "providers": session.get_providers(),
        "q3_raw": first_red,
        "q4_raw": probability,
        "local_handler_responses": handler_responses,
    }
    write_json("local_results.json", details)
    write_json("answers_hw09_2026.json", answers)
    print(json.dumps(answers, indent=2, ensure_ascii=False))
    print(f"Q3 sin redondear: {first_red:.12f}")
    print(f"Q4 sin redondear: {probability:.12f}")
    print("Guardados local_results.json y answers_hw09_2026.json.")
    print("Q6 sigue pendiente. Arranca Docker y ejecuta invoke.py.")
    print("Si repites solve.py, Q6 se reinicia; vuelve a ejecutar invoke.py después.")


if __name__ == "__main__":
    main()
