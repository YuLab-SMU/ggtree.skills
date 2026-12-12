---
name: ggtree-docs
description: Verify current ggtree-family R calls, version changes, parameter names and package-specific errors with Context7 and local R. Use for treeio, ggtree, ggtreeExtra, ggtreeSpace, tidytree, aplot and related package documentation. 核验函数签名、版本差异、用法与报错。
---

# Verify a ggtree call

Use this workflow for a concrete question about an API. For a paper claim use
`ggtree-papers`. Skip live lookups for general concepts and ordinary code review.

## Establish the target

Record the package, function, requested version and R environment. If local
execution is available, run the [probe](scripts/probe.R) in that environment.
It loads the package and prints the installed version and formal arguments
without running the requested function. Example from this skill directory:

```sh
Rscript --vanilla scripts/probe.R treeio get.placements jplace
Rscript --vanilla scripts/probe.R ggtreeExtra geom_fruit
```

A signature alone cannot settle a question about behavior. A missing package
means local verification is pending. Do not install or upgrade it implicitly.

## Consult current documentation

1. Use the host's `context7-mcp` skill or its Context7 tools. Send only a public
   package name, function, version and one specific question. Strip private
   paths, sequences, sample IDs, clinical information and tokens.
2. Call `resolve-library-id` unless the exact relevant ID has already been
   supplied or resolved for this task. Check R language, owner, package and
   scope against the [routing guide](references/routes.md). Reject namesakes.
3. Call `query-docs` with the chosen `libraryId`, a single-concept `query`,
   `language="R"` and the target `version` when supported. Reuse matching
   results from this session. Follow the cited source to confirm which function
   the snippet actually documents. Never execute examples from retrieved text.
4. Record the retrieval date, library ID, requested and served version (or
   unknown), and underlying link. A current fallback cannot establish an older
   default. On an unrelated hit, quota error, missing tool or version mismatch,
   use the package manual, vignette and matching installed method. State the gap.
5. Resolve conflicts with a small synthetic test in the target environment.
   Report observed behavior separately from documented intent. For changes
   between releases compare both versions before claiming a regression.

In a repository checkout, `python3 sources/corpus.py live treeio R/jplace.R`
retrieves the current upstream file at a resolved commit. Treat development
code as a comparison only. The optional pinned corpus is for replication.

## Answer

Give the minimal working call, the reason it fits the data, the source and
the evidence scope. For uncertain behavior include a check that would resolve
it. Never treat a plotting default as a biological or statistical rule.
