# Source from the project root. Inputs are JSON text, never filenames or R expressions.
base_path <- if (exists(".ggtree_base",inherits=FALSE)) .ggtree_base else "."
source(file.path(base_path,"skills/treeio-ingest/scripts/ingest.R"), local=TRUE)
source(file.path(base_path,"skills/ggtree-extra-multiomics/scripts/tracks.R"), local=TRUE)

packet <- function(x) as.character(jsonlite::toJSON(x,auto_unbox=TRUE,digits=NA,null="null",na="null"))
scalar_text <- function(x) is.character(x) && length(x)==1L && !is.na(x) && nzchar(x)
sha256 <- function(file) digest::digest(file=file,algo="sha256")

validate_tree_text <- function(text, placed) {
  # Intentionally narrow grammar for the remote endpoint. Local readers accept richer files.
  if (!scalar_text(text) || nchar(text)>50000L ||
      !grepl("^[A-Za-z0-9_,.():;{}+-]+;$",text) || grepl(";.",text)) stop("BAD_TREE_TEXT")
  t <- if (placed) gsub("\\{[0-9]+\\}","",text) else text
  if (grepl("[{}]",t) || !startsWith(t,"(") || !endsWith(t,");")) stop("BAD_TREE_TEXT")
  terms <- strsplit(t,"[(),;]")[[1]]
  terms <- terms[nzchar(terms)]
  if (any(!grepl("^[A-Za-z0-9_.-]*:[0-9]+([.][0-9]+)?$",terms))) stop("EXPLICIT_LENGTHS_REQUIRED")
  if (grepl("[(,]:",t) || grepl("[)][A-Za-z0-9_.-]+:",t)) stop("UNSUPPORTED_NODE_LABEL")
  if (grepl("[)]([,)]|$)",t)) stop("EXPLICIT_LENGTHS_REQUIRED")
  t <- gsub("[A-Za-z0-9_.-]+:[0-9.]+","T",t)
  t <- gsub(":[0-9.]+","",t,fixed=FALSE)
  while (grepl("\\(T(,T)+\\)", t)) t <- gsub("\\(T(,T)+\\)","T",t)
  if (t!="T;") stop("BAD_TREE_GRAMMAR")
}

parse_tracks <- function(rows) {
  if (!is.list(rows) || !is.null(names(rows)) || !length(rows) || length(rows)>512L) stop("TRACK_ROWS")
  cols <- names(rows[[1]])
  keys <- setdiff(cols,"tip")
  if (!"tip" %in% cols || !length(keys) || length(keys)>6L ||
      any(!grepl("^[A-Za-z][A-Za-z0-9_]{0,11}$",keys)) ||
      any(keys %in% c("label","edge_num","node","parent","branch","isTip"))) stop("TRACK_NAMES")
  for (r in rows) {
    if (anyDuplicated(names(r)) || !setequal(names(r),cols) || !scalar_text(r$tip)) stop("TRACK_SCHEMA")
    if (!all(vapply(r[keys],function(v) is.numeric(v) && length(v)==1 && is.finite(v), logical(1))))
      stop("INVALID_TRACK")
  }
  do.call(rbind,lapply(rows,function(r) as.data.frame(r[c("tip",keys)],stringsAsFactors=FALSE)))
}

emit_capsule <- function(root, req, parsed, tracks, rendering, result) {
  dir.create(root, mode="0700", recursive=TRUE, showWarnings=FALSE)
  stage <- tempfile(".stage-",tmpdir=root)
  if (!dir.create(stage,mode="0700")) stop("OUTPUT_UNAVAILABLE")
  on.exit(unlink(stage,recursive=TRUE))
  dest <- file.path(root,sub("^\\.stage-","run-",basename(stage)))
  path <- function(x) file.path(stage,x)
  ggplot2::ggsave(path("tree.png"),rendering$plot,width=9,height=6.6,dpi=150,
                  device=ragg::agg_png,bg="white",limitsize=TRUE)
  tr <- parsed$tree
  ordered <- tracks[match(tr$tip.label,tracks$tip),,drop=FALSE]
  td <- treeio::treedata(phylo=tr,data=tibble::as_tibble(data.frame(node=seq_len(nrow(ordered)),ordered[-1])))
  treeio::write.jtree(td,file=path("tree.jtree"))
  # treeio rounds data fields on export in some releases. Retain the exported
  # topology and rewrite its numeric metadata at full JSON precision.
  jt <- jsonlite::read_json(path("tree.jtree"),simplifyVector=FALSE)
  jt$data <- data.frame(edge_num=seq_len(nrow(ordered)),ordered[-1],check.names=FALSE)
  writeLines(packet(jt),path("tree.jtree"))
  back <- treeio::read.jtree(path("tree.jtree"))
  if (!isTRUE(ape::all.equal.phylo(tr,ape::as.phylo(back),use.edge.length=TRUE)) ||
      !identical(tr$tip.label,ape::as.phylo(back)$tip.label)) stop("JTREE_ROUNDTRIP")
  tab <- as.data.frame(back@data)
  for (nm in names(ordered)[-1]) {
    values <- tab[[nm]][match(seq_len(nrow(ordered)),tab$node)]
    if (length(values)!=nrow(ordered) || anyNA(values) ||
        any(abs(ordered[[nm]] - values)>1e-10)) stop("JTREE_PRECISION")
  }
  parsed$source <- NULL # original request preserves source data without transient file paths
  # sessionInfo() includes absolute local package paths and unrelated packages.
  pkgs <- c("treeio","ggtree","ggtreeExtra","ggplot2","ape","jsonlite","digest","tibble","ragg")
  runtime <- list(R=R.version.string,platform=R.version$platform,
                  packages=vapply(pkgs,function(p) as.character(utils::packageVersion(p)),character(1)))
  evidence <- list(request=req,parsed=parsed,tracks=ordered,cells=rendering$cells,
                   audit=result,session=runtime)
  saveRDS(evidence,path("evidence.rds"))
  if (!identical(readRDS(path("evidence.rds"))$tracks,ordered)) stop("RDS_ROUNDTRIP")
  files <- c("tree.png","tree.jtree","evidence.rds")
  result$artifacts <- list(directory=basename(dest),files=data.frame(
    name=files,sha256=vapply(path(files),sha256,character(1),USE.NAMES=FALSE),
    bytes=as.numeric(file.size(path(files)))))
  writeLines(packet(result),path("audit.json"),useBytes=TRUE)
  if (!file.rename(stage,dest)) stop("OUTPUT_COMMIT_FAILED")
  result
}

