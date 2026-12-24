#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Take over taxonomy and contracts from Swift-Diagram-Engine and Swift-Chart-Graphics.

    python3 Tools/import_contracts.py ../Swift-Diagram-Engine ../Swift-Chart-Graphics

Until both packages read their contracts from here, they are still edited
there. Running this again brings the changes over. Cards and preparations are
written here and stay as they are, and so do the types whose contract names
this package as its origin, until the engine has the same contract. Delete this
file once the packages have moved.
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
CATALOG = ROOT / "Sources/DiagramProfiles/Catalog"
HERE = "Swift-Diagram-Catalog"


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


def written_here() -> list[str]:
    contracts = (json.loads(path.read_text(encoding="utf-8")) for path in (CATALOG / "contracts").rglob("*.json"))
    return sorted(contract["type"] for contract in contracts if contract["origin"] == HERE)


def place(items: list[dict], source: list[dict], id: str, **changes) -> dict:
    """The entry with this id, taken over from `source` in alphabetical order if it is missing."""
    found = next((item for item in items if item["id"] == id), None)
    if found is None:
        found = next(item for item in source if item["id"] == id) | changes
        items.insert(next((i for i, item in enumerate(items) if item["id"] > id), len(items)), found)
    return found


def keep(models: list[dict], selectors: list[str]) -> None:
    """Add the types written here to an imported taxonomy."""
    current = json.loads((CATALOG / "taxonomy.json").read_text(encoding="utf-8"))["models"]
    for selector in selectors:
        items, source = models, current
        for id, children in zip(selector.split("/"), ("families", "profiles", None)):
            entry = place(items, source, id, **({children: []} if children else {}))
            if children:
                source = next(item for item in source if item["id"] == id)[children]
                items = entry[children]


def main() -> None:
    engine, charts = map(Path, sys.argv[1:3])
    models = taxonomy(engine)
    known = {f"{m['id']}/{f['id']}/{p['id']}" for m in models for f in m["families"] for p in f["profiles"]}

    specimens = json.loads((engine / "Sources/DiagramCatalog/Resources/specimens.json").read_text(encoding="utf-8"))["specimens"]
    contracts = {s["selector"]: engine_contract(s) for s in specimens}
    if len(contracts) != len(specimens):
        raise SystemExit("two specimens describe the same type")
    local = json.loads((charts / "Sources/ChartGraphicsCore/Contracts.json").read_text(encoding="utf-8"))
    different = []
    for selector, contract in local.items():
        if selector not in contracts:
            contracts[selector] = chart_contract(selector, contract)
            continue
        # The engine's contract counts: diagram documents are written against it,
        # and the engine translates them for Chart Graphics.
        parts = ("dataSchema", "contextSchema", "parameterSchema", "constraints")
        if any(contract[part] != contracts[selector].get(part) for part in parts):
            different.append(selector)

    mine = written_here()
    for selector in [selector for selector in mine if selector in known]:
        own = json.loads((CATALOG / "contracts" / f"{selector}.json").read_text(encoding="utf-8"))
        if own | {"origin": ""} != contracts.get(selector, {}) | {"origin": ""}:
            raise SystemExit(f"{selector}: the engine describes this type differently, decide which contract counts")
        mine.remove(selector)
    keep(models, mine)

    unknown = sorted(set(contracts) - known)
    if unknown:
        raise SystemExit(f"contracts without a type: {unknown}")
    wanted = {CATALOG / "contracts" / f"{selector}.json" for selector in [*contracts, *mine]}
    for path in (CATALOG / "contracts").rglob("*.json"):
        if path not in wanted:
            path.unlink()
    for selector, contract in contracts.items():
        write(CATALOG / "contracts" / f"{selector}.json", contract)
    write(CATALOG / "taxonomy.json", {"models": models})
    write(ROOT / "Tools/imported.json", {
        "Swift-Diagram-Engine": revision(engine), "Swift-Chart-Graphics": revision(charts),
        "differentInChartGraphics": sorted(different),
    })
    print(f"{len(known)} types, {len(contracts)} contracts, and {len(mine)} types written here")
    print(f"{len(different)} contracts differ in Swift-Chart-Graphics, see Tools/imported.json")


if __name__ == "__main__":
    main()
