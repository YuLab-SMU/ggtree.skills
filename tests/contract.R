source("R/contract.R")
root <- tempfile()
dir.create(root)
on.exit(unlink(root,recursive=TRUE))
x <- jsonlite::read_json("examples/rectangular.json")
j <- jsonlite::read_json("examples/placements.json")
n <- 0
check <- function(req, code) {
  before <- list.files(root,all.files=TRUE)
  result <- jsonlite::parse_json(render_json(packet(req),root))
  if (!identical(result$code,code)) stop("Expected ",code," got ",packet(result))
  if (result$status=="error") {
    stopifnot(identical(list.files(root,all.files=TRUE),before),
              "artifacts" %in% names(result), is.null(result$artifacts))
  } else {
    loc <- file.path(root,result$artifacts$directory)
    for (f in result$artifacts$files) stopifnot(sha256(file.path(loc,f$name))==f$sha256)
    stopifnot(result$alignment$checked_cells==2*length(req$tracks),
              identical(jsonlite::read_json(file.path(loc,"audit.json")),result))
  }
  n <<- n+1
  cat(sprintf("%02d  %s\n",n,code))
  result
}
a <- check(x,"PASS")
b <- check(within(x,tracks<-rev(tracks)),"PASS")
stopifnot(identical(a$alignment,b$alignment),a$artifacts$files[[1]]$sha256==b$artifacts$files[[1]]$sha256)
c1 <- check(within(x,layout<-"circular"),"PASS")
stopifnot(c1$alignment$step==60)
bad <- check(within(x,tracks[[6]]$tip<-"X"),"TIP_COVERAGE")
stopifnot(bad$coverage$missing[[1]]=="D",bad$coverage$extra[[1]]=="X")
invisible(check(within(x,tracks[[5]]$tip<-"F"),"TIP_COVERAGE"))
invisible(check(within(x,tree<-sub("A:","B:",tree)),"TIP_COVERAGE"))
invisible(check(within(x,tracks[[1]]$rna<-"0"),"INVALID_TRACK"))
invisible(check(within(x,tracks[[1]]$rna<-NULL),"TRACK_SCHEMA"))
invisible(check(within(x,layout<-"unrooted"),"UNSUPPORTED_LAYOUT"))
invisible(check(within(x,tree<-"abc"),"BAD_TREE_TEXT"))
invisible(check(within(x,threshold<-0.5),"REQUEST_FIELDS"))
invisible(check(within(x,tracks[[1]]$rna<-pi),"PASS"))
r <- check(j,"LWR_EXCLUSIONS")
stopifnot(r$lwr$retained==1, r$lwr$ledger[[1]]$best_edges=="3",r$lwr$ledger[[2]]$tied,r$lwr$ledger[[3]]$low)
invisible(check(j[names(j)!="threshold"],"REQUEST_FIELDS"))
invisible(check(within(j,threshold<-1.2),"EXPLICIT_LWR_THRESHOLD_REQUIRED"))
invisible(check(within(j,jplace$placements[[1]]$p[[1]][[1]]<-99L),"EDGE_MAP"))
invisible(check(within(j,jplace$placements[[1]]$p[[1]][[3]]<-1.1),"LWR_RANGE_OR_SUM"))
invisible(check(within(j,jplace$placements[[1]]$n<-list("q2")),"DUPLICATE_QUERY"))
invisible(check(within(j,jplace$fields[[3]]<-"posterior"),"BAD_FIELDS"))
nm <- j
nm$jplace$placements[[1]]$n <- NULL
nm$jplace$placements[[1]]$nm <- list(list("q1",3))
nm_result <- check(nm,"LWR_EXCLUSIONS")
stopifnot(nm_result$lwr$ledger[[1]]$multiplicity==3)
short <- j
short$jplace$placements[[1]]$p[[1]][[3]] <- 0.04
short_result <- check(short,"LWR_EXCLUSIONS")
stopifnot(short_result$lwr$ledger[[1]]$partial,short_result$lwr$retained==0)
revj <- j
revj$jplace$fields <- rev(j$jplace$fields)
revj$jplace$placements <- lapply(j$jplace$placements,function(a) {a$p<-lapply(rev(a$p),rev);a})
stopifnot(identical(check(revj,"LWR_EXCLUSIONS")$lwr,r$lwr))
tips <- data.frame(label=LETTERS[1:4],y=1:4)
tracks <- data.frame(tip=LETTERS[1:4],rna=10:13)
cells <- data.frame(x=rep(1,4),y=1:4,fill=as.character(10:13))
fails <- function(x,code) stopifnot(identical(tryCatch({force(x);""},error=conditionMessage),code))
fails(audit_cells(tips,tracks,cells,list(map=as.character),"circular",c(0,5)),"TIP_SPACING")
fails(audit_cells(tips,tracks,transform(cells,y=rev(y)),list(map=as.character),"rectangular"),"CELL_MAPPING")
iq <- tempfile()
writeLines("((A:1,B:1)80/95:1,(C:1,D:1)84/98:1);",iq)
obj <- ingest_tree(iq,"iqtree")
stopifnot(setequal(na.omit(obj$source@data$UFboot),c(95,98)))
beast <- ingest_tree(system.file("extdata/BEAST/beast_mcc.tree",package="treeio"),"beast")
stopifnot(length(beast$tree$tip.label)>2,nrow(beast$source@data)>0)
cat(n,"requests plus two injected alignment errors and IQ-TREE/BEAST checks passed\n")
# Tile centres can be distinct while the actual rectangles overlap.
track_data <- data.frame(tip=LETTERS[1:4],rna=10:13,prot=10:13)
layer <- rbind(transform(cells,xmin=.5,xmax=1.5),transform(cells,x=2,xmin=1.5,xmax=2.5))
scale <- list(map=as.character)
stopifnot(audit_cells(tips,track_data,layer,scale,"rectangular")$checked_cells==8L)
fails(audit_cells(tips,track_data,transform(layer,xmax=xmax+.05),scale,"rectangular"),"TRACK_OVERLAP")
fails(audit_cells(tips,track_data,transform(layer,xmin=x),scale,"rectangular"),"TRACK_BOUNDS")
cat("Touching and overlapping tile bounds distinguished\n")
