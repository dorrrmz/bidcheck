#!/bin/sh
set -eu
cd "$(dirname "$0")"
moon build --release --target js
mkdir -p dist
cp _build/js/release/build/bidcheck.js dist/bidcheck-core.mjs
