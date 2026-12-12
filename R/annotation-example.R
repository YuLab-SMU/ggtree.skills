# Run from the repository root. All inputs are synthetic.
source("skills/ggtree-annotate/scripts/annotate.R")
inputs <- "skills/ggtree-annotate/evals/files"
tr <- ape::read.tree(file.path(inputs,"tree.nwk"))
traits <- read.csv(file.path(inputs,"traits.csv"),colClasses="character")
obs <- read.csv(file.path(inputs,"observations.csv"),colClasses=c("character","character","numeric"))
result <- annotate_tree(tr,traits,obs,transform="log",unit="mg")
root <- Sys.getenv("GGTREE_OUT","evidence")
dir.create(root,recursive=TRUE,showWarnings=FALSE)
dest <- tempfile("annotation-",tmpdir=root)
stopifnot(dir.create(dest))
ggplot2::ggsave(file.path(dest,"traits.png"),result$plot,width=8.5,height=5.6,
                dpi=145,bg="white",device=ragg::agg_png)
saveRDS(result,file.path(dest,"annotation.rds"))
saved <- readRDS(file.path(dest,"annotation.rds"))
recheck <- audit_annotation(saved$plot,traits,obs,"log")
stopifnot(identical(result$audit,recheck))
write.csv(recheck$recovered,file.path(dest,"recovered.csv"),row.names=FALSE)
writeLines(capture.output(sessionInfo()),file.path(dest,"session.txt"))
cat(recheck$tips,"tips,",recheck$rows,"observations,",recheck$coincident,
    "overlapping points. Saved and rechecked in",dest,"\n")
