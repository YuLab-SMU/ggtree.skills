# Start in the project root. Active-session forwarding is an explicit opt-in.
make_handler <- function(root, script, handler) {
  force(root)
  force(script)
  force(handler)
  function(request_json) {
    ctx <- new.env(parent=globalenv())
    ctx$.ggtree_base <- root
    source(file.path(root,"R",script),local=ctx,chdir=FALSE)
    answer <- ctx[[handler]](request_json)
    if (identical(jsonlite::parse_json(answer)$status,"error"))
      return(ellmer::ContentToolResult(error=answer))
    answer
  }
}
project <- normalizePath(".")
tool <- ellmer::tool(fun=make_handler(project,"contract.R","render_json"),name="render_tree",
  description=paste("Render reference tree and shared-scale numeric tracks. Read status, coverage,",
    "alignment and LWR ledger. Disclose exclusions on review. Files in GGTREE_OUT."),
  arguments=list(request_json=ellmer::type_string(paste("JSON with format=newick, tree with lengths,",
    "layout=rectangular or circular, tracks=[{tip, ...numbers}]. For format=jplace replace tree",
    "with a jplace v3 object and explicit threshold."))))
bands <- ellmer::tool(fun=make_handler(project,"bands.R","audit_bands_json"),name="audit_fruit_bands",
  description=paste("Check two complete discrete ggtreeExtra layer grids before saving a plot.",
    "Checks centres only. No files, sample identities or values are checked. Stop on error."),
  arguments=list(request_json=ellmer::type_string(paste("JSON with intent=separate or overlay,",
    "tracks=1 to 6 per layer, tip_y=[3 to 512 unique y coordinates], first and second arrays",
    "of [x,y] pairs from ggplot_build. For separate, all first x must precede all second x."))))
mcptools::mcp_server(tools=list(tool,bands),session_tools="--active" %in% commandArgs(TRUE))
