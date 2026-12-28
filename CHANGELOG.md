# Changelog

## Unreleased

- `indexed-grids/heatmap-records/categorical-heatmap` has the optional parameter `showCellLabels`, which writes the value into each cell, as `correlation-matrix` does. Without it nothing is written, so existing requests mean the same drawing.

## 1.7.0

- `DiagramContract.others` says whose smallest members can be gathered into one, such as “Other”, and from how many members on that is recommended. 22 types have it: parts of a whole, one value per category, stacks and layers. The gathering itself happens before the drawing.

## 1.6.0

Twenty-eight new types, so there are 388. No key of an existing type changes, and new members of existing contracts are optional.

- `role-structured/outline/statement-matrix`: several things described by the same aspects, in words.
- `role-structured/outline/shifts`: what changes, each with how it was and how it will be.
- `role-structured/outline/lane-roadmap`: plans and events in lanes over rough periods.
- `role-structured/outline/portfolio-map`: things placed by two judgements, and by their size.
- `role-structured/outline/linked-statements` and `reasons-and-conclusion`: how one statement leads to the next, and what several reasons lead to.
- `role-structured/outline/choice-grid`: the options for each question, and which are chosen.
- `role-structured/outline/driver-tree` and `question-tree`: what a value comes from, and which questions answer a larger one.
- `role-structured/outline/steps-and-support`: steps, and what carries all of them.
- `composition/editorial/composition.message-figure`: a message with diagrams of any type, and beside them numbers, points and quotes. A diagram is a row with the type and the input of its own contract.

Four types can say more:

- `strategy-house`: `details` below each pillar, and the arrangements `layers` and `rows`.
- `equal-points`: a large `figure` for each point, and `ranked` for the most important first.
- `argument-steps`: `details` in each step, `currentStep` and `targetStep`, and a `valley` that turns at `turnStep`.
- `grouped-points`: `stressed` points, and `numbered` through all groups.

The cards of neighbouring types point to the new ones.

Networks, decisions, risks and families:

- Networks: `valued-network` with sizes, weights and groups, `ring-network`, `bipartite-network`, `concept-map`, `neural-network`, `bundled-network` and `causal-loop`, all in `graphs/network`.
- `graphs/workflow/data-lineage`: from which columns of which data sets a result comes.
- Decisions and risks: `trees/tree/decision-tree`, `trees/cause-effect/fault-tree` and `bow-tie`. The drawing computes expected values and probabilities.
- New type `trees/tree/family-tree`: a family over generations, with both parents of every child. "Family tree" is no longer a common name of `tidy-tree`, where a node has one parent.
- `graphs/workflow/control-flow` has optional `groups` in its context, and `group` for a node: frames around steps that belong together, also inside each other.

Also new:

- `DiagramContract.accepts` has `dataTable`, the numbers as a table that shares the places of the marks, for 38 types, and `dataTableTotal`, its sum, for those whose values can add up.

Five types that Excel, Power BI or Tableau have and the catalogue did not. No key or contract changes.

- `indexed-series/bar/combined-period-series`: any number of series over the same periods as columns, lines or areas, on one scale or two.
- `multivariate-observations/scatter/grouped-area-bubble`: bubbles with the group as their colour, and a name where there is one.
- `keyed-measures/bar/pareto-column`: categories from the largest to the smallest with the sum of their shares as a line. The drawing sorts and adds up.
- `indexed-series/financial/price-with-volume`: prices per trading period above the amount traded, with or without opening prices.
- `indexed-series/financial/high-low-close`: prices per trading period without opening prices.

Five cards point to these where they serve a need better.

## 1.5.0

Twelve new types, so there are 360. No key of an existing type changes. They show points in words by how they belong together, each from one list of rows:

- `role-structured/outline/level-pyramid` and `core-rings`: levels on each other, and rings around a core.
- `role-structured/outline/four-fields`, `grouped-points` and `pros-and-cons`: points in four fields, in groups, on two sides.
- `role-structured/outline/hub-and-spokes` and `described-cycle`: points around a subject, with icons if there are any, and steps that start over.
- `role-structured/outline/people-cards` and `described-milestones`: people with pictures and roles, and events with a sentence.
- `role-structured/outline/quotes`: what several people say, each with their name. `locale` chooses the quotation marks.
- `trees/tree/organization-chart` and `trees/containment-layout/nested-blocks`: reporting lines with assistants and named levels, and a hierarchy as blocks.

The cards of `tidy-tree`, `process-cycle`, `ordered-event-timeline`, `composition.side-by-side` and `composition.quotation-card` point to them.

Also new:

