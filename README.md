# ggtree.skills

[中文使用说明](README.zh-CN.md) · [Skills](skills/) · [Example inputs](examples/) · [Evaluation protocol](benchmark/PROTOCOL.md)

Seven Agent Skills and an experimental Model Context Protocol (MCP) server for working with phylogenetic trees in R. The tools check sample IDs, verify the alignment of external tracks, and report uncertainty in phylogenetic placements.

A tree and a measurement table can both have six entries and still disagree. In the [mismatch example](examples/mismatch.json), the table contains X instead of D. The renderer reports both IDs, returns a nonzero exit status and produces no figure. [See the error report](examples/results/mismatch-error.json).

| Rectangular tree with two tracks | Circular reference tree with a placement audit |
| --- | --- |
| ![Six tips with RNA and protein measurements](examples/results/rectangular/tree.png) | ![Four reference tips and two concentric tracks](examples/results/placements/tree.png) |
| [Input with shuffled rows](examples/rectangular.json) · 12 tiles checked | [Input with three queries](examples/placements.json) · Two queries flagged for review |

## Choose a skill

| Skill | When to use it |
| --- | --- |
| [ggtree-docs](skills/ggtree-docs/SKILL.md) | Verify a function or error with current Context7 documentation and the installed R version. |
| [ggtree-papers](skills/ggtree-papers/SKILL.md) | Trace a methods claim to a paper, panel or book chapter. |
| [treeio-ingest](skills/treeio-ingest/SKILL.md) | Read annotated trees, inspect jplace candidates and report filtering decisions. |
| [ggtree-annotate](skills/ggtree-annotate/SKILL.md) | Attach one category per tip, align repeated observations and recover original panel values from a saved plot. |
| [ggtree-extra-multiomics](skills/ggtree-extra-multiomics/SKILL.md) | Match measurements to tips, check spacing across the circular seam and detect unintended ring overlap. |
| [ggtreespace-pathology](skills/ggtreespace-pathology/SKILL.md) | Overlay an independently supplied clone tree on a registered image. Separate observed locations from estimated internal positions. [Synthetic grid example](examples/results/overlay.png). |
| [ggtree-method-review](skills/ggtree-method-review/SKILL.md) | Review claims about rooting, branch lengths, lineage and uncertainty in a figure or caption. |

