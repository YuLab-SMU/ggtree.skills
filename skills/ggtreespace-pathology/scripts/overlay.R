# Zero-based pixel centres, origin top left, x rightwards and y downwards.
overlay_clones <- function(tree, points, image, registration_id, lineage_source) {
  if (length(registration_id)!=1 || !is.character(registration_id) ||
      !nzchar(trimws(registration_id))) stop("REGISTRATION_REQUIRED")
  if (!identical(lineage_source,"independent")) stop("INDEPENDENT_TREE_REQUIRED")
  if (!is.matrix(image) && length(dim(image))!=3L) stop("IMAGE_REQUIRED")
  w <- ncol(image)
  h <- nrow(image)
  if (!all(c("tip","x","y") %in% names(points)) || anyDuplicated(points$tip) ||
      anyDuplicated(tree$tip.label) || anyNA(points$tip) ||
      !setequal(tree$tip.label,points$tip)) stop("CLONE_COVERAGE")
  if (is.null(tree$edge.length) || any(!is.finite(tree$edge.length)) ||
      any(tree$edge.length<=0) || !ape::is.rooted(tree) || !ape::is.binary(tree))
    stop("ANCESTOR_MODEL_REVIEW")
  pts <- points[match(tree$tip.label,points$tip),,drop=FALSE]
  if (!is.numeric(pts$x) || !is.numeric(pts$y) || any(!is.finite(c(pts$x,pts$y))) ||
      any(pts$x < 0 | pts$x > w-1 | pts$y < 0 | pts$y > h-1)) stop("PIXEL_BOUNDS")
  xy <- cbind(x=pts$x,y=h-1-pts$y)
  rownames(xy) <- pts$tip
  modeled <- ggtreeSpace::make_ts_data(tree,xy)
  tips <- modeled[modeled$isTip,]
  ix <- match(rownames(xy), tips$label)
  if (anyNA(ix) || !all(is.finite(c(modeled$x,modeled$y))) ||
      !all(abs(tips$x[ix]-xy[,1])<1e-7 & abs(tips$y[ix]-xy[,2])<1e-7)) stop("COORDINATE_MAPPING")
  p <- ggplot2::ggplot() +
    ggplot2::annotation_raster(as.raster(image),-.5,w-.5,-.5,h-.5) +
    ggtreeSpace::geom_treespace(tree,xy,colour="#163F4F",linewidth=.8) +
    ggplot2::geom_point(data=as.data.frame(xy),ggplot2::aes(x=x,y=y),shape=21,
                        colour="white",fill="#B44227",size=4) +
    ggplot2::geom_text(data=as.data.frame(xy),ggplot2::aes(x=x,y=y,label=rownames(xy)),
                       nudge_y=.055*h,colour="#163F4F",fontface="bold") +
    ggplot2::coord_fixed(xlim=c(-.5,w-.5),ylim=c(-.5,h-.5),expand=FALSE) +
    ggplot2::theme_void() +
    ggplot2::labs(title="Clone locations on a registered image",
      caption="Points are input coordinates. Internal positions are estimates. Lines do not show migration.") +
    ggplot2::theme(plot.margin=ggplot2::margin(16,16,16,16),
      plot.title=ggplot2::element_text(face="bold",margin=ggplot2::margin(b=10)),
      plot.caption=ggplot2::element_text(hjust=0,margin=ggplot2::margin(t=10)))
  list(plot=p,observed=xy,estimated=modeled[!modeled$isTip,c("node","x","y")],
       registration_id=registration_id,transform="x, H - 1 - y")
}
