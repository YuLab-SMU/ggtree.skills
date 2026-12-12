---
name: ggtree-method-review
description: Review phylogenetic figure claims, support, rooting, branch units, LWR, spatial overlays and sample alignment. Use for a methods audit or caption revision where evidence may be overstated. 审查树图的方法学边界和图注，区分可视化、模型估计与生物学推断。
metadata:
  version: "0.2"
---

# Review a tree figure or caption

Use `ggtree-papers` to locate the original panel and its caption. For a
parameter or version dispute use `ggtree-docs` or confirm the exact call
in Context7 and installed R. Name the paper's observation, the runtime
result and the project's rule separately. For example, [Xu et al., Fig. 1](https://doi.org/10.1002/imt2.56)
describes recovering panel data from a stored object. A PNG alone cannot
demonstrate that a saved object contains those data.

Read the source tree, mapping table, plot code and evidence when available.
For an image-only request, identify exactly which checks remain impossible.
Classify each claim as supported, conditional, contradicted or unverified.
Return a revised caption, unresolved checks and the decision to release or hold.

- Require independent root evidence for direction. An arbitrary display root,
  clockwise order or tip position cannot identify an ancestor. Check rooting again
  after pruning. Node numbers are local to a particular tree.
- Ask what branch lengths encode. Dating needs a calibrated time model.
  A cladogram discards distance information. Never change topology or units to
  force ultrametricity for a heatmap. Check row or angular spacing separately.
- Identify the procedure and scale for each support field. Keep posterior
  support, bootstrap frequencies, p-values and placement LWR distinct.
- Report query-level multiplicity, tied or incomplete placement weights and
  filtering losses. Cross-check joins by stable keys and inspect unmatched rows.
  Equal row counts cannot certify an alignment.
- A registered overlay describes locations. Inferred ancestral positions reflect
  a model. Expression similarity, pseudotime or proximity alone cannot prove
  lineage, migration or clinical benefit.
- Hold affected claims when source evidence or a necessary check is missing.
  Retain valid descriptive results. Give the minimum extra evidence that would
  change the assessment. State what changed in a repaired caption.

Example wording for uncalibrated lengths: “Branch lengths show the supplied
distance metric. The two external tracks display measurements matched by tip ID.”
Use that wording only after checking the metric and the match.

References: [tree data book](https://yulab-smu.top/treedata-book/), [placement uncertainty](https://doi.org/10.1002/imt2.269).