Clone this repository and open its root in a client that supports [Agent Skills](https://agentskills.io/specification). The project directories `.agents/skills` and `.claude/skills` link to `skills/`. If your client does not follow symlinks, copy the desired skill directory into its project skills folder. Each skill includes evaluation prompts and expected outcomes in `evals/evals.json`.

## Check a claim

For a current API question, start with [Context7 and local R](skills/ggtree-docs/references/routes.md).
For a methods question, start with the [reading index](skills/ggtree-papers/references/index.md).
The [source guide](sources/README.md) explains how to retrieve current files or
rebuild a versioned comparison. The reference collection is optional.

Try asking whether `get.placements(by="best")` selects the highest LWR.
The [two-edge example](skills/ggtree-papers/references/placement.md) connects
a paper, an R method and a reproducible counterexample.

## Try the R examples

The examples use synthetic data. The R renderer was tested with R 4.5.2, treeio 1.34.0, ggtree 4.0.1 and ggtreeExtra 1.20.0. Install the packages in an R environment compatible with your Bioconductor release.

```r
if (!requireNamespace("BiocManager", quietly = TRUE)) install.packages("BiocManager")
BiocManager::install(c("treeio", "ggtree", "ggtreeExtra", "ape", "jsonlite",
                       "tibble", "digest", "ragg", "ggplot2"))
# Optional spatial workflow
BiocManager::install(c("ggtreeSpace", "png"))
```

Run these commands from the repository root.

```sh
Rscript --vanilla R/run.R examples/rectangular.json
Rscript --vanilla R/run.R examples/placements.json
# Expected to fail with TIP_COVERAGE
Rscript --vanilla R/run.R examples/mismatch.json
```

Each successful or reviewable run writes a new directory under `evidence/` or the path set in `GGTREE_OUT`.

| File | Contents |
| --- | --- |
| `tree.png` | Reference tree with numeric tracks on a common scale |
| `audit.json` | Coverage, alignment, likelihood weight ratios (LWR), warnings and file checksums |
| `evidence.rds` | Input request, parsed data, mapped cells, audit and software versions |
| `tree.jtree` | Reference topology and tip measurements for exchange with treeio |

Read the status before using a figure. A `review` result requires disclosure of excluded queries. In the example, the cutoff is 0.8, one query has tied maxima, and another falls below the cutoff. The figure shows the reference tips. All candidate placements are kept in the evidence. An `error` result means the request did not produce a usable bundle.

The renderer accepts a restricted Newick or jplace v3 input with explicit branch lengths, 3–512 tips and 1–6 numeric tracks in comparable units. It cannot detect every upstream mislabelling. The spatial workflow assumes verified registration and an independent tree. Lines between nodes do not establish migration.

## Check what a plot preserves

![Eight annotated tips with 18 observations in an aligned panel](examples/results/traits.png)

The [annotation example](R/annotation-example.R) draws a point for each visit.
The right panel places Hazel's second measurement at ln(139), about 4.93.
The recovered table should contain 139 mg. Run the following command to save
the PNG, R object, recovered CSV and session information in a fresh directory.

```sh
Rscript --vanilla R/annotation-example.R
```

See the [figure and supplement guide](skills/ggtree-papers/references/panels.md)
for the original panel.

## Check for unintended ring overlap

![The first two plots look identical, but only the first requested an overlay. Fresh layers place the points farther out.](examples/results/fruit-comparison.png)

The first two plots have identical point centres. Only the first requested an
overlay. In the middle plot, reusing the layers after `geom_fruit_list()`
kept the points at 3.18 and 3.78. Fresh layers placed them at 3.96 and 4.56.
See [the version comparison](benchmark/fruit-check.csv), [issue #36](https://github.com/YuLab-SMU/ggtreeExtra/issues/36)
and [the proposed fix](https://github.com/YuLab-SMU/ggtreeExtra/pull/37).
Run `Rscript --vanilla benchmark/fruit-figure.R` for your installed versions.
The [multi-omics skill](skills/ggtree-extra-multiomics/SKILL.md) shows how to
check a plot before saving it.

## Run the MCP server

Both implementations take the contents of an example JSON file as a string.

- `render_tree(request_json)` renders a reference tree, checks tile positions and audits placements. The client and server need access to the same evidence directory.
- `audit_fruit_bands(request_json)` checks two complete grids of built centres without writing files. Compare [separate rings](examples/bands.json) with [coincident centres](examples/bands-collision.json). The second input raises `BAND_COLLISION` under `separate` and passes under `overlay`. This check cannot establish sample identity, measurement accuracy or visual clearance between marks.

Repeated-observation panels, spatial overlays and methods review are separate skills.

### Start a server

- **R over stdio** — Install mcptools and ellmer, then run `Rscript --vanilla mcp/local.R`. To opt into a trusted interactive R session, run `mcptools::mcp_session()` there and start the server with `--active`. Verify which session is selected.
- **FastMCP and rpy2** — In a Python 3.12 environment with R available, run `python -m pip install -r mcp/requirements.txt`, then `python mcp/server.py`. Add `--http` for a loopback endpoint at `http://127.0.0.1:8000/mcp`.
- **Docker** — Build with `docker build -t ggtree-ai:pilot .`. Mount a writable directory at `/evidence` for persistent results. The prototype image uses a Bioconductor 3.21 base with selected 3.22 source packages.

Keep this development server on trusted systems. The HTTP implementation lacks authentication and tenant isolation. Evidence can contain original data and identifiers. Inspect it before sharing and only deserialize RDS files from trusted sources.

## Reproduce the checks

```sh
python -m pip install pyyaml
python tests/check_skills.py
Rscript --vanilla tests/bands.R
Rscript --vanilla tests/contract.R
Rscript --vanilla tests/space.R
Rscript --vanilla benchmark/pilot.R
Rscript --vanilla benchmark/treeio-check.R
```

The [56-case pilot](benchmark/pilot.csv) varies sample row order and placement candidate order. It compares intentionally faulty rules with keyed joins and explicit selection. These results measure synthetic faults. They do not estimate real-world agent error rates. The [placement comparison](benchmark/treeio-check.csv) records how the tested treeio version and the example LWR rule selected edges.

Run `sh tests/all.sh` with the R and Python dependencies above for the local suite. Set `DOCKER_TESTS=1` to include the built Docker image. Run `python distribution/package.py` to build local skills-only previews for Claude and Codex.

## Related packages

[treeio](https://github.com/YuLab-SMU/treeio) · [ggtree](https://github.com/YuLab-SMU/ggtree) · [ggtreeExtra](https://github.com/YuLab-SMU/ggtreeExtra) · [ggtreeSpace](https://github.com/YuLab-SMU/ggtreeSpace)
