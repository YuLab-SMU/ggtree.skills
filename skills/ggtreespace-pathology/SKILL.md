---
name: ggtreespace-pathology
description: Overlay an independently supplied clone tree and registered locations on an authorized tissue image with ggtreeSpace. Use to check spatial coordinates and distinguish observed tips from estimated internal positions. 空间病理克隆叠加、图像配准与解释限制。
metadata:
  version: "0.2"
---

# Overlay a supplied clone tree

For API details, use `ggtree-docs` or check Context7 against local R.
In 1.6.0, tip-only inputs to `make_ts_data` trigger `fastAnc` estimation.
The coordinate columns are assigned by position. Reorder before the call
and compare the returned tip coordinates by ID. See `ggtree-papers` for
the distinction between phylomorphospace and this project's image overlay.

Requires R with ggtreeSpace, ggtree, ggplot2, ape and png.

Use only authorized, de-identified local images. Verify the tree source, section
and registration record. Confirm that each tip maps to exactly one supplied
representative location. Do not infer clones, direction or history from expression
similarity, tissue proximity or the overlay itself.

Check image level, dimensions, crop, units, scale, axis order, rotation and origin.
Confirm registration against known landmarks and record their residuals. A valid
pixel range alone cannot detect a mirrored image. If calibration is missing, stop
the overlay and list the missing fields. Keep an unregistered scatterplot separate.

## Pixel convention

[scripts/overlay.R](scripts/overlay.R) expects a rooted binary tree with positive
branch lengths and coordinates at zero-based full-image pixel centres, top left
origin. The helper transforms y exactly once to H - 1 - y. Supply only verified
coordinates at the image resolution. Its registration ID records provenance and
does not perform registration. For example from the skill directory:

```r
source("scripts/overlay.R")
tr <- ape::read.tree("tree.nwk")
pts <- read.csv("clones.csv",colClasses=c(tip="character"))
z <- overlay_clones(tr,pts,png::readPNG("section.png"),"verified-map-01","independent")
ggplot2::ggsave("overlay.png",z$plot,width=8,height=6,bg="white")
saveRDS(z[c("observed","estimated","registration_id","transform")],"coordinates.rds")
```

Check label order against the tree before passing the two-column matrix to
`geom_treespace`. Report rejected coordinates, model assumptions, unequal
sampling and uncertainty. Distinguish observed tips from estimated positions
of internal nodes. Inspect landmarks, label visibility and aspect ratio after
rendering. Lines depict tree connections. They cannot establish a physical
migration route, temporal order, clinical prognosis or treatment recommendation.

See the [official vignette](https://github.com/YuLab-SMU/ggtreeSpace/blob/HEAD/vignettes/ggtreeSpace.Rmd).
