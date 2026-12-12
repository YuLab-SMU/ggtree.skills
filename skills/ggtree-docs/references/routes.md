# Documentation routes

These examples record a Context7 check on 2026-12-11. Resolve again in a new
session. Tool indexes and branch tips change independently of installed R packages.

| Question for Context7 | Result at review | Cross-check |
| --- | --- | --- |
| Which column identifies tips in `geom_facet`? | `/yulab-smu/ggtree` served current docs for 4.0.1. An initial result described `gheatmap`. A narrower query found the facet operator. | [facet manual](https://github.com/YuLab-SMU/ggtree/blob/devel/man/facet-plot.Rd) and the first column of the external data |
| Where does the label go in a `geom_fruit` tile layer? | `/yulab-smu/ggtreeextra` returned an example using `y`. | [geom_fruit manual](https://github.com/YuLab-SMU/ggtreeExtra/blob/master/man/geom_fruit.Rd) and [vignette](https://github.com/YuLab-SMU/ggtreeExtra/blob/master/vignettes/ggtreeExtra.Rmd) |
| How are tip coordinates used by `geom_treespace`? | `/yulab-smu/ggtreespace` served current docs for 1.6.0. | [make_ts_data implementation](https://github.com/YuLab-SMU/ggtreeSpace/blob/devel/R/geom_treespace.R) and a shuffled-tip test |
| What does the jplace `by` argument select? | `/websites/rdrr_io_bioc_treeio` is a mirror. It served current docs for 1.34.0. | [jplace method](https://github.com/YuLab-SMU/treeio/blob/devel/R/jplace.R) and a known two-edge query |

A `tidytree` search returned a JavaScript library. The `aplot` and book searches
also lacked a verified R match. Check [tidytree](https://github.com/YuLab-SMU/tidytree),
[aplot](https://github.com/YuLab-SMU/aplot) or the [book source](https://github.com/YuLab-SMU/treedata-book-2ed)
directly when resolution fails. Do not invent an ID from the GitHub URL.

## Additional checks on 2026-12-12

- For `facet_data` in ggtree 4.0.1, Context7 served current material about
  panel joins. Inspect the [extraction method](https://github.com/YuLab-SMU/ggtree/blob/6a73ebde0862848d2468b67259ac8ccda0d2b5ee/R/facet_plot.R#L60-L82)
  and compare the recovered columns with the input, including units. Probe
  the attachment operator with `Rscript --vanilla scripts/probe.R ggtree '%<+%'`.
- For `geom_fruit_list` in ggtreeExtra 1.20.0, the tool returned a current
  multi-layer example. The [implementation](https://github.com/YuLab-SMU/ggtreeExtra/blob/b353b67109d84f344f63b5607567357a5c1a58e2/R/method-ggplot-add.R#L138-L165)
  updates positions for a shared ring. Rebuild layers independently before
  comparing a shared ring with separate rings.

## Worked check

For `geom_facet` under ggtree 4.0.1, the external data had B, C, A in its first
column with scores 20, 30, 10. The plotted tip order was C, A, B. The built
panel matched scores 30, 10, 20 to those tips. Always compare actual tip
coordinates after tree reordering. For a matrix passed to `gheatmap`, verify
its row names separately. A hit for that function cannot answer the facet question.
