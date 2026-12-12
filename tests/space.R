source("skills/ggtreespace-pathology/scripts/overlay.R")
dir <- "skills/ggtreespace-pathology/evals/files"
tree <- ape::read.tree(file.path(dir,"tree.nwk"))
pts <- read.csv(file.path(dir,"clones.csv"))
# Artificial quadrant grid, no clinical data.
grid <- outer(1:60,1:90,function(y,x) .94-.06*(x>45)-.10*(y>30))
ans <- overlay_clones(tree,pts,grid,"synthetic-grid-v1","independent")
stopifnot(ans$observed["A","y"]==48, ans$observed["C","x"]==70,nrow(ans$estimated)==3)
ggplot2::ggsave(file.path(Sys.getenv("SPACE_DIR",tempdir()),"overlay.png"),ans$plot,
                device=ragg::agg_png,width=8,height=6,dpi=125,bg="white")
fails <- function(x,code) stopifnot(identical(tryCatch({force(x);""},error=conditionMessage),code))
fails(overlay_clones(tree,pts,grid,"","independent"),"REGISTRATION_REQUIRED")
fails(overlay_clones(tree,pts,grid,"v1","expression_only"),"INDEPENDENT_TREE_REQUIRED")
fails(overlay_clones(tree,transform(pts,y=y+60),grid,"v1","independent"),"PIXEL_BOUNDS")
fails(overlay_clones(tree,pts[-1,],grid,"v1","independent"),"CLONE_COVERAGE")
cat("Spatial checks passed\n")
shuffled <- overlay_clones(tree,pts[c(2,4,3,1),],grid,"synthetic-grid-v1","independent")
stopifnot(identical(ans$observed,shuffled$observed),
          isTRUE(all.equal(ans$estimated,shuffled$estimated)))
cat("Spatial tip permutation preserved observed and modeled coordinates\n")
