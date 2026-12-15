# Guard the centres of two fully populated, discrete external layers.
# The order is intentional: first inner/left, second outer/right.
band_input <- function(plot, intent, tracks, layers=NULL) {
  built <- ggplot2::ggplot_build(plot)
  if (nrow(built$layout$layout)!=1L) stop("BAND_PANEL")
  if (is.null(layers)) {
    find_geom <- function(kind)
      which(vapply(plot$layers, function(l) inherits(l$geom,kind), logical(1)))
    tile <- find_geom("GeomTile")
    point <- find_geom("GeomPoint")
    if (length(tile)!=1L || length(point)!=1L) stop("SELECT_BAND_LAYERS")
    layers <- c(tile,point)
  }
  if (!is.numeric(layers) || length(layers)!=2L || anyNA(layers) ||
      !all(layers %in% seq_along(built$data)) || anyDuplicated(layers))
    stop("SELECT_BAND_LAYERS")
  tips <- plot$data$y[plot$data$isTip]
  if (!length(tips)) stop("BAND_TIPS")
  coords <- function(i) {
    x <- built$data[[i]]
    if (!all(c("x","y","PANEL") %in% names(x)) || anyNA(x$PANEL) ||
        !all(as.character(x$PANEL)=="1")) stop("BAND_PANEL")
    unname(Map(function(a,b) list(a,b),as.numeric(x$x),as.numeric(x$y)))
  }
  list(intent=intent,tracks=tracks,tip_y=unname(as.list(tips)),
       first=coords(layers[1]),second=coords(layers[2]))
}

band_report <- function(req) {
  report <- list(status="error",code="BAND_SCHEMA",scope="centres_only")
  fail <- function(code,layer=NULL) {
    report$code <- code
    if (!is.null(layer)) report$layer <- layer
    report
  }
  sequence_of <- function(x) is.list(x) && is.null(names(x))
  scalar <- function(x) is.numeric(x) && length(x)==1L && is.finite(x)
  if (!is.list(req) || anyDuplicated(names(req)) ||
      !setequal(names(req),c("intent","tracks","tip_y","first","second")) ||
      !is.character(req$intent) || length(req$intent)!=1L ||
      !req$intent %in% c("separate","overlay") ||
      !scalar(req$tracks) || !req$tracks %in% 1:6) return(fail("BAND_SCHEMA"))
  report$intent <- req$intent
  n <- length(req$tip_y)
  if (!sequence_of(req$tip_y) || n<3L || n>512L ||
      !all(vapply(req$tip_y,scalar,logical(1)))) return(fail("BAND_TIPS"))
  y <- sort(vapply(req$tip_y,as.numeric,numeric(1)))
  if (anyDuplicated(y)) return(fail("BAND_TIPS"))
  report$tips <- n
  report$tracks <- req$tracks
  report$expected_per_layer <- n*req$tracks
  centers <- list()
  pair <- function(pt) sequence_of(pt) && length(pt)==2L && scalar(pt[[1]]) && scalar(pt[[2]])
  for (name in c("first","second")) {
    pts <- req[[name]]
    if (!sequence_of(pts) || length(pts)!=n*req$tracks) return(fail("BAND_COUNT",name))
    if (!all(vapply(pts,pair,logical(1)))) return(fail("BAND_COORDINATES",name))
    x <- vapply(pts,`[[`,numeric(1),1L)
    observed_y <- vapply(pts,`[[`,numeric(1),2L)
    rows <- match(observed_y,y)
    counts <- tabulate(rows,nbins=n)
    if (anyNA(rows) || any(counts!=req$tracks)) {
      report$wrong_count_y <- as.list(y[counts!=req$tracks])
      report$unexpected_y <- as.list(unique(observed_y[is.na(rows)]))
      return(fail("BAND_TIP_GRID",name))
    }
    # A shifted point, duplicate or missing slot must fail even with the right total count.
    grid <- matrix(x[order(rows,x)],nrow=n,byrow=TRUE)
    tol <- max(abs(x)) * 1e-8
    duplicate <- which(apply(grid,1,function(row) any(diff(row)<=tol)))
    if (length(duplicate)) {
      i <- duplicate[1]
      report$duplicate_y <- as.list(y[duplicate])
      report$example <- list(y=y[i],centres=as.list(grid[i,]))
      return(fail("BAND_TRACK_GRID",name))
    }
    # A disagreement alone cannot identify which row is correct. Return both.
    mismatch <- which(rowSums(abs(sweep(grid,2,grid[1,],"-"))>tol)>0)
    if (length(mismatch)) {
      report$disagreement <- lapply(c(1L,mismatch[1]),function(i)
        list(y=y[i],centres=as.list(grid[i,])))
      return(fail("BAND_TRACK_GRID",name))
    }
    centers[[name]] <- grid[1,]
    report[[name]] <- as.list(centers[[name]])
  }
  a <- centers$first
  b <- centers$second
  tol <- max(abs(c(a,b))) * 1e-8
  gap <- min(b)-max(a)
  drift <- max(abs(a-b))
  if (!all(is.finite(c(gap,drift)))) return(fail("BAND_COORDINATES"))
  report$gap <- gap
  report$max_pair_difference <- drift
  report$tolerance <- tol
  if (req$intent=="overlay" && drift>tol) return(fail("OVERLAY_MISMATCH"))
  if (req$intent=="separate" && gap<=tol) {
    if (any(abs(outer(a,b,"-"))<=tol)) return(fail("BAND_COLLISION"))
    return(fail(if (max(b)<min(a)) "BAND_ORDER" else "BAND_INTERLEAVED"))
  }
  report$status <- "ok"
  report$code <- "PASS"
  report
}

audit_fruit_bands <- function(plot, intent, tracks, layers=NULL) {
  bill <- band_report(band_input(plot,intent,tracks,layers))
  if (bill$status!="ok") {
    stop(structure(list(message=bill$code,call=NULL,report=bill),
                   class=c("fruit_band_error","error","condition")))
  }
  bill
}
