# What a tree annotation represents

## Identify the object first

[Yu et al. 2017](https://doi.org/10.1111/2041-210x.12628) give a historical map
of software outputs and functions in Tables 1–2. Figure 1 illustrates the
parser and class relationships of that implementation. Figure 2 compares
estimates after combining sources. Before reproducing a comparison, establish
which nodes or branches correspond across trees. Identical node numbers in
independently parsed trees cannot establish this.

The abstracts of [Wang et al.](https://doi.org/10.1093/molbev/msz240) and
[Yu](https://doi.org/10.1002/cpbi.96) describe the division of work. Use
treeio for import and export, tidytree for manipulation and ggtree for graphics.
Verify the meaning of a Newick internal label with the producer. The
[reader](https://github.com/YuLab-SMU/treeio/blob/61e597eea230e6a51f2bf8d722379a4a5981edbd/R/newick.R#L11-L20)
can turn a label into numeric support. Converting a node name this way can lose information.

## Choose the representation by the measurement

[Yu et al. 2018, Fig. 1](https://doi.org/10.1093/molbev/msy194) combine a
categorical attribute on tree points with a distribution in an adjacent panel.
The first changes the appearance of existing nodes. The second preserves a
distribution per tip. The same key can serve both purposes.

| Input | Starting point | Check before plotting |
| --- | --- | --- |
| One annotation per known tip or node | Attach with `%<+%` | Exact key and tree identity |
| Several observations per tip | `geom_facet` on a Cartesian tree | Tip IDs in the [first column](https://github.com/YuLab-SMU/ggtree/blob/6a73ebde0862848d2468b67259ac8ccda0d2b5ee/man/facet-plot.Rd#L17) and intended replicates |
| Tip-by-feature matrix | `gheatmap` | Unique [matrix row names](https://github.com/YuLab-SMU/ggtree/blob/6a73ebde0862848d2468b67259ac8ccda0d2b5ee/R/gheatmap.R#L93) |
| External layer or ring | `geom_fruit` | Tip ID mapped to [y](https://github.com/YuLab-SMU/ggtreeExtra/blob/b353b67109d84f344f63b5607567357a5c1a58e2/vignettes/ggtreeExtra.Rmd#L146-L153) and explicit assay order |

[Xu et al. 2021, Results](https://doi.org/10.1093/molbev/msab166) describe
reordering data for external layers. Test this by shuffling rows while
keeping IDs attached. Then replace one ID without changing the row count.
The first operation should preserve the associations. The second must surface
the mismatched IDs before interpreting a complete heatmap.

[Xu et al. 2025](https://doi.org/10.1016/j.xinn.2025.100958) describe aligning
independent plots through their coordinates. Matching axis ranges alone leaves
sample identity unresolved. Check labels after changing limits or reversing axes.

## Separate a picture from its underlying data

[Yu et al. 2017, Figs. 3–5](https://doi.org/10.1111/2041-210x.12628) show
different uses of time, measured traits and external annotations. Read the
axis definition before interpreting the distance between two marks.

[Xu et al. 2022, Fig. 1](https://doi.org/10.1002/imt2.56) follow a plot object
through construction and display (A–B), data recovery (C), reuse of visual
settings (D), and panel creation and extraction (E–F). For a reproducibility
claim, reload the saved object in a compatible environment and compare keys,
values and tree structure. The repository's audit RDS stores evidence chosen
by the renderer. Inspect its fields before claiming it contains a reusable plot.
