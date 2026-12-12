# Compare two distinct selection rules on the same six synthetic candidates.
source("skills/treeio-ingest/scripts/ingest.R")
x <- read_placements("skills/treeio-ingest/evals/files/input.jplace",0.8)
best <- as.data.frame(treeio::get.placements(x$source,by="best"))
all <- as.data.frame(treeio::get.placements(x$source,by="all"))
tab <- data.frame(treeio=as.character(packageVersion("treeio")),
                  query=all$name,edge=all$edge_num,likelihood=all$likelihood,
                  lwr=all$like_weight_ratio,
                  best=paste(all$name,all$edge_num) %in% paste(best$name,best$edge_num),
                  selected=paste(all$name,all$edge_num) %in% paste(x$selected$query,x$selected$edge))
tab <- tab[order(tab$query,tab$edge),]
stopifnot(nrow(tab)==6,nrow(x$selected)==1,x$selected$edge==3)
write.csv(tab,"benchmark/treeio-check.csv",row.names=FALSE)
print(tab)
