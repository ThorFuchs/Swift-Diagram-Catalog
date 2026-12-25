# Changelog

## Unreleased

- Swift-Diagram-Engine and Swift-Chart-Graphics take their contracts from this package now. The script that imported them is gone, and contracts are edited here only.
- `Preparation.by` says who does the work: the caller, whose rows hold the result already, or the drawing, which takes the raw rows. For 17 types with tabular or statistical operations, such as the box plot of samples and the regression, it is the drawing.
- Preparations no longer name an operation `fit`. A forecast is a `regression` with positions beyond the data, and a distribution to compare with is a `density`. Stacked bars and areas all say that they are stacked.
- The purpose of a type is the same in the taxonomy and in its contract. For 205 types the taxonomy had another, often older sentence.
- Ten families that share an id with a family of another model have a name and purpose of their own. The ids stay.
- 37 cards say what the diagram draws. Among them, the schedule no longer promises arrows, the ROC curve no other tests, and the target chart its capacity instead of ranges.

## 0.1.0

First release, with 352 diagram types.

- `DiagramCatalogue.bundled()` loads the taxonomy, contracts, preparations and cards. Every type has all four.
- `DiagramContract` has JSON Schemas for data, context and parameters. Its validator names the spot of every violation. Constraints between values are prose and aren't checked.
- `DiagramCard` says what a diagram answers, what it hides and which type serves another need better.
- `Preparation` names the operations a type needs before it can be drawn. The operations themselves aren't part of this package.

Swift-Diagram-Engine and Swift-Chart-Graphics still use their own copies of the contracts. In Chart Graphics, 35 of them differ.