render_json <- function(request_json, root=Sys.getenv("GGTREE_OUT","evidence")) {
  audit <- list(contract="0.1",status="error",code="UNEXPECTED_ERROR",
                coverage=list(status="not_checked"),alignment=list(status="not_checked"),
                lwr=list(status="not_checked"),artifacts=NULL,warnings=list())
  phase <- "input"
  tryCatch(withCallingHandlers({
    if (!scalar_text(request_json) || nchar(request_json,type="bytes")>500000L ||
        !jsonlite::validate(request_json)) stop("INVALID_JSON")
    req <- jsonlite::parse_json(request_json,simplifyVector=FALSE)
    if (!is.list(req) || anyDuplicated(names(req)) || !scalar_text(req$format) ||
        !req$format %in% c("newick","jplace")) stop("BAD_REQUEST")
    placed <- identical(req$format,"jplace")
    allowed <- c("layout","format","tracks",if(placed) c("jplace","threshold") else "tree")
    if (!setequal(names(req), allowed)) stop("REQUEST_FIELDS")
    if (!scalar_text(req$layout) || !req$layout %in% c("rectangular","circular")) stop("UNSUPPORTED_LAYOUT")
    phase <- "ingest"
    validate_tree_text(if(placed) req$jplace$tree else req$tree,placed)
    file <- tempfile(fileext=paste0(".",req$format))
    on.exit(unlink(file),add=TRUE)
    writeLines(if(placed) packet(req$jplace) else req$tree,file,useBytes=TRUE)
    parsed <- ingest_tree(file,req$format,req$threshold)
    audit$lwr <- parsed$lwr
    tr <- parsed$tree
    if (length(tr$tip.label)<3L || length(tr$tip.label)>512L ||
        length(tr$edge.length)!=nrow(tr$edge) || any(!is.finite(tr$edge.length)) ||
        any(tr$edge.length<0) || max(tr$edge.length)<=0) stop("TREE_DIMENSIONS_OR_LENGTHS")
    phase <- "coverage"
    tracks <- parse_tracks(req$tracks)
    audit$coverage <- coverage_bill(tr$tip.label,tracks$tip)
    if (!audit$coverage$ok) stop("TIP_COVERAGE")
    phase <- "alignment"
    note <- if (placed) sprintf("Reference tips only. LWR >= %g   |   %d of %d queries retained. See audit.json for exclusions.",
                      req$threshold,audit$lwr$retained,audit$lwr$queries) else "Reference tips only. Branch lengths follow the input tree."
    if (length(tr$tip.label)>32L || max(nchar(tr$tip.label))>9L)
      note <- paste(note,"Labels in audit.json.")
    rendering <- suppressMessages(render_tracks(tr,tracks,req$layout,note))
    audit$alignment <- rendering$alignment
    audit$status <- if (audit$lwr$status=="review") "review" else "ok"
    audit$code <- if (audit$status=="review") "LWR_EXCLUSIONS" else "PASS"
    phase <- "evidence"
    result <- emit_capsule(root,req,parsed,tracks,rendering,audit)
    result$warnings <- audit$warnings
    packet(result)
  },warning=function(w) {
    audit$warnings <<- unique(c(audit$warnings,list(conditionMessage(w))))
    invokeRestart("muffleWarning")
  }),error=function(e) {
    code <- conditionMessage(e)
    audit$status <- "error"
    audit$phase <- phase
    audit$code <- if(grepl("^[A-Z][A-Z0-9_]+$",code)) code else "EXECUTION_ERROR"
    audit$detail <- substr(code,1,400)
    audit["artifacts"] <- list(NULL)
    packet(audit)
  })
}
