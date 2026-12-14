# Verification scope

- `local-python.json`: observed local HTTP verification using Python 3.11.15 and the exact dependency lock.
- `local-python-response.json`: prediction returned by that local API.
- `official-client.txt`: output from the unmodified official `q6_test.py` against that API.
- `image-platforms.json`: inspected registry indexes showing AMD64 and ARM64 support for the pinned Python and uv images.
- `project-checks.json`: syntax, reference integrity, manifest relationships, guarded answer generation and the actual tool installation check on Linux AMD64.

These records do not represent Docker, kind or GitHub Codespaces execution. Those checks must be run on the intended host and are written to `results/`.
