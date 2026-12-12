---
name: treeio-ingest
description: Import and audit annotated trees in R with treeio. Use for Newick, IQ-TREE, BEAST, jtree or jplace files, phylogenetic placement filtering, LWR uncertainty and support-field preservation. 解析系统发育树、置入候选与权重。Use a separate workflow for tree inference.
metadata:
  version: "0.2"
---

# Import trees and audit placements

For a version-specific question, use `ggtree-docs` or resolve treeio in
Context7 and check the installed jplace method. The `best` summary in the
tested 1.34.0 example selects the minimum likelihood field. Keep original
edge numbers distinct from converted node indices. For the format and
filtering rationale consult `ggtree-papers` and the [jplace specification](https://doi.org/10.1371/journal.pone.0031009).

Requires R with treeio, ape and jsonlite.

Identify the producing software, format, units, requested subset and root evidence.
Preserve the input, parser version, original object and a checksum. A file extension
alone cannot tell whether an internal label denotes support or a node name.

## Local reader

Source [scripts/ingest.R](scripts/ingest.R) from this skill directory.
Pass a trusted local file path and an explicit format. For example in R:

```r
source("scripts/ingest.R")
result <- ingest_tree("queries.jplace", "jplace", threshold=0.8)
result$lwr$ledger
result$selected
```

- Select `newick`, `iqtree`, `beast`, `jtree` or `jplace`. For Newick support
  labels confirmed by the producer, use `treeio::read.newick(path, node.label="support")`.
- Inspect `result$source` for annotations. Use `result$tree` for geometry.
  Reject ambiguous multi-tree input until the selection rule is clear.
- Verify tip identity, duplicates, missing lengths, support field and scale before joins.
  Keep a named crosswalk for any explicit relabeling. Rebuild node and edge mappings
  after pruning or rerooting. Recheck bipartitions before combining sources.

## Placement decision

Require a declared threshold for filtering. If absent, describe all candidates and
ask for the decision rule before excluding any. The example value is illustrative.
For supported jplace v3 files, inspect `fields`, expand `n` or `nm`, preserve multiplicity,
and compare candidate IDs, edges and LWR with `get.placements(..., by="all")`.
Do not infer the highest LWR from row order, likelihood sign or the default summary.

Return the complete ledger, retained edge table, number excluded, tied maxima,
reported mass and cutoff. The helper withholds ties, below-threshold maxima and
incomplete mass from the selected table. Preserve raw candidates and explain
that reporting limits may truncate mass. Never renormalize silently. A weight
is relative to candidate placements under a model. It cannot certify ancestry.
Abort on unknown edges, invalid weights, parser disagreement or duplicate queries.

See the [placement study](https://doi.org/10.1002/imt2.269) and [treeio source](https://github.com/YuLab-SMU/treeio).
