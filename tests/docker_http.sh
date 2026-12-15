#!/bin/sh
set -eu
work=$(mktemp -d)
id=$(docker run -d --rm -p 127.0.0.1::8000 -e GGTREE_HOST=0.0.0.0 -v "$work:/evidence" "${GGTREE_IMAGE:-ggtree-ai:pilot}" --http)
trap 'docker stop "$id" >/dev/null 2>&1 || true; rm -rf "$work"' EXIT
url="http://$(docker port "$id" 8000/tcp)/mcp"
for n in $(seq 1 35); do
    if curl --silent --max-time 2 --output /dev/null "$url"; then break; fi
    sleep 1
done
python tests/check_http.py "$url" || { docker logs "$id"; exit 1; }
test "$(find "$work" -name audit.json | wc -l)" -eq 2
