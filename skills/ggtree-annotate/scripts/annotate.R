# Direct tip traits and repeated observations have different keys.
require_keys <- function(d, columns) {
  if (!is.data.frame(d) || anyDuplicated(names(d)) || !setequal(names(d), columns))
    stop("INPUT_COLUMNS")
  d[, columns, drop=FALSE]
}

check_ids <- function(x) {
  if (!is.character(x) || anyNA(x) || any(!nzchar(x)) || any(trimws(x)!=x))
    stop("INVALID_ID")
}

check_membership <- function(expected, ids, source) {
  missing <- setdiff(expected, ids)
  extra <- setdiff(ids, expected)
  if (length(missing) || length(extra))
    stop(source, "_COVERAGE missing=[", paste(missing, collapse=","),
         "] extra=[", paste(extra, collapse=","), "]")
}

# Compare multisets with explicit keys. Row order and row names can change on extraction.
compare_rows <- function(left, right, keys, code) {
  if (!is.data.frame(left) || !all(keys %in% names(left)) || nrow(left)!=nrow(right))
    stop(code)
  normalize <- function(d) {
    d <- as.data.frame(d[, keys, drop=FALSE])
    d <- d[do.call(order, unname(as.list(d))), ,drop=FALSE]
    rownames(d) <- NULL
    d
  }
  if (!identical(normalize(left), normalize(right))) stop(code)
}

audit_annotation <- function(plot, traits, observations, transform) {
  if (!transform %in% c("identity","log")) stop("UNKNOWN_TRANSFORM")
  tree_tips <- as.data.frame(plot$data)[plot$data$isTip, c("label","y","category")]
  if (anyDuplicated(tree_tips$y) || any(!is.finite(tree_tips$y))) stop("TIP_COORDINATES")
  expected <- data.frame(label=traits$tip, category=traits$category)
  compare_rows(tree_tips,expected,c("label","category"),"TRAIT_MAPPING")
  raw <- ggtree::facet_data(plot, "Measurements")
  expected <- data.frame(label=observations$tip, visit=observations$visit,
                         value=observations$value)
  compare_rows(raw,expected,c("label","visit","value"),"PANEL_RECOVERY")
  built <- ggplot2::ggplot_build(plot)
  # xlim_tree can append a blank layer. Locate the actual panel by name.
  idx <- which(vapply(plot$layers, function(l) {
    dat <- l$data
    is.data.frame(dat) && all(c(".panel","visit","value") %in% names(dat)) &&
      nrow(dat)>0 && all(dat$.panel=="Measurements")
  }, logical(1)))
  if (length(idx)!=1L) stop("PANEL_LAYER")
  layer <- built$data[[idx]]
  if (nrow(layer)!=nrow(observations) || anyNA(layer[,c("x","y")]) ||
      length(unique(layer$PANEL))!=1L || as.integer(layer$PANEL[1])!=2L)
    stop("PANEL_SIZE")
  shown <- data.frame(label=tree_tips$label[match(layer$y,tree_tips$y)],x=as.numeric(layer$x))
  groups <- traits$category[match(shown$label,traits$tip)]
  colors <- built$plot$scales$get_scales("colour")$map(groups)
  if (!identical(unname(layer$colour),unname(colors))) stop("PANEL_CATEGORY")
  x <- as.numeric(observations$value)
  wanted <- data.frame(label=observations$tip,x=if (transform=="log") log(x) else x)
  compare_rows(shown,wanted,c("label","x"),"PANEL_POSITION")
  list(tips=nrow(tree_tips),rows=nrow(raw),transform=transform,
       coincident=sum(duplicated(shown)),recovered=raw[,c("label","visit","value")])
}

