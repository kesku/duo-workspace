#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
source Scripts/build-environment.sh
swift build --product duo-probe --scratch-path "$DUO_BUILD_ROOT/swift"
probe="$(swift build --show-bin-path --scratch-path "$DUO_BUILD_ROOT/swift")/duo-probe"
# Use disposable serials each run so a previous experiment cannot seed placement.
python3 - "$probe" <<'PY'
import json
import secrets
import subprocess
import sys

def sample(serial, action):
    result = subprocess.run([sys.argv[1], "--identity-sample", str(serial), action], text=True, stdout=subprocess.PIPE)
    print(result.stdout, end="", flush=True)
    result.check_returncode()
    rows = [json.loads(line) for line in result.stdout.splitlines()]
    if not rows or rows[-1].get("originalLayoutRestored") is not True:
        raise RuntimeError("The probe did not confirm restoration of the original display layout.")
    return rows

a = secrets.randbelow(2**31 - 1) + 1
b = a + 2**31

def event(rows, stage):
    return next((row for row in rows if row["stage"] == stage), None)

def origin(row):
    return row["x"], row["y"]

clients = {}
for name, serial, side in [("A", a, "left"), ("B", b, "right")]:
    rows = sample(serial, side)
    initial = event(rows, "attached")
    placed = event(rows, "arranged")
    resized = [row for row in rows if row["stage"] == "resized"]
    assert initial["serial"] == serial
    clients[name] = initial, placed
    print(json.dumps({"client": name, "uuidSurvivedResize": None if len(resized) != 2 else all(row["uuid"] == initial["uuid"] for row in resized),
                      "placementAfterResize": None if not placed or len(resized) != 2 else origin(resized[-1]) == origin(placed)}))

for name, (initial, placed) in clients.items():
    again = event(sample(initial["serial"], "observe"), "attached")
    print(json.dumps({"client": name, "uuidRestored": initial["uuid"] == again["uuid"],
                      "placementRestored": None if not placed else origin(placed) == origin(again),
                      "distinctClientUUIDs": clients["A"][0]["uuid"] != clients["B"][0]["uuid"]}), flush=True)

first = event(sample(0, "observe"), "attached")
second = event(sample(0, "observe"), "attached")
print(json.dumps({"randomSerialControl": True, "uuidRestored": first["uuid"] == second["uuid"]}))
PY
