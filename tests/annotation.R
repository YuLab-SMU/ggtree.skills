source("skills/ggtree-annotate/scripts/annotate.R")
inputs <- "skills/ggtree-annotate/evals/files"
tr <- ape::read.tree(file.path(inputs,"tree.nwk"))
traits <- read.csv(file.path(inputs,"traits.csv"),colClasses="character")
obs <- read.csv(file.path(inputs,"observations.csv"),colClasses=c("character","character","numeric"))
fails <- function(x, code) {
  got <- tryCatch({force(x);""},error=conditionMessage)
  if (!startsWith(got,code)) stop("Expected ",code,", received ",got)
}
for (transform in c("identity","log")) {
  for (flip in c(FALSE,TRUE)) {
    tx <- if (flip) rev(seq_len(nrow(traits))) else seq_len(nrow(traits))
    ox <- if (flip) c(9:18,1:8) else seq_len(nrow(obs))
    ans <- annotate_tree(tr,traits[tx,],obs[ox,],transform,"mg")
    audit <- audit_annotation(ans$plot,traits,obs,transform)
    stopifnot(audit$tips==8L,audit$rows==18L,audit$coincident==0L)
    stopifnot(with(audit$recovered,value[label=="Hazel" & visit=="v2"]==139))
  }
}
wrong <- traits
wrong$tip[1] <- "X"
fails(annotate_tree(tr,wrong,obs),"TRAIT_COVERAGE missing=[Ginkgo] extra=[X]")
fails(annotate_tree(tr,rbind(traits,traits[1,]),obs),"DUPLICATE_TRAIT")
fails(annotate_tree(tr,traits,rbind(obs,obs[1,])),"DUPLICATE_VISIT")
fails(annotate_tree(tr,traits,subset(obs,tip!="Elm")),"OBSERVATION_COVERAGE")
fails(annotate_tree(tr,traits,transform(obs,value=value-5),"log"),"LOG_DOMAIN")
fails(annotate_tree(tr,traits,transform(obs,value=NA_real_)),"INVALID_VALUE")
fails(audit_annotation(ans$plot,traits,obs,"identity"),"PANEL_POSITION")
fails(audit_annotation(ans$plot,traits,transform(obs,value=value+1),"log"),"PANEL_RECOVERY")
mixed <- traits
mixed$category[1:2] <- rev(mixed$category[1:2])
fails(audit_annotation(ans$plot,mixed,obs,"log"),"TRAIT_MAPPING")
twice <- rbind(obs,transform(obs[1,],visit="v9"))
stopifnot(annotate_tree(tr,traits,twice)$audit$coincident==1L)
# Load our own saved object in a fresh session. Compare against the original CSV inputs.
file <- tempfile(fileext=".rds")
saveRDS(ans,file)
replay <- tempfile(fileext=".R")
writeLines(c('source("skills/ggtree-annotate/scripts/annotate.R")',
             'f <- commandArgs(trailingOnly=TRUE)',
             'x <- readRDS(f[1])',
             'traits <- read.csv(f[2],colClasses="character")',
             'obs <- read.csv(f[3],colClasses=c("character","character","numeric"))',
             'stopifnot(identical(audit_annotation(x$plot,traits,obs,"log"), x$audit))'),replay)
rc <- system2(file.path(R.home("bin"),"Rscript"),
              c("--vanilla",shQuote(c(replay,file,file.path(inputs,c("traits.csv","observations.csv"))))))
stopifnot(rc==0)
cat("Tip annotations, panel transformation, key checks and fresh-session replay passed\n")