annotate_tree <- function(tree, traits, observations, transform="identity", unit="") {
  if (!inherits(tree,"phylo") || inherits(tree,"multiPhylo")) stop("ONE_TREE_REQUIRED")
  ids <- tree$tip.label
  check_ids(ids)
  if (length(ids)<2L || anyDuplicated(ids)) stop("TREE_KEY")
  if (any(tree$node.label %in% ids)) stop("AMBIGUOUS_NODE_LABEL")
  traits <- require_keys(traits, c("tip","category"))
  observations <- require_keys(observations, c("tip","visit","value"))
  for (x in list(traits$tip, traits$category, observations$tip, observations$visit))
    check_ids(x)
  if (anyDuplicated(traits$tip)) stop("DUPLICATE_TRAIT")
  if (anyDuplicated(observations[c("tip","visit")])) stop("DUPLICATE_VISIT")
  check_membership(ids,traits$tip,"TRAIT")
  check_membership(ids,observations$tip,"OBSERVATION")
  if (!is.numeric(observations$value) || any(!is.finite(observations$value)))
    stop("INVALID_VALUE")
  if (!is.character(transform) || length(transform)!=1L ||
      !transform %in% c("identity","log")) stop("UNKNOWN_TRANSFORM")
  if (transform=="log" && any(observations$value<=0)) stop("LOG_DOMAIN")
  if (length(unit)!=1L || !is.character(unit) || is.na(unit)) stop("INVALID_UNIT")
  if (!length(tree$edge.length) || any(!is.finite(tree$edge.length)) ||
      any(tree$edge.length<0) || !any(tree$edge.length>0)) stop("BRANCH_LENGTHS")
  p <- ggtree::ggtree(tree,layout="rectangular",colour="#365365",linewidth=.55)
  p <- ggtree::`%<+%`(p, traits)
  # The panel join projects a subset of columns. Keep the tree columns, but
  # prevent this temporary table from dispatching tree-specific merge methods.
  p$data <- as.data.frame(p$data)
  offset <- max(p$data$x)*.065
  kind <- if (transform=="log") "Natural log of value" else "Value"
  detail <- if (nzchar(unit)) paste0(kind," in ",unit) else kind
  mapping <- if (transform=="log") ggplot2::aes(x=log(value),colour=category) else
    ggplot2::aes(x=value,colour=category)
  groups <- sort(unique(traits$category))
  palette <- c("#146F78","#B1512E","#6149A7","#447C31","#963E6E","#886216")
  if (length(groups)>length(palette)) stop("GROUP_PALETTE")
  p <- p + ggtree::geom_tippoint(ggplot2::aes(colour=category),size=3.4) +
    ggtree::geom_tiplab(offset=offset,colour="#223D4F",size=3.9) +
    ggtree::geom_facet(panel="Measurements",data=observations,
                       geom=ggplot2::geom_point,mapping=mapping,size=3.4) +
    ggtree::xlim_tree(max(p$data$x)*1.43) +
    ggplot2::scale_colour_manual(values=stats::setNames(palette[seq_along(groups)],groups)) +
    ggtree::theme_tree2() +
    ggplot2::labs(title="Tip traits and repeated observations",
                  subtitle=paste(length(ids),"tips   /  ",nrow(observations),"observations"),
                  colour=NULL, x=NULL, caption=paste("Left   Branch distance       Right  ",detail)) +
    ggplot2::theme(legend.position="top",legend.justification="left",
       strip.background=ggplot2::element_rect(fill="#E7F0F3",colour=NA),
       strip.text=ggplot2::element_text(size=11,face="bold",colour="#223D4F",margin=ggplot2::margin(7,0,7,0)),
       plot.title=ggplot2::element_text(size=17,face="bold",colour="#162F41"),
       plot.subtitle=ggplot2::element_text(size=11,colour="#486175"),
       plot.caption=ggplot2::element_text(size=10,colour="#486175",hjust=0,margin=ggplot2::margin(t=13)),
       plot.margin=ggplot2::margin(15,22,15,19),panel.spacing=grid::unit(18,"pt"))
  list(plot=p,tree=tree,unit=unit,traits=traits,observations=observations,
       audit=audit_annotation(p,traits,observations,transform))
}
