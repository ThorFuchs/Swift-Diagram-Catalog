# Changelog

## Unreleased

- Swift-Diagram-Engine and Swift-Chart-Graphics take their contracts from this package now. The script that imported them is gone, and contracts are edited here only.

## 0.1.0

First release, with 352 diagram types.

- `DiagramCatalogue.bundled()` loads the taxonomy, contracts, preparations and cards. Every type has all four.
- `DiagramContract` has JSON Schemas for data, context and parameters. Its validator names the spot of every violation. Constraints between values are prose and aren't checked.
- `DiagramCard` says what a diagram answers, what it hides and which type serves another need better.
- `Preparation` names the operations a type needs before it can be drawn. The operations themselves aren't part of this package.

Swift-Diagram-Engine and Swift-Chart-Graphics still use their own copies of the contracts. In Chart Graphics, 35 of them differ.
