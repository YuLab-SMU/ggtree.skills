# One unique sample per row. Numeric tracks in a shared, user-declared scale.
coverage_bill <- function(labels, ids) {
  bad <- function(v) anyNA(v) || any(!nzchar(trimws(v))) || any(trimws(v) != v)
  hits <- intersect(labels, ids)
  list(tips=length(labels), rows=length(ids), matched=length(hits),
       tip_fraction=length(hits)/max(1,length(labels)), row_fraction=length(hits)/max(1,length(ids)),
       missing=as.list(setdiff(labels, ids)), extra=as.list(setdiff(ids, labels)),
       duplicate_tips=as.list(unique(labels[duplicated(labels)])),
       duplicate_rows=as.list(unique(ids[duplicated(ids)])),
       ok=is.character(ids) && !bad(labels) && !bad(ids) && !anyDuplicated(labels) &&
         !anyDuplicated(ids) && setequal(labels,ids))
}

audit_cells <- function(tips, tracks, cells, fill_scale, layout, theta=NULL, tol=1e-7) {
  y <- sort(tips$y)
  delta <- diff(y)
  if (layout == "circular") {
    if (length(theta) != 2L || any(!is.finite(theta))) stop("CIRCULAR_RANGE")
    delta <- c(delta, diff(theta) - diff(range(y)))
  }
  if (!length(delta) || any(!is.finite(delta)) || min(delta) <= 0 ||
      max(abs(delta - delta[1])) > tol) stop("TIP_SPACING")
  columns <- names(tracks)[-1]
  xs <- sort(unique(cells$x))
  if (length(xs) != length(columns) || nrow(cells) != nrow(tips)*length(xs)) stop("CELL_COUNT")
  if (anyNA(cells[,c("x","y","fill")])) stop("CELL_MISSING")
  if (any(!is.finite(xs))) stop("CELL_MISSING")
  # Check the built tile edges as well as their centres. Touching edges are valid.
  if (all(c("xmin","xmax") %in% names(cells))) {
    if (any(!is.finite(c(cells$xmin,cells$xmax))) ||
        any(cells$xmin>=cells$x | cells$xmax<=cells$x)) stop("TRACK_BOUNDS")
    edges <- vapply(xs,function(x) {
      rows <- cells$x==x
      c(min(cells$xmin[rows]),max(cells$xmax[rows]))
    },numeric(2))
    if (length(xs)>1L && any(edges[2,-length(xs)] - edges[1,-1] > tol*max(abs(xs))))
      stop("TRACK_OVERLAP")
  }
  for (i in seq_along(xs)) {
    part <- cells[cells$x == xs[i],,drop=FALSE]
    ix <- match(tips$y, part$y)
    expected <- tracks[[columns[i]]][match(tips$label, tracks$tip)]
    if (nrow(part)!=nrow(tips) || anyNA(ix) ||
        !identical(unname(as.character(part$fill[ix])),unname(as.character(fill_scale$map(expected)))))
      stop("CELL_MAPPING")
  }
  list(status="pass",layout=layout,axis=if(layout=="circular") "angle" else "y",
       step=if(layout=="circular") 360*delta[1]/diff(theta) else delta[1],
       max_gap_deviation=max(abs(delta-delta[1])),checked_cells=nrow(cells),
       track_order=as.list(columns), track_centers=as.list(xs), tips=tips[order(tips$y),c("label","y")])
}

render_tracks <- function(tree, tracks, layout, note="Reference tips only") {
  if (!layout %in% c("rectangular","circular")) stop("UNSUPPORTED_LAYOUT")
  if (!is.data.frame(tracks) || !identical(names(tracks)[1],"tip") ||
      !coverage_bill(tree$tip.label,tracks$tip)$ok) stop("TIP_COVERAGE")
  if (ncol(tracks)<2L || anyDuplicated(names(tracks)) ||
      !all(vapply(tracks[-1],function(x) is.numeric(x) && all(is.finite(x)),logical(1))))
    stop("INVALID_TRACK")
  # geom_fruit scales a single discrete x differently across releases.
  keys <- names(tracks)[-1]
  long <- data.frame(sample_id=rep(tracks$tip,length(keys)),
                     assay=factor(rep(keys,each=nrow(tracks)),levels=keys),
                     signal=unlist(tracks[-1],use.names=FALSE))
  suppressPackageStartupMessages(library(ggplot2))
  span <- max(abs(long$signal),1e-10)
  n <- nrow(tracks)
  p <- ggtree::ggtree(tree,layout=layout,colour="#1A3747",linewidth=.65)
  if (n <= 32 && max(nchar(tracks$tip)) <= 9L) {
    label_data <- as.data.frame(p$data[p$data$isTip,c("label","x","y")])
    label_data$x <- label_data$x + .09*max(p$data$x)
    p <- p + ggplot2::geom_text(data=label_data,mapping=ggplot2::aes(x=x,y=y,label=label),
          inherit.aes=FALSE, size=3.8,colour="#163F4F",fontface="bold")
  }
  p <- p + ggtreeExtra::geom_fruit(data=long,geom=geom_tile,
        mapping=ggplot2::aes(y=sample_id,x=assay,fill=signal),offset=.44,pwidth=.4,
        colour="white",linewidth=.3) +
    ggplot2::scale_y_continuous(limits=c(.5,n+.5),expand=c(0,0)) +
    ggplot2::scale_fill_gradient2(low="#126582",mid="#F6F4EA",high="#C0472E",
        midpoint=0,limits=c(-span,span),name="Value") +
    ggplot2::labs(title="Reference tree and sample tracks",
      subtitle=paste(if(layout=="circular") "Inner to outer" else "Left to right",
                     paste(keys,collapse="  /  "),sep="    "),
      caption=note) +
    ggplot2::theme(plot.margin=ggplot2::margin(16,22,16,22),
      plot.title=ggplot2::element_text(face="bold",size=16,colour="#163F4F"),
      plot.subtitle=ggplot2::element_text(size=11,margin=ggplot2::margin(b=16)),
      plot.caption=ggplot2::element_text(size=10,hjust=0,margin=ggplot2::margin(t=16)),
      legend.position="right")
  b <- ggplot2::ggplot_build(p)
  tips <- as.data.frame(p$data[p$data$isTip,c("label","x","y")])
  if (!coverage_bill(tree$tip.label,tips$label)$ok) stop("TREE_MAPPING")
  tiles <- which(vapply(p$layers,function(l) inherits(l$geom,"GeomTile"),logical(1)))
  if (length(tiles)!=1L) stop("TILE_LAYER")
  cells <- b$data[[tiles]]
  audit <- audit_cells(tips,tracks,cells,b$plot$scales$get_scales("fill"),layout,
                       b$layout$panel_params[[1]]$theta.range)
  list(plot=p, alignment=audit, cells=cells)
}
