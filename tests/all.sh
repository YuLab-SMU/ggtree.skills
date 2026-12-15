#!/bin/sh
set -eu
python tests/check_skills.py
python tests/check_sources.py
Rscript --vanilla tests/docs.R
Rscript --vanilla tests/annotation.R
Rscript --vanilla tests/bands.R
Rscript --vanilla skills/ggtree-docs/scripts/probe.R ggtree '%<+%'
Rscript --vanilla skills/ggtree-docs/scripts/probe.R treeio get.placements jplace
Rscript --vanilla tests/contract.R
Rscript --vanilla tests/space.R
python tests/test_transport.py Rscript --vanilla mcp/local.R
python tests/active.py
python tests/test_transport.py
Rscript --vanilla benchmark/pilot.R
if [ "${DOCKER_TESTS:-0}" = "1" ]; then
  python tests/test_transport.py docker run --rm -i --network none "${GGTREE_IMAGE:-ggtree-ai:pilot}"
  sh tests/docker_http.sh
  sh tests/docker_annotation.sh
fi
