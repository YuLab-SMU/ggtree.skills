"""One request, one R session. Never interpolate request content into R code."""
import sys
from rpy2 import robjects

robjects.r["source"]("R/contract.R")
result = robjects.globalenv["render_json"](sys.stdin.read())[0]
sys.stdout.write(result)
