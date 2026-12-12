# How to check a ggtree claim

Start with the question. Routine use does not require downloading this collection.

| Question | First step | What counts as evidence |
| --- | --- | --- |
| Will a call work here? | [ggtree-docs](../skills/ggtree-docs/SKILL.md) | Context7 source, actual served version and the target R session |
| What did a paper demonstrate? | [ggtree-papers](../skills/ggtree-papers/references/index.md) | DOI, section or panel, and the limits of access |
| Can a result be repeated? | [Package inventory](inventory.csv) and the tests below | Identified versions, known input and observed output |

## Check live documentation

Use a host with the [Context7 tools](https://github.com/upstash/context7).
Resolve the R package, query one function and inspect the underlying source.
The [routing guide](../skills/ggtree-docs/references/routes.md) includes a
version fallback and a JavaScript namesake. Keep private inputs local.
The repository supplies instructions for the host's tools. It does not
configure a new MCP service or require a Context7 key for local tests.

For a question about the current implementation, the following commands
show the installed method and fetch the corresponding development file.
The live command resolves the upstream commit on every invocation and
prints a permanent link. It does not modify a checkout or execute downloaded code.

```sh
Rscript --vanilla skills/ggtree-docs/scripts/probe.R treeio get.placements jplace
python3 sources/corpus.py live treeio R/jplace.R
python3 sources/corpus.py live treedata-book-2ed 10_ggtree_tree_with_data.qmd
```

## Reproduce a reading

The [selection criteria](intent.yml) describe a targeted methods collection.
The [DOI register](papers.csv) records the access available at review time.
Seven papers had local full text, four with article PDFs. The treeio and Current
Protocols articles were limited to their abstracts. Selected passages were
checked. The collection is incomplete for figures and supplements.

With the optional `get-paper` CLI (tested with 0.1.0), place authorized PDFs in
`sources/raw/library/pdfs/` if available. The fetch command uses the CLI's
configured providers. Results depend on access. Check local status rather
than assuming that a reviewer's access transfers to another machine.

```sh
python3 sources/papers.py fetch
python3 sources/papers.py status
rg -in -m 3 --max-columns 200 --max-columns-preview 'highest LWR' sources/raw/library/data/fulltext
```

## Check an original figure or table

The [panel guide](../skills/ggtree-papers/references/panels.md) locates
specific figures, supplement pages and worksheet ranges. The optional
[attachment list](attachments.csv) pins 12 files for three papers from the
[PMC open archive](https://pmc.ncbi.nlm.nih.gov/tools/pmcaws/).
Use Python 3.10+ and curl to download these files under
`sources/raw/library/supplements/`. Existing files must match SHA-256.

```sh
python3 sources/supplements.py fetch
python3 sources/supplements.py verify
python3 sources/supplements.py summarize
```

Verification and summarization work offline after fetching. The script reads
the [Chen et al. workbook](https://pmc-oa-opendata.s3.amazonaws.com/PMC11865327.1/IMT2-4-e269-s001.xlsx)
as XML. It checks 160 rows, complete replicate IDs, positive timing and memory
measurements and the dataset count on the second sheet. The
[16 medians per metric](placement-summary.csv) summarize measurements
published by the authors. For 100,000 tips and 1,000,000 placement rows,
the medians were 325.649 seconds and 603.650 MiB. These values do not
measure this repository's renderer or MCP service.

## Reproduce a version comparison

Use Python 3.10+ and curl with `--retry-all-errors` from the repository root.
The optional sync restores text from eight YuLab repositories, six source
releases and two editions of the book. The [lock](sources.lock.json) records
URLs, revisions where applicable and SHA-256 digests. Sync writes only the
reference files and inventory. Keep original work outside the generated tree.
Verification is offline. A changed digest requires review before updating the lock.

```sh
python3 sources/corpus.py sync
python3 sources/corpus.py verify
python3 tests/check_sources.py
```

| Local directory under `sources/raw/` | Contents |
| --- | --- |
| `upstream/` | Commit-specific R code, Rd files, vignettes and tests |
| `release/` | Bioconductor 3.22 and CRAN source text, distinct from the executing R library |
| `book/` | Top-level book source, bibliography and configuration files, excluding images |
| `library/` | Local metadata, accessible text and any supplied PDFs |

Raw content, working files and retrieval logs are excluded from Git. Only
original notes, identifiers, source pointers, checksums and tools are distributed.
The published material can be used without the local reference collection.

## From reading to regression test

| Evidence | Question to test | Reproduction |
| --- | --- | --- |
| [Mapping and panels](../skills/ggtree-papers/references/annotation.md) | Do three row permutations keep all score-to-tip matches? | [tests/docs.R](../tests/docs.R) |
| [Figure 1E–F](../skills/ggtree-papers/references/panels.md) | Are log coordinates and original values both correct after reopening the plot? | [tests/annotation.R](../tests/annotation.R) |
| [Layer reuse](../benchmark/fruit-check.csv) | Can two intended rings collapse onto each other? | [fruit-check.R](../benchmark/fruit-check.R) |
| [Outer layers](../skills/ggtree-extra-multiomics/SKILL.md) | Can replacing one tip escape the coverage check? | [tests/contract.R](../tests/contract.R) |
| [Placement filtering](../skills/ggtree-papers/references/placement.md) | Do two different selection rules keep the same edge? | [treeio-check.R](../benchmark/treeio-check.R) and [observed values](../benchmark/treeio-check.csv) |
| [Spatial coordinates](../skills/ggtree-papers/references/space.md) | Are shuffled input positions mapped to the same tips? | [tests/space.R](../tests/space.R) |

When a live answer changes, record the returned version and source, run the
corresponding test, and revise the relevant note, skill and evaluation together.
Keep a version-specific observation scoped to its original environment.
