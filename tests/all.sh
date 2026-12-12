#!/bin/sh
set -eu
python tests/check_skills.py
Rscript --vanilla tests/contract.R
Rscript --vanilla tests/space.R
python tests/test_transport.py Rscript --vanilla mcp/local.R
python tests/active.py
python tests/test_transport.py
Rscript --vanilla benchmark/pilot.R
if [ "${DOCKER_TESTS:-0}" = "1" ]; then
  python tests/test_transport.py docker run --rm -i --network none ggtree-ai:pilot
  sh tests/docker_http.sh
fi
