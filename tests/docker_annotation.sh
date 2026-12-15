#!/bin/sh
set -eu
# The reference image supplies a second R library. Only mount the files needed for the check.
docker run --rm --network none --entrypoint /bin/sh \
  --mount "type=bind,source=$PWD/skills/ggtree-annotate,target=/check/skills/ggtree-annotate,readonly" \
  --mount "type=bind,source=$PWD/tests/annotation.R,target=/check/tests/annotation.R,readonly" \
  --mount "type=bind,source=$PWD/benchmark/fruit-check.R,target=/check/benchmark/fruit-check.R,readonly" \
  --mount "type=bind,source=$PWD/tests/bands.R,target=/check/tests/bands.R,readonly" \
  --mount "type=bind,source=$PWD/skills/ggtree-extra-multiomics/scripts,target=/check/skills/ggtree-extra-multiomics/scripts,readonly" \
  --mount "type=bind,source=$PWD/R/bands.R,target=/check/R/bands.R,readonly" \
  --mount "type=bind,source=$PWD/examples/bands.json,target=/check/examples/bands.json,readonly" \
  --mount "type=bind,source=$PWD/examples/bands-collision.json,target=/check/examples/bands-collision.json,readonly" \
  --workdir /check "${GGTREE_IMAGE:-ggtree-ai:pilot}" -c 'Rscript --vanilla tests/annotation.R && Rscript --vanilla tests/bands.R'
