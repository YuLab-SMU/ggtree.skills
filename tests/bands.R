source("R/bands.R")
source("benchmark/fruit-check.R")
# Verify the guard on actual plots, including versions that have fixed layer reuse.
grid <- function(p,intent) band_input(p,intent,2)
both <- new_layers()
shared_plot <- overlay(both)
stopifnot(audit_fruit_bands(shared_plot,"overlay",2)$status=="ok")
separate_plot <- separate(new_layers())
stopifnot(audit_fruit_bands(separate_plot,"separate",2)$status=="ok")
# Require an explicit choice when a second point layer is present.
with_tips <- separate_plot + ggtree::geom_tippoint()
selection <- tryCatch(band_input(with_tips,"separate",2),error=conditionMessage)
stopifnot(identical(selection,"SELECT_BAND_LAYERS"))
chosen <- which(vapply(separate_plot$layers,function(l)
  inherits(l$geom,"GeomTile") || inherits(l$geom,"GeomPoint"),logical(1)))
stopifnot(audit_fruit_bands(with_tips,"separate",2,layers=chosen)$code=="PASS")
stopifnot(identical(tryCatch(band_input(with_tips,"separate",2,rep(chosen[1],2)),
                             error=conditionMessage),"SELECT_BAND_LAYERS"))
rect <- ggtree(tr,layout="rectangular") + new_layers()$tiles + new_layers()$marks
stopifnot(audit_fruit_bands(rect,"separate",2)$code=="PASS")
caught <- tryCatch(audit_fruit_bands(shared_plot,"separate",2),fruit_band_error=function(e)e$report)
stopifnot(caught$code=="BAND_COLLISION",caught$max_pair_difference==0)
reuse_bill <- band_report(grid(separate(both),"separate"))
stopifnot(reuse_bill$code==if(result$same_coordinates[2]) "BAND_COLLISION" else "PASS")
expect <- function(x,code) {
  input <- if (is.character(x)) x else as.character(jsonlite::toJSON(x,auto_unbox=TRUE,digits=NA))
  answer <- jsonlite::parse_json(audit_bands_json(input))
  if (!identical(answer$code,code)) stop(code," expected, received ",answer$code)
  stopifnot(answer$scope=="centres_only",answer$status==if(code=="PASS") "ok" else "error")
  invisible(answer)
}
input <- grid(separate_plot,"separate")
json <- jsonlite::read_json("examples/bands.json")
bad <- jsonlite::read_json("examples/bands-collision.json")
stopifnot(abs(expect(input,"PASS")$gap-.18)<1e-8)
expect(json,"PASS")
expect(bad,"BAND_COLLISION")
expect(within(bad,intent<-"overlay"),"PASS")
expect(within(json,intent<-"overlay"),"OVERLAY_MISMATCH")
expect(within(json,first<-rev(first)),"PASS")
expect(within(json,first<-first[-1]),"BAND_COUNT")
expect(within(json,first[[1]]<-first[[2]]),"BAND_TRACK_GRID")
expect(within(json,first[[1]][[2]]<-2),"BAND_TIP_GRID")
wrong <- expect(within(json,first[[1]][[2]]<-8),"BAND_TIP_GRID")
stopifnot(wrong$wrong_count_y==1,wrong$unexpected_y==8)
shifted <- expect(within(json,first[[1]][[1]]<-9),"BAND_TRACK_GRID")
stopifnot(identical(vapply(shifted$disagreement,`[[`,integer(1),"y"),1:2))
expect(within(json,first[[1]][[1]]<-"3.18"),"BAND_COORDINATES")
expect(within(json,tip_y<-list(1,2,2)),"BAND_TIPS")
expect(within(json,tip_y<-as.list(seq_len(513))),"BAND_TIPS")
expect(within(json,tracks<-1.5),"BAND_SCHEMA")
expect(within(json,tracks<-7),"BAND_SCHEMA")
expect(within(json,intent<-NULL),"BAND_SCHEMA")
expect(within(json,path<-"plot.rds"),"BAND_SCHEMA")
expect("not-json","INVALID_JSON")
expect(paste0('"',strrep("a",500001),'"'),"INVALID_JSON")
swapped <- json
swapped$first <- json$second
swapped$second <- json$first
expect(swapped,"BAND_ORDER")
shift <- function(x,delta) {
  x$second <- lapply(x$second,function(p) list(p[[1]]+delta,p[[2]]))
  x
}
expect(shift(bad,1e-10),"BAND_COLLISION")
expect(shift(bad,.6),"BAND_COLLISION")
expect(shift(bad,.3),"BAND_INTERLEAVED")
expect(shift(within(bad,intent<-"overlay"),1e-10),"PASS")
one <- json
one$tracks <- 1
one$first <- one$first[c(1,3,5)]
one$second <- one$second[c(1,3,5)]
stopifnot(is.list(expect(one,"PASS")$first))
# Stress the bounded input and shuffle rows independently.
large <- list(intent="separate",tracks=6,tip_y=as.list(1:512))
large$first <- unlist(lapply(1:512,function(y) lapply(1:6,function(x)list(x,y))),recursive=FALSE)
large$second <- rev(lapply(large$first,function(p)list(p[[1]]+7,p[[2]])))
stopifnot(expect(large,"PASS")$expected_per_layer==3072L)
cat("Band guard passed for full grids, overlays, collisions, reversed bands and malformed requests\n")
