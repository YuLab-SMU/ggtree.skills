---
name: ggtree-extra-multiomics
description: Align numeric sample tracks to a phylogenetic tree in rectangular or circular R graphics with ggtree and ggtreeExtra. Use for geom_fruit rings, geom_fruit_list overlays, layer reuse, overlapping rings, sample heatmaps, missing taxa, and tip-to-layer audits. 环形或矩形多组学树图、图层复用、环重合与样本错位校验。
metadata:
  version: "0.3"
---

# Match external measurements to tips

For an API question, use `ggtree-docs` or check the exact function via
Context7 and local R. Choose by input structure. In `geom_fruit`, map the tip
key to `y`. In `geom_facet`, place the key first. In `gheatmap`, check matrix
row names. These conventions are not interchangeable. For direct annotation
versus an aligned distribution, see `ggtree-papers` and [Yu et al., Fig. 1](https://doi.org/10.1093/molbev/msy194).

Requires R with ggtree, ggtreeExtra, ggplot2, ape and ragg. Use jsonlite for JSON input or MCP export.

Read the tree and a wide table with character column `tip` first. Preserve leading
zeros and case. Require one row per tip and numeric columns in comparable units.
Resolve replicates, incompatible units or intentional subsets with the user.
For long input, validate the composite key (tip, assay) before reshaping.
Do not use row number, fuzzy matches, silent intersections, averaging or zero filling.

For multiple measurements of one trait per tip, consider `ggtree-annotate`
or a distribution layer as in [Xu et al., Fig. S3](https://doi.org/10.1093/molbev/msab166).
For a same-band overlay, use `geom_fruit_list` with consistent offsets.
For separate rings, create fresh layer objects for each plot. Reusing objects
after an overlay kept two layers at identical radii in tests with ggtreeExtra
1.20.0 and 1.20.1. Check [issue #36](https://github.com/YuLab-SMU/ggtreeExtra/issues/36)
and [PR #37](https://github.com/YuLab-SMU/ggtreeExtra/pull/37) for the reproducer and proposed fix.
Record package versions and compare against freshly constructed layers locally.

## Check two external layers before saving

Agree on the intent first. For separate rings the first layer must be entirely
inside the second by centre position. On an increasing rectangular x axis, it
must be to the left. For an intentional overlay, the two grids must coincide.
Keep the requested intent even if the check fails.

For a single-panel plot `p` with one tile and one point layer, each with two
discrete tracks per tip, run [scripts/bands.R](scripts/bands.R) from this directory.

```r
source("scripts/bands.R")
intent <- "separate"   # use "overlay" for intentional overlap
bill <- audit_fruit_bands(p, intent, tracks=2)
print(bill)
```

- The default order is tile then point. If the plot has other marks of these
  types or needs another order, inspect `p$layers` and pass `layers=c(i,j)`
  with the actual one-based indices. Never guess from the last two layers.
- For MCP, pass `jsonlite::toJSON(band_input(p,intent,2),auto_unbox=TRUE,digits=NA)`
  as the string `request_json` to `audit_fruit_bands`. Use the same indices if needed.
  For coordinate JSON alone, call `band_report(jsonlite::read_json("input.json"))`.
- Require 3–512 distinct tip y positions and 1–6 complete tracks per layer.
  Exclude jittered, continuous and incomplete layers. Check sample keys,
  track names, values, mark widths and clipping independently.
- Stop on any error. Inspect `e$report` on a `fruit_band_error` or the returned
  error report. `BAND_COLLISION` flags shared centres. `OVERLAY_MISMATCH` flags
  an unintended shift. A repeated slot can trigger `BAND_TRACK_GRID` even when
  counts agree. Identify affected coordinates before rebuilding from keyed data.

## Render and verify one heatmap layer

Source [scripts/tracks.R](scripts/tracks.R) from this directory.

```r
source("scripts/tracks.R")
tr <- ape::read.tree("tree.nwk")
d <- read.csv("tracks.csv", colClasses=c(tip="character"), check.names=FALSE)
bill <- coverage_bill(tr$tip.label,d$tip)
print(bill)
stopifnot(bill$ok)
z <- render_tracks(tr,d,"circular")
print(z$alignment)
ggplot2::ggsave("tree.png",z$plot,device=ragg::agg_png,width=9,height=6.6,dpi=150,bg="white")
saveRDS(list(tree=tr,tracks=d,bill=bill,alignment=z$alignment,cells=z$cells),"audit.rds")
```

- Report matches divided by tree tips and input rows, duplicates on each side,
  missing tips, extra rows, missing cells, units and any repair. Stop on conflicts.
- Use `rectangular` or `circular` only. An unrooted display lacks the ordered axis
  needed here. Offer a separate layout without silently changing the user's choice.
  A circular or rectangular display does not itself establish biological rooting.
- Match each slot to the rendered tip coordinate. Check spacing along y or angle,
  including wraparound. Root-to-tip distances may differ. Preserve branch lengths.
- Verify the built tile count, positions, track order and mapped fills. Save the
  keyed values since equal colours can hide differences. Inspect the PNG for
  clipped labels and legends. Large trees may need a separate label index.
- If a check fails, stop publication and return the failing keys or invariant.
  Rerun after reordering the rows. The mapping must stay unchanged.

See [ggtreeExtra](https://doi.org/10.1093/molbev/msab166) and the [tree data book](https://yulab-smu.top/treedata-book/chapter7.html).
