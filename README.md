# Swift-Diagram-Catalog

What every diagram type says, which data it takes, and what has to be computed first. The common ground below the packages that draw diagrams.

```swift
.package(url: "https://github.com/ThorFuchs/Swift-Diagram-Catalog.git", from: "1.8.0")
```

**Status:** 1.6, see the [changelog](CHANGELOG.md). A new major version is the only one that takes a key or a field away. [Swift-Diagram-Engine](https://github.com/ThorFuchs/Swift-Diagram-Engine) and [Swift-Chart-Graphics](https://github.com/ThorFuchs/Swift-Chart-Graphics) read their contracts from here.

| | Types |
|---|---:|
| Taxonomy: `model/family/profile` | 388 |
| Contract: JSON Schemas for data, context and parameters, constraints, roles, an example | 388 |
| Preparation: what has to be computed from raw rows, and whether the caller or the drawing does it | 388 |
| Computation: a pipeline that turns raw rows into the rows of the contract | 39 |
| Card: what the diagram says and what it is not for | 388 |
| Question: what someone wants to show with it | 296 |
| Common names, such as "pie chart" | 319 |

## Same bars, different diagrams

A histogram and a column chart both draw bars. They keep their own type, contract and card, because they answer different questions:

| | Histogram | Column chart |
|---|---|---|
| Type | `sample-populations/histogram/sample-frequency-histogram` | `keyed-measures/bar/vertical-category-column` |
| Answers | How are the values distributed? | Which category is larger, and by how much? |
| Reading | The axis is a number line, and neighbouring bars belong together | Every column is a named category, and their order is a choice |
| Hides | How much the picture depends on the bin width | The spread behind each total or mean |
| Preparation | `bin`, `count`, done by the drawing | none |

## Data and question

The model says which shape the data has. The question says what someone wants to show. They cross, so a question brings together types from several models:

| Question | Asks |
|---|---|
| Deviation | How far is it above or below a reference? |
| Relationship | How do two or more measures or characteristics go together? |
| Ranking | Who stands where in the order? |
| Distribution | Which values occur, and how often? |
| Change | How does it change over time or from step to step? |
| Amount | How much is it, compared with the others? |
| Share | What is the whole made of? |
| Place | Where is it, and what is around it? |
| Flow | How much goes from where to where? |
| Structure | What does it consist of, and what is connected with what? |
| Process | What follows what, and who does it? |

A type has up to three questions, the main one first. Most calendar sheets, color tables, type specimens and cards have none, and neither do tables: they are found through their model.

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

Questions and common names help people find a type:

```swift
catalogue.types(answering: "share")     // stacked columns, pie, treemap, …
catalogue.questionsByType[type]         // ["distribution"]
catalogue.commonNames[type]             // ["frequency chart"]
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
| The operations a type needs and pipelines of them, as JSON | The arithmetic: [Swift-Pivot](https://github.com/ThorFuchs/Swift-Pivot) |

The module is called `DiagramProfiles` and not `DiagramCatalog`, the name of the engine's module. Both can be linked into one app.

## Files

Everything lies as plain JSON in [`Sources/DiagramProfiles/Catalog`](Sources/DiagramProfiles/Catalog), one file per type. There is no generated second copy.

- `taxonomy.json`: models with their families and profiles
- `contracts/<model>/<family>/<profile>.json`
- `cards/<model>/<family>/<profile>.json`
- `preparations.json`: with `by`, which is `caller` where the rows hold the result already and `drawing` where the contract asks for raw rows
- `computations/<model>/<family>/<profile>.json`: for the types with `by: caller` that Swift-Pivot can compute
- `questions.json`: the questions, and which of them each type answers
- `names.json`: what people call a type besides its own name
- `forwards.json`: the keys of earlier versions and where they lead

### Writing a card

`answers` holds questions a reader could ask. `notFor` names a need and the type that serves it better. `reading` explains the diagram to someone who has never seen it. `emphasizes` and `hides` belong together: a card without a drawback isn't finished. Every type has a card, and the tests fail for a new type without one. `misuse` lists ways to mislead with it, `caption` a sentence with the parts to fill in braces, `example` one typical use. No scores: a number for "supports comparison" can't be checked.

### Writing a computation

A computation is a pipeline of [Swift-Pivot](https://github.com/ThorFuchs/Swift-Pivot) for `inputs` instead of columns. `{"$input": "value"}` stands for the column a person chooses, and in a list for all columns of an input with `many`. `{"$setting": "width"}` stands for a choice. Its `kind` tells an app what to offer: `number`, `numbers`, or `value` and `values` for what the columns of the inputs in `of` hold. Give a setting a `default` only if it suits any data: a confidence level has one, the width of an interval doesn't. The last step names its columns like the roles of the contract, helper columns begin with `_`. `context` holds what the contract wants to know and the pipeline decides, such as the level.

```swift
let histogram = catalogue.computations[type]!
let bound = try histogram.bound(to: ["value": ["minutes"], "group": ["line"]], settings: ["width": 5])
bound.pipeline   // the part `prepare` of a diagram document
bound.context    // members of its context
```

The tests compute every example with Swift-Pivot and check the result against the contract. Swift-Pivot is a dependency of the tests only.

### Questions and common names

Choose the questions from the card's `answers`, not from the shape of the marks. The first is the one the diagram answers best. A further one belongs there only if the card names it too.

A common name is one that people really use for this diagram. Several types can share one: a "bar chart" can stand or lie.

### Changing a contract

This is the only place where a contract is edited. Swift-Diagram-Engine and Swift-Chart-Graphics read it from the version of this package that they resolve, so a change reaches them with the next release. If a change makes existing requests invalid, both packages need a change as well.

Rows hold what was measured. If a layout can be computed from it, the drawing does that. Lists are arrays, numbers are numbers, and a context asks for nothing that has only one possible answer.

### Renaming, moving or merging a type

Add the earlier key to `forwards.json` with the type it leads to, and a sentence on what else changes in the input. An earlier key never becomes the key of another type.

### Adding a type

Name it in `taxonomy.json` and add its contract, preparation, card, questions and common names. Swift-Diagram-Engine takes names and purposes from here. In its own `catalog/portfolio` it lists the type with what only the engine knows: status, evidence and candidate engines.

## Known gaps

- The contracts still carry the engine's `recommendWhen` and `avoidWhen`. For people who choose a diagram, the card counts.
- One of the 40 types whose rows the caller computes has no computation yet: UpSet intersections, because a pipeline can't repeat a step for any number of sets. The one for the weighted Venn diagram takes three sets.
- Constraints are prose here. The engine checks them with rules for every type and lists, in `judgements`, what only a person can decide.

## Inspiration

Asking for the question first follows the [Visual Vocabulary](https://github.com/Financial-Times/chart-doctor/tree/main/visual-vocabulary) of the Financial Times. Its nine categories were the starting point for the first nine questions. Structure and process were added here. No text or picture is taken from it.

## Development

Swift 6.2 or later. The only dependency is [Swift-JSON](https://github.com/ThorFuchs/Swift-JSON); the tests also use Swift-Pivot.

```sh
swift test
```

To see what `main` would add to the last release, compare the two. The result lists types, contracts, cards, preparations, computations, questions, names and forwards, and every new option of an existing contract. The check *Contents since the last release* does the same for a pull request merged into `main`.

```sh
python3 Scripts/compare-catalogues.py 1.5.0 HEAD --check          # counts and new options
python3 Scripts/compare-catalogues.py 1.5.0 HEAD > difference.json
```

A new option of an existing contract reaches every package that takes this one with `from:`, also versions that are already released. So first release the renderers and the engine that draw it or refuse it with a message. New types have no such effect: an engine that doesn't know a type refuses it.

A release holds everything that is on `main` at that moment, not only the pull request that changes `VERSION`. So merge what isn't ready for a release after it.

To release, merge a pull request that changes `VERSION` and adds the section to `CHANGELOG.md`. The workflow *Release* then creates the tag and the GitHub release. Tags are never moved or deleted.

Apache License 2.0.
