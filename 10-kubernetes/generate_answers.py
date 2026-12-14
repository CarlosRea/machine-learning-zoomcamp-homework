"""Generate submission answers only after the Docker and kind checks succeed."""
from __future__ import annotations

import json
from datetime import datetime, timezone
from pathlib import Path

from check_api import validate_response

ROOT = Path(__file__).resolve().parent
RESULTS = ROOT / "results"
REFLECTION = (
    "A practical takeaway is that I can test an ML deployment inside GitHub "
    "Codespaces using kind, without creating a managed Kubernetes cluster. Deployments "
    "manage the application Pods, while a ClusterIP Service provides a stable "
    "endpoint selected by labels. I can validate the API through port-forwarding "
    "and keep resource requests and autoscaling limits in version-controlled YAML files."
)


def read(name: str) -> dict:
    return json.loads((RESULTS / name).read_text())


def main() -> None:
    status = (RESULTS / "run-status.txt").read_text().split()[0]
    if status not in {"RUNNING", "SUCCESS"}:
        raise ValueError("The latest execution failed; run scripts/run.sh successfully first")
    docker = read("docker-response.json")
    kubernetes = read("kubernetes-response.json")
    for result in (docker, kubernetes):
        validate_response(result)
    difference = abs(docker["conversion_probability"] - kubernetes["conversion_probability"])
    if difference > 0.005 or docker["conversion"] != kubernetes["conversion"]:
        raise ValueError("The Docker and Kubernetes responses do not match")
    service = read("service.json")
    default_service = read("default-service.json")
    hpa = read("hpa.json")
    pods = read("pods.json")
    if not pods.get("items"):
        raise ValueError("No application Pods were recorded")
    ready = [
        pod for pod in pods["items"]
        if pod.get("metadata", {}).get("labels", {}).get("app") == "subscription"
        and pod.get("status", {}).get("phase") == "Running"
        and any(c.get("type") == "Ready" and c.get("status") == "True"
                for c in pod.get("status", {}).get("conditions", []))
    ]
    if not ready:
        raise ValueError("No Running and Ready subscription Pod was recorded")
    pod = ready[0]
    port = pod["spec"]["containers"][0]["ports"][0]["containerPort"]
    if service["metadata"]["name"] != "subscription" or service["spec"]["type"] != "ClusterIP":
        raise ValueError("Unexpected application Service name or type")
    if service["spec"]["ports"][0]["port"] != 80 or service["spec"]["ports"][0]["targetPort"] != 9696:
        raise ValueError("Unexpected application Service ports")
    if service["spec"]["selector"] != {"app": "subscription"}:
        raise ValueError("Unexpected Service selector")
    if default_service["metadata"]["name"] != "kubernetes":
        raise ValueError("Expected the default kubernetes Service")
    if default_service["spec"]["type"] != "ClusterIP" or port != 9696:
        raise ValueError("Unexpected Service type or application port")
    target_ref = hpa["spec"]["scaleTargetRef"]
    if (hpa["spec"]["maxReplicas"] != 3 or hpa["spec"]["minReplicas"] != 1
            or target_ref["kind"] != "Deployment" or target_ref["name"] != "subscription"):
        raise ValueError("Unexpected HPA target or replica bounds")
    versions = (RESULTS / "versions.txt").read_text().strip()
    environment = read("environment.json")
    if type(environment.get("codespaces_detected")) is not bool:
        raise ValueError("Missing environment detection result")
    expected_environment = "github-codespaces" if environment["codespaces_detected"] else "linux"
    if environment.get("environment") != expected_environment:
        raise ValueError("Inconsistent environment detection result")
    answers = {
        "course": "ML Zoomcamp 2026",
        "homework": 10,
        "q1": f"{docker['conversion_probability']:.3f}",
        "q2": versions,
        "q3": "Pod",
        "q4": default_service["spec"]["type"],
        "q5": "kind load docker-image",
        "q6": port,
        "q7": "app: subscription",
        "q8": hpa["spec"]["maxReplicas"],
        "q9_reflection_draft": REFLECTION,
        "validation": {
            "checked_at_utc": datetime.now(timezone.utc).isoformat(),
            "docker_probability": docker["conversion_probability"],
            "kubernetes_probability": kubernetes["conversion_probability"],
            "absolute_difference": difference,
            "docker_and_kind_checked": True,
            "environment": environment,
            "environment_detection_note": "Codespaces detection uses CODESPACES=true; account quota and billing are not queried.",
            "hpa_scaling_observed": False,
        },
    }
    target = ROOT / "answers_hw10_2026.json"
    target.write_text(json.dumps(answers, indent=2) + "\n")
    lines = ["# Homework 10 — answers from this execution", "", "| Question | Answer |", "|---|---|"]
    for number in (1, 3, 4, 5, 6, 7, 8):
        lines.append(f"| Q{number} | {answers[f'q{number}']} |")
    lines += ["", "## Q2 — actual environment", "", "```text", versions, "```", "",
              f"Detected environment: {environment['environment']} ({environment['architecture']}).", "",
              "## Q9 — reflection draft", "", REFLECTION, "",
              "Docker and kind returned matching predictions. This does not claim that HPA scaling was observed.", "",
              "Submit the real time spent and the URL of the published repository folder.", ""]
    (RESULTS / "ANSWERS.md").write_text("\n".join(lines))
    print(json.dumps(answers, indent=2))


if __name__ == "__main__":
    main()
