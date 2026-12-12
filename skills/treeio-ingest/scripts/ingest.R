# Local files only. Keep the original object alongside the projection used for drawing.
ingest_tree <- function(path, format, threshold = NULL) {
  if (!file.exists(path) || dir.exists(path)) stop("LOCAL_FILE_REQUIRED")
  if (identical(format, "jplace")) return(read_placements(path, threshold))
  if (!is.null(threshold)) stop("LWR_WITHOUT_PLACEMENTS")
  obj <- switch(format, newick = treeio::read.newick(path),
                iqtree = treeio::read.iqtree(path), beast = treeio::read.beast(path),
                jtree = treeio::read.jtree(path), stop("UNSUPPORTED_FORMAT"))
  if (inherits(obj, c("multiPhylo","treedataList"))) stop("SELECT_ONE_TREE")
  list(tree = ape::as.phylo(obj), source = obj, lwr = list(status = "not_applicable"))
}

read_placements <- function(path, threshold) {
  number <- function(z) is.numeric(z) && length(z) == 1L && is.finite(z)
  nonblank <- function(z) is.character(z) && length(z) == 1L && nzchar(trimws(z))
  if (!number(threshold) || threshold < 0 || threshold > 1) stop("EXPLICIT_LWR_THRESHOLD_REQUIRED")
  j <- jsonlite::read_json(path, simplifyVector = FALSE)
  if (!is.list(j) || !identical(j$version, 3L) || !nonblank(j$tree) ||
      !length(j$placements) || anyDuplicated(names(j))) stop("INVALID_JPLACE_V3")
  if (!all(vapply(j$fields, nonblank, logical(1)))) stop("BAD_FIELDS")
  fields <- unlist(j$fields, use.names = FALSE)
  if (anyDuplicated(fields) || !all(c("edge_num","like_weight_ratio","likelihood",
                                     "distal_length","pendant_length") %in% fields)) stop("BAD_FIELDS")
  edges <- regmatches(j$tree, gregexpr("\\{[0-9]+\\}", j$tree))[[1]]
  edges <- as.numeric(gsub("[{}]", "", edges))
  if (!length(edges) || anyDuplicated(edges)) stop("EDGE_MAP")
  ledger <- list()
  candidates <- list()
  for (a in j$placements) {
    if (anyDuplicated(names(a)) || !xor("n" %in% names(a), "nm" %in% names(a)) ||
        !length(a$p)) stop("BAD_PLACEMENT")
    entries <- if ("nm" %in% names(a)) a$nm else lapply(a$n, function(x) list(x, 1))
    if (!length(entries)) stop("EMPTY_QUERY")
    mat <- do.call(rbind, lapply(a$p, function(row) {
      if (length(row) != length(fields) || !all(vapply(row, number, logical(1)))) stop("BAD_ROW")
      unlist(row, use.names = FALSE)
    }))
    colnames(mat) <- fields
    ed <- mat[, "edge_num"]
    w <- mat[, "like_weight_ratio"]
    if (!all(ed %in% edges) || anyDuplicated(ed)) stop("EDGE_MAP")
    if (any(w < 0 | w > 1) || sum(w) > 1+1e-6 || sum(w) <= 0) stop("LWR_RANGE_OR_SUM")
    best <- abs(w - max(w)) <= 1e-12
    tied <- sum(best) > 1L
    partial <- sum(w) < 1-1e-6
    low <- max(w) < threshold
    for (entry in entries) {
      if (length(entry) != 2L || !nonblank(entry[[1]]) || !number(entry[[2]]) ||
          entry[[2]] <= 0) stop("BAD_QUERY")
      id <- entry[[1]]
      candidates[[length(candidates)+1L]] <- data.frame(query=id, edge=ed, weight=w)
      ledger[[length(ledger)+1L]] <- data.frame(query=id, multiplicity=entry[[2]],
        candidates=length(w), best_edges=paste(sort(ed[best]),collapse=","),
        max_lwr=max(w), reported_mass=sum(w), tied=tied, low=low, partial=partial,
        retain=!tied && !partial && !low, stringsAsFactors=FALSE)
    }
  }
  ledger <- do.call(rbind, ledger)
  raw <- do.call(rbind, candidates)
  if (anyDuplicated(ledger$query)) stop("DUPLICATE_QUERY")
  obj <- treeio::read.jplace(path)
  parsed <- treeio::get.placements(obj, by="all")
  # A parser can silently drop an edge or coerce numeric-looking query IDs.
  ix <- order(raw$query, raw$edge)
  iy <- order(as.character(parsed$name), parsed$edge_num)
  if (length(iy) != length(ix) || !identical(raw$query[ix], as.character(parsed$name[iy])) ||
      !all(raw$edge[ix] == parsed$edge_num[iy]) ||
      !all(abs(raw$weight[ix] - parsed$like_weight_ratio[iy]) < 1e-10)) stop("PARSER_DISAGREEMENT")
  keep <- ledger$query[ledger$retain]
  selected <- raw[raw$query %in% keep &
                  raw$weight == ledger$max_lwr[match(raw$query,ledger$query)], , drop=FALSE]
  list(tree=ape::as.phylo(obj), source=obj, candidates=raw, selected=selected,
       lwr=list(status=if (all(ledger$retain)) "pass" else "review",
                threshold=threshold, queries=nrow(ledger), retained=length(keep),
                excluded=nrow(ledger)-length(keep), ledger=ledger))
}
