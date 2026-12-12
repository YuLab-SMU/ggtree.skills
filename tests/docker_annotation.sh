#!/bin/sh
set -eu
# The reference image supplies a second R library. Only mount the files needed for the check.
docker run --rm --network none --entrypoint /bin/sh \
  --mount "type=bind,source=$PWD/skills/ggtree-annotate,target=/check/skills/ggtree-annotate,readonly" \
  --mount "type=bind,source=$PWD/tests/annotation.R,target=/check/tests/annotation.R,readonly" \
  --mount "type=bind,source=$PWD/benchmark/fruit-check.R,target=/check/benchmark/fruit-check.R,readonly" \
  --workdir /check ggtree-ai:pilot -c 'Rscript --vanilla tests/annotation.R && Rscript --vanilla benchmark/fruit-check.R'
