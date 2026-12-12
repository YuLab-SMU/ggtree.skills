# What the spatial overlay adds

The [Bioconductor package](https://bioconductor.org/packages/release/bioc/html/ggtreeSpace.html)
and [vignette](https://github.com/YuLab-SMU/ggtreeSpace/blob/d66fbb40ae3346a842c361ea71e9939e56da4d81/vignettes/ggtreeSpace.Rmd#L71-L122)
describe phylomorphospace. A two-column trait matrix can locate tips in a
plane. A claim that this plane represents registered tissue coordinates needs
separate information about the section, image transform and landmarks.

In ggtreeSpace 1.6.0, supplying only tip rows leads to estimation of internal
traits with `fastAnc`. The subsequent assignment of coordinate columns depends
on order. Compare the [upstream implementation](https://github.com/YuLab-SMU/ggtreeSpace/blob/d66fbb40ae3346a842c361ea71e9939e56da4d81/R/geom_treespace.R#L134-L164).
Reorder by unique tip ID and test the final tip coordinates. If coordinates
were supplied for every node, ask how the internal values were obtained.

The repository uses a synthetic image and an independently supplied tree.
Its top-left pixel convention is local to that example. The demonstration
establishes a coordinate transformation. It supplies no clinical validation,
observed migration trajectories or evidence of clonal ancestry.
