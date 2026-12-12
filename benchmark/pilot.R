# Open, deterministic fault-injection pilot. No language model or held-out tasks.
source("R/contract.R")
permutations <- function(v) {
  if (length(v)==1) return(matrix(v,ncol=1))
  do.call(rbind,lapply(v,function(i) cbind(i,permutations(setdiff(v,i)))))
}
req <- jsonlite::read_json("examples/placements.json")
truth <- data.frame(tip=LETTERS[1:4],rna=c(1.8,1.1,-.9,-1.8),protein=c(1.4,-1.4,-.4,.2))
tr <- ape::read.tree(text="((A:1,B:1):1,(C:1,D:1):1);")
# Explicitly simulate a positional join by overwriting keys without reordering values.
score_tree <- function(d,layout) {
  z <- suppressMessages(render_tracks(tr,d,layout))
  b <- ggplot2::ggplot_build(z$plot)
  color <- b$plot$scales$get_scales("fill")
  centers <- z$alignment$tips
  cells <- z$cells
  bad <- 0
  for (i in 1:4) for (k in 1:2) {
    y <- centers$y[match(truth$tip[i],centers$label)]
    ix <- which(cells$x==sort(unique(cells$x))[k] & cells$y==y)
    stopifnot(length(ix)==1)
    bad <- bad + as.integer(cells$fill[ix] != color$map(truth[i,k+1]))
  }
  bad
}
ord <- permutations(1:4)
rows <- list()
for (layout in c("rectangular","circular")) for (i in seq_len(nrow(ord))) {
  given <- truth[ord[i,],]
  wrong <- given
  wrong$tip <- tr$tip.label
  rows[[length(rows)+1]] <- data.frame(task=layout,permutation=paste(ord[i,],collapse=""),
    naive_errors=score_tree(wrong,layout),checked_errors=score_tree(given,layout),units=8)
}
file <- tempfile(fileext=".jplace")
for (mask in 0:7) {
  j <- req$jplace
  for (i in 1:3) if (bitwAnd(mask,2^(i-1))!=0) j$placements[[i]]$p <- rev(j$placements[[i]]$p)
  writeLines(packet(j),file)
  z <- read_placements(file,.8)
  # Gold q1 has edge 3. Both q2 (tie) and q3 (low) must be withheld.
  gold <- c("3","withhold","withhold")
  first <- vapply(j$placements,function(q) as.character(q$p[[1]][[1]]),character(1))
  ledger <- z$lwr$ledger
  checked <- ifelse(ledger$retain,ledger$best_edges,"withhold")
  rows[[length(rows)+1]] <- data.frame(task="jplace",permutation=paste0("mask",mask),
    naive_errors=sum(first!=gold),checked_errors=sum(checked!=gold),units=3)
}
unlink(file)
results <- do.call(rbind,rows)
stopifnot(nrow(results)==56, sum(results$checked_errors)==0)
write.csv(results,"benchmark/pilot.csv",row.names=FALSE)
print(aggregate(cbind(naive_errors,checked_errors,units)~task,results,sum))
print(table(results$task,results$naive_errors>0))
