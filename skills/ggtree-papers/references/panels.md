# Figure and supplement guide

Use the article DOI to confirm identity. The linked PMC files are versioned
open-access copies. Inspect the panel, legend and caption before interpreting
a particular mark. PDF page numbers below are one-based.

## Xu et al. 2021 · External layers

[Article](https://doi.org/10.1093/molbev/msab166) · [Figure 1](https://pmc-oa-opendata.s3.amazonaws.com/PMC8382893.1/msab166f1.jpg) · [Supplement](https://pmc-oa-opendata.s3.amazonaws.com/PMC8382893.1/msab166_supplementary_data.pdf)

Figure 1C shows the same general task in rectangular and circular layouts.
The distribution belongs to a tip. Switching layout changes its coordinate
system, so recheck the ID key and the spacing around the circular seam.

| Supplement pages | Locator | What to check |
| --- | --- | --- |
| 1–2 | Fig. S1, Table S1, Fig. S2 | Workflow and 2021 software comparison. Do not infer current feature coverage. |
| 5 | Table S2 | Geometry examples. Use this table for layers and Table S1 for tools. |
| 6–8 | Fig. S3 | Ridgelines and boxplots summarize multiple observations per taxon. Preserve the raw observations. |
| 9–11 | Fig. S4 | Patterned bars and boxplots. Verify extension compatibility in the installed versions. |
| 12–15 | Fig. S5 | Check which taxon owns each inset and what it summarizes. |
| 16–19 | Fig. S6 | Keep tip metadata distinct from internal support. |
| 19–22 | Fig. S7 | Follow panels A–D. In C, hue separates sites and transparency encodes abundance. |
| 23–26 | Fig. S8 | Check each ring's scale separately when combining categorical and quantitative tracks. |
| 26–30 | Fig. S9 | Distinguish interior interaction links from tree edges. |
| 31 | Fig. S10 | Read the groups in the comparison plots separately from tree topology. |

## Xu et al. 2022 · Recovering a measurement

[Article](https://doi.org/10.1002/imt2.56) · [Figure 1](https://pmc-oa-opendata.s3.amazonaws.com/PMC10989815.1/IMT2-1-e56-g001.jpg)

On PDF page 3, panel E maps mass through a logarithm. Panel F recovers the
untransformed measurement with its label. A coordinate can differ from the
recovered value even when the join is correct. Compare values in their
respective units. The synthetic `ggtree-annotate` example checks both and
repeats the check after an RDS round trip. It uses points with repeated
visits as an adaptation of the paper's bar-chart example.

## Chen et al. 2025 · Which quantity is encoded?

[Article](https://doi.org/10.1002/imt2.269) · [PDF](https://pmc-oa-opendata.s3.amazonaws.com/PMC11865327.1/PMC11865327.1.pdf)

| Figure | Encoded quantity | Interpretation limit |
| --- | --- | --- |
| [2A and 2B](https://pmc-oa-opendata.s3.amazonaws.com/PMC11865327.1/IMT2-4-e269-g003.jpg) | Histogram counts by LWR, then placement count per branch | Candidate loss cannot establish how many distinct queries were removed. |
| [3A and 3B](https://pmc-oa-opendata.s3.amazonaws.com/PMC11865327.1/IMT2-4-e269-g004.jpg) | The full tree uses `like_weight_ratio`. The enlarged clade uses `post_prob`. | Keep the panel-specific labels even though both legends run from 0 to 1. |
| [4](https://pmc-oa-opendata.s3.amazonaws.com/PMC11865327.1/IMT2-4-e269-g005.jpg) | Branch styles encode LWR. The outside arc distinguishes groups. | An assigned edge alone omits alternative placements. |

The [workbook](https://pmc-oa-opendata.s3.amazonaws.com/PMC11865327.1/IMT2-4-e269-s001.xlsx)
contains two sheets. `TableS1!A3:E162` records 16 combinations of tree size
and placement-row count with 10 repeats each. The two panels of
[supplementary Figure S1](https://pmc-oa-opendata.s3.amazonaws.com/PMC11865327.1/IMT2-4-e269-s002.docx)
concern elapsed seconds and peak memory in MiB. The three records in
`Table S2!A3:C5` describe datasets. Keep placement rows, queries and
replicate runs separate. Recomputing the workbook summaries cannot measure
a new MCP server's runtime or an agent's accuracy.
