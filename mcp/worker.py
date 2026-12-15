"""One request, one R session. Never interpolate request content into R code."""
import sys
from rpy2 import robjects

handlers = {
    "render_tree": ("R/contract.R", "render_json"),
    "audit_fruit_bands": ("R/bands.R", "audit_bands_json"),
}
source, handler = handlers[sys.argv[1]]
robjects.r["source"](source)
result = robjects.globalenv[handler](sys.stdin.read())[0]
sys.stdout.write(result)
