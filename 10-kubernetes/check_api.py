"""Validate the reference API using only Python's standard library."""
from __future__ import annotations

import argparse
import json
import math
from pathlib import Path
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parent


def get_json(url: str, payload: dict | None = None) -> dict:
    data = None if payload is None else json.dumps(payload).encode("utf-8")
    request = Request(url, data=data, headers={"Content-Type": "application/json"})
    with urlopen(request, timeout=30) as response:
        if response.status != 200:
            raise RuntimeError(f"Unexpected HTTP status: {response.status}")
        return json.load(response)


def validate_response(result: dict) -> None:
    if set(result) != {"conversion_probability", "conversion"}:
        raise ValueError(f"Unexpected response schema: {result!r}")
    probability = result["conversion_probability"]
    if type(probability) not in (int, float) or not math.isfinite(probability):
        raise ValueError("The probability must be a finite number")
    if not 0 <= probability <= 1:
        raise ValueError("The probability must be in [0, 1]")
    if type(result["conversion"]) is not bool:
        raise ValueError("conversion must be a boolean")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--url", default="http://127.0.0.1:19696", help="API base URL")
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    base = args.url.rstrip("/")
    expected = json.loads((ROOT / "app/model_metadata.json").read_text())
    health = get_json(base + "/health")
    if health.get("status") != "ok":
        raise ValueError(f"API health check failed: {health!r}")
    for key in ("model_sha256", "feature_defaults_sha256"):
        if health.get(key) != expected[key]:
            raise ValueError(f"Wrong reference artifact: {key} mismatch")
    payload = json.loads((ROOT / "sample_lead.json").read_text())
    result = get_json(base + "/predict", payload)
    validate_response(result)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(json.dumps(result, indent=2) + "\n")
    print(json.dumps(result, indent=2))
    print(f"Q1 = {result['conversion_probability']:.3f}")


if __name__ == "__main__":
    main()
