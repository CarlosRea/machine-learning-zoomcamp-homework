"""Check that the reference model, API, dependencies and manifests are unchanged."""
from __future__ import annotations

import ast
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent


def main() -> None:
    manifest = json.loads((ROOT / "source_info.json").read_text())
    failures = []
    for item in manifest["reference_files"]:
        file = ROOT / item["path"]
        actual = hashlib.sha256(file.read_bytes()).hexdigest()
        if actual != item["sha256"]:
            failures.append(item["path"])
    if failures:
        raise SystemExit("Reference files changed: " + ", ".join(failures))
    client_source = ast.parse((ROOT / "app/q6_test.py").read_text())
    payload_node = next(
        node.value for node in client_source.body
        if isinstance(node, ast.Assign)
        and any(isinstance(target, ast.Name) and target.id == "client" for target in node.targets)
    )
    if ast.literal_eval(payload_node) != json.loads((ROOT / "sample_lead.json").read_text()):
        raise SystemExit("sample_lead.json does not match the official q6_test.py payload")
    print(f"Verified {len(manifest['reference_files'])} reference files and the official sample payload.")


if __name__ == "__main__":
    main()
