#!/usr/bin/env python3
# SPDX-License-Identifier: Apache-2.0
"""Compares the catalogue of two git revisions and writes the difference as JSON.

    python3 Scripts/compare-catalogues.py 1.5.0 HEAD > difference.json
    python3 Scripts/compare-catalogues.py 1.5.0 HEAD --check

Reads the trees from git, so nothing is checked out. `--check` prints the counts and the
new options instead. It fails if HEAD has another version than the base and has no notes
for it, or may refuse a request that was valid without a new major version. Needs only
Python 3.9 and git.
"""
import argparse
import io
import json
import subprocess
import sys
import tarfile

ROOT = "Sources/DiagramProfiles/Catalog/"
MISSING = object()


def git(*arguments):
    return subprocess.run(["git", *arguments], check=True, stdout=subprocess.PIPE).stdout


def pointer(path, key):
    return f"{path}/{str(key).replace('~', '~0').replace('/', '~1')}"


def changes(old, new, path=""):
    """Every place where two JSON values differ, as JSON Pointers."""
    if isinstance(old, dict) and isinstance(new, dict):
        return [c for key in sorted({*old, *new}) for c in changes(old.get(key, MISSING), new.get(key, MISSING), pointer(path, key))]
    if type(old) is type(new) and old == new:
        return []
    if old is MISSING:
        return [{"at": path, "change": "added", "to": new}]
    if new is MISSING:
        return [{"at": path, "change": "removed", "from": old}]
    return [{"at": path, "change": "changed", "from": old, "to": new}]


def schema_nodes(schema, path=""):
    """Every subschema with its place."""
    if not isinstance(schema, dict):
        return
    yield path, schema
    for keyword in ("properties", "patternProperties", "$defs", "definitions", "dependentSchemas"):
        for name, part in schema.get(keyword, {}).items():
            yield from schema_nodes(part, pointer(pointer(path, keyword), name))
    for keyword in ("items", "additionalProperties", "contains", "not", "if", "then", "else", "propertyNames"):
        yield from schema_nodes(schema.get(keyword), pointer(path, keyword))
    for keyword in ("anyOf", "oneOf", "allOf", "prefixItems"):
        for index, part in enumerate(schema.get(keyword, [])):
            yield from schema_nodes(part, pointer(pointer(path, keyword), index))


WIDER_WHEN_LARGER = {"maximum", "exclusiveMaximum", "maxItems", "maxLength", "maxProperties"}
WIDER_WHEN_SMALLER = {"minimum", "exclusiveMinimum", "minItems", "minLength", "minProperties"}
NOTES = {"title", "description", "$comment", "default", "examples"}


def schema_difference(old, new):
    """New optional members and values, and every change that is not plainly wider."""
    before, after = dict(schema_nodes(old)), dict(schema_nodes(new))
    members, values, narrower = [], [], []
    for path in before.keys() - after.keys():
        narrower.append({"at": path, "why": "removed"})
    for path in before.keys() & after.keys():
        a, b = before[path], after[path]
        required = set(b.get("required", [])) - set(a.get("required", []))
        narrower += [{"at": pointer(path, "required"), "why": f"{name} is required"} for name in sorted(required)]
        added = b.get("properties", {}).keys() - a.get("properties", {}).keys()
        members += [pointer(pointer(path, "properties"), name) for name in added - required]
        for keyword in (a.keys() | b.keys()) - NOTES - {"properties", "required", "patternProperties", "$defs", "definitions"}:
            x, y = a.get(keyword, MISSING), b.get(keyword, MISSING)
            if x == y or isinstance(x, dict) and isinstance(y, dict):
                continue
            place = pointer(path, keyword)
            if keyword == "enum" and x is not MISSING and y is not MISSING:
                values += [{"at": path, "value": value} for value in y if value not in x]
                narrower += [{"at": place, "why": f"{json.dumps(value)} is gone"} for value in x if value not in y]
            elif y is MISSING or x is not MISSING and (keyword in WIDER_WHEN_LARGER and y > x or keyword in WIDER_WHEN_SMALLER and y < x):
                values.append({"at": place, "value": None if y is MISSING else y})
            else:
                narrower.append({"at": place, "why": "changed" if x is not MISSING else "added"})
    return {"members": sorted(members), "values": sorted(values, key=str), "narrower": sorted(narrower, key=str)}


