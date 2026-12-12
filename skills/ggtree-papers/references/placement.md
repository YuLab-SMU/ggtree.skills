# From jplace fields to a defensible selection

## Read the file before interpreting a summary

[Matsen et al. 2012](https://doi.org/10.1371/journal.pone.0031009), Methods,
Fields and Placements, explain the column order and query grouping. Read each
candidate using the file's field names. Preserve query names and multiplicities
from `n` or `nm`. Keep the original edge ID alongside any converted node number.
The [book example](https://github.com/YuLab-SMU/treedata-book-2ed/blob/85356171124de77224de2e9cae5f5e5fc8660cb8/02_treeio_importing_tree.qmd#L144-L179)
shows where the fields and reference tree occur.

## Ask which weight and which denominator

[Chen et al. 2025](https://doi.org/10.1002/imt2.269) describe retaining
highest-weight placements in the example associated with Figure 2. The
discarded fraction concerns candidate placements in that dataset. It does
not give a universal LWR cutoff or the proportion of unique queries lost.
The discussion of Figure 3 uses posterior probabilities for the detailed
subtree. Label the quantity actually displayed. A posterior probability
and a likelihood weight ratio answer different questions.

## A two-edge counterexample

For the synthetic q1 query in this project, the results were as follows.

| jplace edge | likelihood field | LWR | treeio 1.34.0 best | Highest LWR |
| --- | ---: | ---: | --- | --- |
| 0 | −8 | 0.1 | yes | no |
| 3 | −5.8 | 0.9 | no | yes |

The tested method filtered on the minimum of the likelihood field. See the
[corresponding upstream expression](https://github.com/YuLab-SMU/treeio/blob/61e597eea230e6a51f2bf8d722379a4a5981edbd/R/jplace.R#L56-L70).
Retest the installed method before generalizing this result. When the stated
rule is maximum LWR, inspect all candidates and apply that rule explicitly.

The local example additionally holds ties, incomplete reported mass and maxima
below a declared cutoff for review. These are project decisions. Preserve
unfiltered rows and report both candidate and query counts, plus multiplicity
if abundances are relevant. A plain placement tree can omit alternative edges.
