# Swift-Diagram-Catalog

What every diagram type says, which data it takes, and what has to be computed first. The common ground below the packages that draw diagrams.

```swift
.package(url: "https://github.com/ThorFuchs/Swift-Diagram-Catalog.git", from: "0.1.0")
```

**Status:** before 1.0, see the [changelog](CHANGELOG.md). Taken over so far from [Swift-Diagram-Engine](https://github.com/ThorFuchs/Swift-Diagram-Engine) and [Swift-Chart-Graphics](https://github.com/ThorFuchs/Swift-Chart-Graphics), which still use their own copies.

| | Types |
|---|---:|
| Taxonomy: `model/family/profile` | 352 |
| Contract: JSON Schemas for data, context and parameters, constraints, roles, an example | 352 |
| Preparation: what has to be computed from raw rows | 352 |
| Card: what the diagram says and what it is not for | 352 |

## Same bars, different diagrams

A histogram and a column chart both draw bars. They keep their own type, contract and card, because they answer different questions:

| | Histogram | Column chart |
|---|---|---|
| Type | `sample-populations/histogram/sample-frequency-histogram` | `keyed-measures/bar/vertical-category-column` |
| Answers | How are the values distributed? | Which category is larger, and by how much? |
| Reading | The axis is a number line, and neighbouring bars belong together | Every column is a named category, and their order is a choice |
| Hides | How much the picture depends on the bin width | The spread behind each total or mean |
| Preparation | `bin`, `count` | none |

## Use

```swift
import DiagramProfiles

let catalogue = try DiagramCatalogue.bundled()
let type = DiagramType("sample-populations/histogram/sample-frequency-histogram")!

catalogue.cards[type]?.notFor           // [Compare named categories → vertical-category-column, …]
catalogue.preparations[type]            // tabular: bin, count
let validator = try catalogue.contracts[type]!.validator()
try validator.violations(data: data, context: context, parameters: parameters)
```

Keep the catalogue and the validators. Compiling a contract's schemas takes far longer than checking data against them.

## What belongs here

| Here | Elsewhere |
|---|---|
| Models, families, profiles | Which engine draws a type, recipes: Swift-Diagram-Engine |
| Contracts, constraints, examples | Drawing: Chart Graphics, Graph Graphics and the other renderers |
| Cards | Styles: Swift-Styles |
| The names of the operations a type needs | The operations themselves: [Swift-Pivot](https://github.com/ThorFuchs/Swift-Pivot) |

The module is called `DiagramProfiles` and not `DiagramCatalog`, the name of the engine's module. Both can be linked into one app, so each package can move over when it is ready.

## Files

Everything lies as plain JSON in [`Sources/DiagramProfiles/Catalog`](Sources/DiagramProfiles/Catalog), one file per type. There is no generated second copy.

- `taxonomy.json`: models with their families and profiles
- `contracts/<model>/<family>/<profile>.json`
- `cards/<model>/<family>/<profile>.json`
- `preparations.json`

### Writing a card

`answers` holds questions a reader could ask. `notFor` names a need and the type that serves it better. `reading` explains the diagram to someone who has never seen it. `emphasizes` and `hides` belong together: a card without a drawback isn't finished. Every type has a card, and the tests fail for a new type without one. `misuse` lists ways to mislead with it, `caption` a sentence with the parts to fill in braces, `example` one typical use. No scores: a number for "supports comparison" can't be checked.

### Until the other packages have moved

The engine and Chart Graphics still edit their contracts themselves. `Tools/import_contracts.py` brings their changes over; [`Tools/imported.json`](Tools/imported.json) names the revisions. Where the two differ, the engine's contract counts, and the same file lists the type. Cards and preparations are written here.

A new type can also start here. Its contract then names `Swift-Diagram-Catalog` as its `origin`, and the import leaves it alone. Once the engine has the same contract, the import takes it from there; if the two differ, it stops. At the moment there are none: the engine has all contracts.

## Known gaps

- The engine's main branch has a recipe for every type; its last release, 0.8.0, has them for 239.
- 35 contracts differ in Chart Graphics, three of them even in their columns' names: both gauges and `radial-hierarchy`.
- The contracts still carry the engine's `recommendWhen` and `avoidWhen`. For people who choose a diagram, the card counts.
- Preparations were assigned by reading the contracts. Of the operations they name, Swift-Pivot has `bin`, `count`, `share`, `cumulative`, `rank`, `difference`, `date-part`, `sort`, `complete` and `group` so far. `unpivot`, `pivot`, `normalize`, `allocate`, `ratio`, `sequence`, `window` and all statistical ones are missing.
- Constraints are prose here. The engine checks those of 248 types with rules, and those of 104 types not yet.

## Development

Swift 6.2 or later. The only dependency is [Swift-JSON](https://github.com/ThorFuchs/Swift-JSON).

```sh
swift test
```

To release, merge a pull request that changes `VERSION` and adds the section to `CHANGELOG.md`. The workflow *Release* then creates the tag and the GitHub release. Tags are never moved or deleted.

Apache License 2.0.
