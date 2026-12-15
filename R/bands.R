# A bounded, read-only endpoint. Never load a client-supplied plot, path or expression.
base_path <- if (exists(".ggtree_base",inherits=FALSE)) .ggtree_base else "."
source(file.path(base_path,"skills/ggtree-extra-multiomics/scripts/bands.R"),local=TRUE)

audit_bands_json <- function(request_json) {
  error <- function(code) list(status="error",scope="centres_only",code=code)
  response <- tryCatch({
    if (!is.character(request_json) || length(request_json)!=1L || is.na(request_json) ||
        nchar(request_json,type="bytes")>500000L || !jsonlite::validate(request_json))
      stop("INVALID_JSON")
    req <- jsonlite::parse_json(request_json,simplifyVector=FALSE)
    tryCatch(band_report(req),error=function(e) error("BAND_CHECK_FAILED"))
  },error=function(e) error("INVALID_JSON"))
  as.character(jsonlite::toJSON(response,auto_unbox=TRUE,digits=NA))
}
