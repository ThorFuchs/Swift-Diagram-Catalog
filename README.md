# Swift-Diagram-Catalog

What every diagram type says, which data it takes, and what has to be computed first. The common ground below the packages that draw diagrams.

```swift
.package(url: "https://github.com/ThorFuchs/Swift-Diagram-Catalog.git", from: "1.0.0")
```

**Status:** 1.0, see the [changelog](CHANGELOG.md). A new major version is the only one that takes a key or a field away. [Swift-Diagram-Engine](https://github.com/ThorFuchs/Swift-Diagram-Engine) and [Swift-Chart-Graphics](https://github.com/ThorFuchs/Swift-Chart-Graphics) read their contracts from here.

| | Types |
|---|---:|
| Taxonomy: `model/family/profile` | 342 |
| Contract: JSON Schemas for data, context and parameters, constraints, roles, an example | 342 |
| Preparation: what has to be computed from raw rows, and whether the caller or the drawing does it | 342 |
| Card: what the diagram says and what it is not for | 342 |

## Same bars, different diagrams

A histogram and a column chart both draw bars. They keep their own type, contract and card, because they answer different questions:

| | Histogram | Column chart |
|---|---|---|
| Type | `sample-populations/histogram/sample-frequency-histogram` | `keyed-measures/bar/vertical-category-column` |
| Answers | How are the values distributed? | Which category is larger, and by how much? |
| Reading | The axis is a number line, and neighbouring bars belong together | Every column is a named category, and their order is a choice |
| Hides | How much the picture depends on the bin width | The spread behind each total or mean |
| Preparation | `bin`, `count`, done by the drawing | none |

## Use

```swift
import DiagramProfiles

let catalogue = try DiagramCatalogue.bundled()
let type = DiagramType("sample-populations/histogram/sample-frequency-histogram")!

catalogue.cards[type]?.notFor           // [Compare named categories → vertical-category-column, …]
catalogue.preparations[type]            // tabular, by the drawing: bin, count
let validator = try catalogue.contracts[type]!.validator()
try validator.violations(data: data, context: context, parameters: parameters)
```

A key saved with an earlier version still finds its type:

```swift
let saved = DiagramType("trees/hierarchy-layout/prepared-treemap")!
catalogue.current(saved)                // trees/hierarchy-layout/treemap
catalogue.forwards[saved]?.change       // what else changes in the input
```

Keep the catalogue and the validators. Compiling a contract's schemas takes far longer than checking data against them.

## What belongs here

| Here | Elsewhere |
|---|---|
| Models, families, profiles | Which engine draws a type, recipes: Swift-Diagram-Engine |
| Contracts, constraints, examples | Drawing: Chart Graphics, Graph Graphics and the other renderers |
| Cards | Styles: Swift-Styles |
| The names of the operations a type needs | The operations themselves: [Swift-Pivot](https://github.com/ThorFuchs/Swift-Pivot) |

The module is called `DiagramProfiles` and not `DiagramCatalog`, the name of the engine's module. Both can be linked into one app.

## Files

Everything lies as plain JSON in [`Sources/DiagramProfiles/Catalog`](Sources/DiagramProfiles/Catalog), one file per type. There is no generated second copy.

- `taxonomy.json`: models with their families and profiles
- `contracts/<model>/<family>/<profile>.json`
- `cards/<model>/<family>/<profile>.json`
- `preparations.json`: with `by`, which is `caller` where the rows hold the result already and `drawing` where the contract asks for raw rows
- `forwards.json`: the keys of earlier versions and where they lead

### Writing a card

`answers` holds questions a reader could ask. `notFor` names a need and the type that serves it better. `reading` explains the diagram to someone who has never seen it. `emphasizes` and `hides` belong together: a card without a drawback isn't finished. Every type has a card, and the tests fail for a new type without one. `misuse` lists ways to mislead with it, `caption` a sentence with the parts to fill in braces, `example` one typical use. No scores: a number for "supports comparison" can't be checked.

### Changing a contract

This is the only place where a contract is edited. Swift-Diagram-Engine and Swift-Chart-Graphics read it from the version of this package that they resolve, so a change reaches them with the next release. If a change makes existing requests invalid, both packages need a change as well.

Rows hold what was measured. If a layout can be computed from it, the drawing does that. Lists are arrays, numbers are numbers, and a context asks for nothing that has only one possible answer.

### Renaming, moving or merging a type

Add the earlier key to `forwards.json` with the type it leads to, and a sentence on what else changes in the input. An earlier key never becomes the key of another type.

### Adding a type

Name it in `taxonomy.json` and add its contract, preparation and card. Swift-Diagram-Engine takes names and purposes from here. In its own `catalog/portfolio` it lists the type with what only the engine knows: status, evidence and candidate engines.

## Known gaps

- The contracts still carry the engine's `recommendWhen` and `avoidWhen`. For people who choose a diagram, the card counts.
- Preparations were assigned by reading the contracts. Swift-Pivot 0.2 has every tabular and statistical operation they name. It has ready-made definitions for only some of the types, in [`Examples/recipes.json`](https://github.com/ThorFuchs/Swift-Pivot/blob/main/Examples/recipes.json), and nothing checks yet that names and data schemas on both sides stay in step.
- Constraints are prose here. The engine checks them with rules for every type and lists, in `judgements`, what only a person can decide.

## Development

Swift 6.2 or later. The only dependency is [Swift-JSON](https://github.com/ThorFuchs/Swift-JSON).

```sh
swift test
```

To release, merge a pull request that changes `VERSION` and adds the section to `CHANGELOG.md`. The workflow *Release* then creates the tag and the GitHub release. Tags are never moved or deleted.

Apache License 2.0.
