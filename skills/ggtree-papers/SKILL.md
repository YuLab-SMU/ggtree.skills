---
name: ggtree-papers
description: Find and explain ggtree-family methods, figures and citations. Use for paper comparisons, evidence for tree annotation, serialization, jplace uncertainty or ggtreeSpace claims. 核对论文、图表、书籍、软件行为及项目自定规则之间的区别。
---

# Read the evidence behind a tree figure

Start with the [reading index](references/index.md). Select a claim and open
only the relevant topic. For panel questions use the [figure guide](references/panels.md). The notes summarize selected passages. They do not
reproduce the papers or establish complete supplementary coverage.

1. Identify the paper by DOI and locate the section, table or figure. If the
   repository collection is available, run `python3 sources/papers.py status`
   from its root to resolve each DOI to a local text. Search the indicated
   heading and read surrounding paragraphs. In a standalone install, use the
   DOI link and the content you can actually access.
2. For a visual claim inspect the actual panel, caption, legend, units and any
   referenced supplement. If only text is available, identify exactly what
   the authors describe and leave unverified visual details open. A reference
   to a supplement does not establish its contents.
3. Separate what the authors demonstrated, what the software does in a
   particular version, and what the local analysis requires. Use
   `ggtree-docs` for a current API question. If it is absent, check Context7
   and the matching installed R manual before giving a version-specific call.
4. Answer with the source, locator, observation and limit. For contradictory
   evidence retain both versions and propose a small discriminating test.
   Do not turn a dataset-specific fraction into a recommended threshold.

For example, Chen et al. describe filtering by highest weight in Figure 2.
An explicit minimum weight of 0.8 belongs to a particular analysis policy.
Ask which rule was chosen before claiming how many queries survive.