- `equal-points` and `argument-steps` take an optional `icon` for each point.
- **Computations** for 39 types whose rows a caller computes, such as grouped histograms, box plots, densities and indexed series. `DiagramCatalogue.computations` holds a pipeline of Swift-Pivot for each, with the inputs to ask for, the settings with what each takes and its default, and an example with raw rows. `DiagramComputation.bound(to:settings:)` puts the columns of a table in place.
- The tests compute every example and check it against the contract, so operations and data schemas stay in step. Only the tests need Swift-Pivot.
- `DiagramContract.accepts` says what can be added to a drawing besides its parameters: `change`, an arrow with the change from one mark to another, `valueLine`, a line at a mean, a median or a target, and `valueBreak`, a cut in the value axis for an outlier. Eight types of columns, bars and waterfalls take all three, two types of lines take the arrow and the line. In a line or a share a cut would show a wrong shape.
- `waterfall-contributions` has the optional role `part`: a step can consist of several parts, such as regions or products.
- A column of `typed-data-table` has `display` and `maximum`: a rating or progress as a circle that fills up in steps, with or without the number.

## 1.4.0

Three new types show what a statement rests on, so there are 348. No key, contract or card changes.

- `role-structured/argument/strategy-house`: a goal, the pillars that support it and the base they stand on.
- `role-structured/argument/equal-points`: a few points of equal rank.
- `role-structured/argument/argument-steps`: steps that build on each other, as arrows, stairs, a pyramid or rows.

Every point can have a short wording for a small drawing, so that no drawing has to cut a text.

## 1.3.0

Four types have a second form as a parameter. The default is the form they had, so nothing drawn today changes.

- `grouped-column` has `orientation`: its bars may run horizontally.
- `numeric-line` has `orientation`: x may run down, for a depth or a long time.
- `overlapping-frequency-histogram` has `mark`: lines through the middles of the bins instead of bars.
- `temporal-period-column` has `mirrored`: columns as far below zero as above it. Then no value may be below zero.

The cards say how to read them, and their common names are there to search for, such as "frequency polygon".

## 1.2.0

Three new types, so there are 345.

- `indexed-series/bar/period-column-with-line`: an amount per period as columns, with a rate that has a unit of its own as a line.
- `geography/geo-vector/geographic-flow-map`: how much moves between places, as arrows on a map.
- `indexed-series/timeline/dated-event-timeline`: events at their true place in time, with an optional size and optional lanes.

Four cards point to them where they serve a need better.

## 1.1.0

Two more ways to find a diagram. No key, contract or card changes.

- `DiagramCatalogue.questions` holds eleven things people want to show, such as a share, a change or a ranking. `questionsByType` says which of them a type answers, the main one first, and `types(answering:)` lists the types for one. They cross the models: the types for a share come from eight of them.
- 251 types have a question. Most calendar sheets, color tables, type specimens and cards have none, and neither do tables.
- `commonNames` holds what people call a type besides its own name, such as "pie chart" for `radial-part-to-whole`. 273 types have at least one.

## 1.0.0

**This version changes keys and input formats.** It has 342 types. Requests for 0.1.0 with one of the inputs named below need a change.

### Keys

`DiagramCatalogue.forwards` leads every earlier key to the type of today, and says what else changes in its input. `current(_:)` resolves a key, old or new.

- Ten types that drew the same as another are part of that one: two interval estimates, two roses, the pictorial bar and the isotype, two packed circles, two tile maps, three streamgraphs become one with a `baseline`, two hexbins with groups, two route maps, and the line and the area with gaps, which are a line and an area with `null`.
- Six types moved to the family whose question they answer: the diverging stripes, the bubble matrix and the correlation matrix to `indexed-grids/heatmap-records`, the period column to `indexed-series/bar`, the stacked dots to `sample-populations/dot`, and the binned bubbles to `sample-populations/hexbin`.
- `treemap`, `icicle`, `semicircular-seat-map` and `directed-network` lost the word `prepared`, because the drawing computes their layout now.

### Input

- Rows hold what was measured, not where it is drawn. The marimekko, the waffle, the isotype, the waterfall, the rank ribbon, the stem-and-leaf plot, the trees, the treemap, the icicle, the seat map and the networks take values, and the drawing places them.
- Every tree has one shape: `node`, `parent`, and `value` or `label`.
- Lists are arrays and numbers are numbers. The context no longer takes either as text with commas.
- A context no longer asks for a sentence that has only one allowed wording, such as `missingPolicy` or `bearingConvention`.
- Axes have names instead of numbers in the radar and the parallel coordinates. Groups are called `group` in the interval estimates.
- `xUnit` and `yUnit` are there wherever two different things are measured.
- Units and other texts of a context are at most 200 characters on one line.

### Texts

- 70 examples have plausible data with a subject, and at most three categories by colour.
- 32 more examples, which were small test data until now, show their type with named things, a real unit and enough rows. The numbers are invented; the dates of the philosophers are real.
- Relations, constraints and boundaries of the older contracts are plain sentences.
- Families say which question they answer.

### Earlier in this version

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
