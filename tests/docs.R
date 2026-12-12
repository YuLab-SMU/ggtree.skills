# Reproduce the facet matching claim with an input order different from both tip orders.
suppressPackageStartupMessages(library(ggtree))
tr <- ape::read.tree(text="((A:1,B:1):2,C:2);")
d <- data.frame(tip=c("B","C","A"),score=c(20,30,10))
for (ix in list(1:3,3:1,c(3,1,2))) {
  p <- ggtree(tr) + geom_facet(panel="Signal", data=d[ix,], geom=ggplot2::geom_point,
                               mapping=ggplot2::aes(x=score))
  tips <- p$data[p$data$isTip,]
  panel <- ggplot2::ggplot_build(p)$data[[length(p$layers)]]
  labels <- tips$label[match(panel$y, tips$y)]
  stopifnot(nrow(panel)==3L, setequal(labels,d$tip),
            all(panel$x == d$score[match(labels,d$tip)]))
}
cat("geom_facet matching passed for three permutations with ggtree",
    as.character(packageVersion("ggtree")), "\n")
