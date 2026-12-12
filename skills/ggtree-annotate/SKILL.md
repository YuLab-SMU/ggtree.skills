---
name: ggtree-annotate
description: Use ggtree in R to attach tip traits by label, align multiple observations per tip with geom_facet, and recover raw measurements with facet_data after saving a plot. Use for annotated rectangular trees, repeated measurements and transformed axes. 叶节点属性、重复观测、分面树图与取回原始数据。
---

# Attach a trait and align repeated observations

Use a rectangular tree when a measurement needs its own horizontal axis.
Use `ggtree-extra-multiomics` for circular rings. For a version-specific
question consult `ggtree-docs`, Context7 and the target R environment.

## Check two keys

- For direct annotation require one row per tip. The helper takes `tip,category`.
  Use character IDs and check exact coverage in both directions. Resolve
  conflicting node labels or duplicates before attaching anything.
- For a panel require `tip,visit,value`. Keep every observation. Reject
  duplicate (tip, visit) pairs until their meaning is known. Require full tip
  coverage for this example. Numbers of visits can vary between tips.
- Record the measurement unit, intended axis transformation and branch units.
  A natural log requires positive values. Never add a pseudocount silently.
  Keep tree branch lengths on the supplied scale.

## Plot and recover

Run from this skill directory with R, ape, ggtree and ggplot2. Supply your own
three files with the columns above. The helper supports up to six categories.

```r
source("scripts/annotate.R")
tr <- ape::read.tree("tree.nwk")
a <- read.csv("traits.csv", colClasses="character")
d <- read.csv("observations.csv", colClasses=c(tip="character",visit="character",value="numeric"))
x <- annotate_tree(tr, a, d, transform="log", unit="mg")
print(x$audit)
ggplot2::ggsave("traits.png",x$plot,width=8.5,height=5.6,bg="white")
saveRDS(x,"annotation.rds")
saved <- readRDS("annotation.rds")
verified <- audit_annotation(saved$plot, a, d, "log")
stopifnot(identical(verified, x$audit))
```

Use new output paths. Only reload trusted files. The RDS includes the plot
and measurements. Keep it local unless sharing is authorized. Record package
versions. In the full repository, run `Rscript --vanilla R/annotation-example.R`
for a synthetic example with a new output directory.

## Verify the claim

Compare the built positions with each tip and transformed value. Compare
the recovered table with the original (tip, visit, value) triples, ignoring
row order. Report coincident points and inspect the graphic for clipped
labels. Coincident points cannot reveal how many measurements they represent.

The helper expects one measurement layer. For multiple layers check whether
`facet_data` returned a list and validate each table against its source.
A screenshot alone is insufficient for recovery. See [Yu et al., Fig. 1](https://doi.org/10.1093/molbev/msy194)
and [Xu et al., Fig. 1E–F](https://doi.org/10.1002/imt2.56).
