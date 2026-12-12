# Start in the project root. Active-session forwarding is an explicit opt-in.
project <- normalizePath(".")
render_tool <- local({
  root <- project
  function(request_json) {
    ctx <- new.env(parent=globalenv())
    ctx$.ggtree_base <- root
    source(file.path(root,"R","contract.R"),local=ctx,chdir=FALSE)
    answer <- ctx$render_json(request_json)
    if (identical(jsonlite::parse_json(answer)$status,"error"))
      return(ellmer::ContentToolResult(error=answer))
    answer
  }
})
tool <- ellmer::tool(fun=render_tool,name="render_tree",
  description=paste("Render reference tree and shared-scale numeric tracks. Read status, coverage,",
    "alignment and LWR ledger. Disclose exclusions on review. Files in GGTREE_OUT."),
  arguments=list(request_json=ellmer::type_string(paste("JSON with format=newick, tree with lengths,",
    "layout=rectangular or circular, tracks=[{tip, ...numbers}]. For format=jplace replace tree",
    "with a jplace v3 object and explicit threshold."))))
mcptools::mcp_server(tools=list(tool),session_tools="--active" %in% commandArgs(TRUE))
