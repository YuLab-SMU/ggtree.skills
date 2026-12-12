# Pin the R source overlay and check publisher MD5s before installation.
lock <- read.csv("mcp/R-sources.csv",stringsAsFactors=FALSE)
repo <- ".cache/src/contrib"
dir.create(repo,recursive=TRUE,showWarnings=FALSE)
files <- file.path(repo, paste0(lock$Package,"_",lock$Version,".tar.gz"))
bioc <- c("treeio","ggtree","ggtreeExtra")
options(timeout=600,Ncpus=4)
for (i in seq_along(files)) {
  f <- files[i]
  p <- lock$Package[i]
  if (!file.exists(f)) {
    base <- if (p %in% bioc) "https://bioconductor.org/packages/3.22/bioc/src/contrib/" else
      "https://cran.r-project.org/src/contrib/"
    tryCatch(download.file(paste0(base,basename(f)),f,quiet=TRUE),
      error=function(e) download.file(paste0(base,"Archive/",p,"/",basename(f)),f,quiet=TRUE))
  }
  if (tools::md5sum(f) != lock$MD5sum[i]) stop("Source checksum mismatch: ",p)
}
tools::write_PACKAGES(repo,type="source")
url <- paste0("file://",normalizePath(".cache"))
install.packages(lock$Package,repos=url,type="source",INSTALL_opts=c("--no-docs","--no-html"))
stopifnot(all(vapply(c("ggtree","ggtreeExtra","ape","treeio","ragg","tibble","digest","jsonlite"),
                     requireNamespace,logical(1),quietly=TRUE)))
