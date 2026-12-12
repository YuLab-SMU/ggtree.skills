# Probe a same-band overlay, independent bands and accidental layer reuse.
suppressPackageStartupMessages({library(ggplot2);library(ggtree);library(ggtreeExtra)})
tr <- ape::read.tree(text="((A:1,B:1):2,C:2);")
dat <- expand.grid(tip=c("B","A","C"),track=c("RNA","protein"),stringsAsFactors=FALSE)
dat$track <- factor(dat$track,levels=c("RNA","protein"))
dat$value <- seq_len(nrow(dat))
new_layers <- function() {
  list(tiles=geom_fruit(data=dat,geom=geom_tile,mapping=aes(x=track,y=tip,fill=value)),
       marks=geom_fruit(data=dat[6:1,],geom=geom_point,mapping=aes(x=track,y=tip)))
}
new_tree <- function() ggtree(tr,layout="circular")
bands <- function(p) {
  # These two synthetic layers have no axis helpers. Find them by geometry.
  id <- function(geom) which(vapply(p$layers,inherits_geom,logical(1),geom=geom))
  inherits_geom <- function(layer,geom) inherits(layer$geom,geom)
  built <- ggplot_build(p)$data
  get_band <- function(i) {
    stopifnot(length(i)==1L)
    d <- built[[i]]
    stopifnot(nrow(d)==6L,all(is.finite(d$x)),all(is.finite(d$y)),
              length(unique(d$x))==2L,all(table(d$x,d$y)==1))
    sort(unique(d$x))
  }
  list(tile=get_band(id("GeomTile")),point=get_band(id("GeomPoint")))
}
separate <- function(pair) new_tree()+pair$tiles+pair$marks
overlay <- function(pair) new_tree()+geom_fruit_list(pair$tiles,pair$marks)
pair <- new_layers()
together <- bands(overlay(pair))
reused <- bands(separate(pair))
fresh <- bands(separate(new_layers()))
stopifnot(isTRUE(all.equal(together$tile,together$point)),min(fresh$point)>max(fresh$tile))
summarize <- function(design,x) data.frame(
  ggtree=as.character(packageVersion("ggtree")),ggtreeExtra=as.character(packageVersion("ggtreeExtra")),
  ggplot2=as.character(packageVersion("ggplot2")),design=design,
  tile_min=min(x$tile),tile_max=max(x$tile),point_min=min(x$point),point_max=max(x$point),
  same_coordinates=isTRUE(all.equal(x$tile,x$point)))
result <- rbind(summarize("overlay",together),summarize("separate_reused",reused),
                summarize("separate_fresh",fresh))
write.csv(result,row.names=FALSE)
