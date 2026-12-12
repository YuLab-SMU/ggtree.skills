# Report the actual exported function or its registered S3 method without invoking it.
argv <- commandArgs(trailingOnly=TRUE)
if (!length(argv) %in% 2:3 ||
    !argv[1] %in% c("ggtree","ggtreeExtra","treeio","ggtreeSpace","tidytree",
                     "ggtreeDendro","treelayout","aplot") ||
    (!all(grepl("^[A-Za-z][A-Za-z0-9._]*$", argv[-1])) &&
     !(length(argv)==2L && argv[1]=="ggtree" && argv[2] %in% c("%<+%","%<%")))) {
  stop("Usage: Rscript --vanilla probe.R PACKAGE FUNCTION [S3_CLASS]")
}
pkg <- argv[1]
symbol <- argv[2]
if (!requireNamespace(pkg, quietly=TRUE)) stop("PACKAGE_UNAVAILABLE: ", pkg)
ns <- asNamespace(pkg)
cat(pkg, as.character(getNamespaceVersion(ns)), "\n")
if (!symbol %in% getNamespaceExports(ns)) stop("NOT_EXPORTED: ",symbol)
fun <- getExportedValue(pkg, symbol)
if (length(argv)==3L) {
  fun <- utils::getS3method(symbol, argv[3], optional=TRUE, envir=ns)
  if (is.null(fun)) stop("METHOD_UNAVAILABLE: ",symbol,".",argv[3])
}
if (!is.function(fun)) stop("NOT_A_FUNCTION: ",symbol)
cat(paste(argv[-1],collapse="."), "\n")
print(args(fun))