class Catalogue:
    def __init__(self, revision):
        self.commit = git("rev-parse", revision + "^{commit}").decode().strip()
        self.tree = git("rev-parse", revision + "^{tree}").decode().strip()
        with tarfile.open(fileobj=io.BytesIO(git("archive", "--format=tar", self.commit))) as archive:
            files = {m.name: archive.extractfile(m).read() for m in archive if m.isfile()}
        self.version = files["VERSION"].decode().strip()
        self.sources = {name: data for name, data in files.items() if name.endswith(".swift")}
        self.data = {name[len(ROOT):-5]: json.loads(data) for name, data in files.items() if name.startswith(ROOT) and name.endswith(".json")}
        self.texts = {f"{m['id']}/{f['id']}/{p['id']}": p for m in self.data["taxonomy"]["models"] for f in m["families"] for p in f["profiles"]}
        self.groups = {}
        for model in self.data["taxonomy"]["models"]:
            self.groups[model["id"]] = {k: v for k, v in model.items() if k != "families"}
            for family in model["families"]:
                self.groups[f"{model['id']}/{family['id']}"] = {k: v for k, v in family.items() if k != "profiles"}
        self.types = set(self.texts)
        sections = files["CHANGELOG.md"].decode().split("\n## ")[1:]
        # The release workflow takes this section as the notes.
        self.notes = next((s.partition("\n")[2].strip() for s in sections if s.split()[0] == self.version), None)
        self.unreleased = next((s.partition("\n")[2].strip() for s in sections if s.split()[0] == "Unreleased"), None)

    def files(self, folder):
        return {name[len(folder) + 1:]: value for name, value in self.data.items() if name.startswith(folder + "/")}

    def part(self, name):
        """One part of the catalogue by type."""
        if name in ("contracts", "cards", "computations"):
            return self.files(name)
        if name == "examples":
            return {key: value["example"] for key, value in self.files("contracts").items()}
        if name in ("accepts", "others"):
            return {key: value[name] for key, value in self.files("contracts").items() if name in value}
        if name == "questions":
            return self.data.get("questions", {}).get("types", {})
        if name == "names":
            return self.data.get("names", {}).get("names", {})
        if name == "forwards":
            return self.data.get("forwards", {}).get("forwards", {})
        return self.data["preparations"]["preparations"]

    def summary(self):
        return {"commit": self.commit, "tree": self.tree, "version": self.version, "types": len(self.types),
                "computations": len(self.files("computations")), "forwards": len(self.part("forwards")),
                "releaseNotes": self.notes is not None, "unreleasedNotes": self.unreleased is not None}


PARTS = ["contracts", "examples", "accepts", "others", "cards", "preparations", "computations", "questions", "names", "forwards"]


def compare(old, new):
    result = {"format": 1, "base": old.summary(), "head": new.summary(),
              "types": {"added": sorted(new.types - old.types), "removed": sorted(old.types - new.types),
                        "text": changes({k: old.texts[k] for k in old.types & new.types}, {k: new.texts[k] for k in old.types & new.types})},
              "groups": changes(old.groups, new.groups),
              "questionList": changes({q["id"]: q for q in old.data.get("questions", {}).get("questions", [])},
                                      {q["id"]: q for q in new.data.get("questions", {}).get("questions", [])})}
    for name in PARTS:
        a, b = old.part(name), new.part(name)
        changed = {}
        for key in sorted(a.keys() & b.keys()):
            x, y = a[key], b[key]
            if name == "contracts":
                x, y = ({k: v for k, v in c.items() if k not in ("example", "accepts", "others")} for c in (x, y))
            if x != y:
                changed[key] = changes(x, y)
        result[name] = {"added": sorted(b.keys() - a.keys()), "removed": sorted(a.keys() - b.keys()), "changed": changed}
    options, narrower = {}, {}
    contracts = old.part("contracts"), new.part("contracts")
    for key in sorted(contracts[0].keys() & contracts[1].keys()):
        for part in ("dataSchema", "contextSchema", "parameterSchema"):
            found = schema_difference(contracts[0][key].get(part) or {}, contracts[1][key].get(part) or {})
            if found["members"] or found["values"]:
                options.setdefault(key, {})[part] = {"members": found["members"], "values": found["values"]}
            if found["narrower"]:
                narrower.setdefault(key, {})[part] = found["narrower"]
    result["newOptions"], result["narrower"] = options, narrower
    result["swift"] = sorted(n for n in old.sources.keys() | new.sources.keys()
                             if n.startswith("Sources/") and old.sources.get(n) != new.sources.get(n))
    result["breaking"] = (
        [f"type {key} is gone" for key in result["types"]["removed"] if key not in new.part("forwards")]
        + [f"forward {key} is gone" for key in result["forwards"]["removed"]]
        + [f"forward {key} leads elsewhere" for key, found in result["forwards"]["changed"].items() if any(c["at"] == "/to" for c in found)]
        + [f"computation {key} is gone" for key in result["computations"]["removed"]]
        + [f"{key} {part}{place['at']}: {place['why']}" for key, parts in narrower.items() for part, places in parts.items() for place in places])
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    parser.add_argument("base")
    parser.add_argument("head")
    parser.add_argument("--check", action="store_true", help="print the counts and fail if this tree can't be released")
    arguments = parser.parse_args()
    result = compare(Catalogue(arguments.base), Catalogue(arguments.head))
    if not arguments.check:
        json.dump(result, sys.stdout, ensure_ascii=False, indent=1, sort_keys=True)
        print()
        return
    for side in ("base", "head"):
        print(side, json.dumps(result[side]))
    for name in ["types", *PARTS]:
        print(f"{name}: {len(result[name]['added'])} added, {len(result[name]['removed'])} removed, {len(result[name].get('changed', []))} changed")
    for key, parts in result["newOptions"].items():
        for part, found in parts.items():
            for option in found["members"] + [f"{v['at']} = {json.dumps(v['value'], ensure_ascii=False)}" for v in found["values"]]:
                print(f"option: {key} {part}{option}")
    for text in result["breaking"]:
        print("may break:", text)
    base, head = result["base"], result["head"]
    if base["version"] == head["version"]:
        print(f"VERSION stays {head['version']}, so a merge releases nothing.")
        return
    print(f"A merge into main tags this tree as {head['version']}.")
    if not head["releaseNotes"]:
        sys.exit(f"CHANGELOG.md has no section for {head['version']}.")
    if result["breaking"] and base["version"].split(".")[0] == head["version"].split(".")[0]:
        sys.exit("A change that may break a request needs a new major version.")


if __name__ == "__main__":
    main()
