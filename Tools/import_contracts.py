#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Take over taxonomy and contracts from Swift-Diagram-Engine and Swift-Chart-Graphics.

    python3 Tools/import_contracts.py ../Swift-Diagram-Engine ../Swift-Chart-Graphics

Until both packages read their contracts from here, they are still edited
there. Running this again brings the changes over. Cards and preparations are
written here and stay as they are. Delete this file once the packages have
moved.
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "Sources/DiagramProfiles/Catalog"


def write(path: Path, value) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def revision(checkout: Path) -> str:
    return subprocess.run(["git", "-C", checkout, "rev-parse", "HEAD"], check=True, capture_output=True, text=True).stdout.strip()


def present(**members) -> dict:
    return {key: value for key, value in members.items() if value is not None}


def taxonomy(engine: Path) -> list[dict]:
    source = json.loads((engine / "Sources/DiagramCatalog/Resources/taxonomy.json").read_text(encoding="utf-8"))
    # The accounting lanes list techniques and sources out of scope, not diagram types.
    return [present(
        id=model["id"], name=model["name"], purpose=model["purpose"], relations=model.get("relations"),
        selectionBoundary=model.get("selectionBoundary"),
        families=[{
            "id": family["id"], "name": family["name"], "purpose": family["purpose"],
            "profiles": [{"id": p["id"], "name": p["name"], "purpose": p["purpose"]} for p in family["profiles"]],
        } for family in model["families"]],
    ) for model in source["models"] if model["classification"] == "semantic-model"]


def engine_contract(specimen: dict) -> dict:
    data, parameters, example = specimen["input"], specimen["parameters"], specimen["example"]
    return present(
        type=specimen["selector"], origin="Swift-Diagram-Engine", status=specimen["status"],
        semantics=specimen["semantics"], constraints=data["constraints"], roles=data["roles"],
        options=parameters["options"], presentation=parameters["presentation"],
        derivationBoundary=data.get("derivationBoundary"),
        dataSchema=data["dataSchema"], contextSchema=data.get("contextSchema"), parameterSchema=parameters["schema"],
        example=present(data=example["data"], context=example.get("context"), parameters=example.get("parameters")),
    )


def chart_contract(selector: str, contract: dict) -> dict:
    return present(
        type=selector, origin="Swift-Chart-Graphics", status="draft",
        semantics={"purpose": contract["purpose"], "relations": [], "recommendWhen": [], "avoidWhen": []},
        constraints=contract["constraints"], roles=[], options=[], presentation={},
        dataSchema=contract["dataSchema"], contextSchema=contract["contextSchema"], parameterSchema=contract["parameterSchema"],
        example=contract["example"],
    )


def main() -> None:
    engine, charts = map(Path, sys.argv[1:3])
    models = taxonomy(engine)
    known = {f"{m['id']}/{f['id']}/{p['id']}" for m in models for f in m["families"] for p in f["profiles"]}

    specimens = json.loads((engine / "Sources/DiagramCatalog/Resources/specimens.json").read_text(encoding="utf-8"))["specimens"]
    contracts = {s["selector"]: engine_contract(s) for s in specimens}
    if len(contracts) != len(specimens):
        raise SystemExit("two specimens describe the same type")
    local = json.loads((charts / "Sources/ChartGraphicsCore/Contracts.json").read_text(encoding="utf-8"))
    for selector, contract in local.items():
        if selector not in contracts:
            contracts[selector] = chart_contract(selector, contract)
            continue
        mine = contracts[selector]
        for key in ("dataSchema", "contextSchema", "parameterSchema", "constraints"):
            if contract[key] != mine.get(key):
                raise SystemExit(f"{selector}: {key} differs between the two packages")

    unknown = sorted(set(contracts) - known)
    if unknown:
        raise SystemExit(f"contracts without a type: {unknown}")
    wanted = {CATALOG / "contracts" / f"{selector}.json" for selector in contracts}
    for path in (CATALOG / "contracts").rglob("*.json"):
        if path not in wanted:
            path.unlink()
    for selector, contract in contracts.items():
        write(CATALOG / "contracts" / f"{selector}.json", contract)
    write(CATALOG / "taxonomy.json", {"models": models})
    write(ROOT / "Tools/imported.json", {"Swift-Diagram-Engine": revision(engine), "Swift-Chart-Graphics": revision(charts)})
    print(f"{len(known)} types, {len(contracts)} contracts")


if __name__ == "__main__":
    main()
