source("R/contract.R")
base <- "examples/results"
for (name in c("rectangular","placements")) {
  root <- tempfile(tmpdir="examples")
  result <- render_json(paste(readLines(paste0("examples/",name,".json")),collapse="\n"),root)
  bill <- jsonlite::parse_json(result)
  stopifnot(bill$status!="error")
  target <- file.path(base,name)
  dir.create(target,recursive=TRUE,showWarnings=FALSE)
  made <- file.path(root,bill$artifacts$directory)
  bill$artifacts$directory <- name
  writeLines(packet(bill),file.path(made,"audit.json"))
  stopifnot(all(file.copy(list.files(made,full.names=TRUE),target,overwrite=TRUE)))
  unlink(root,recursive=TRUE)
}
