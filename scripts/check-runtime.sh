#!/usr/bin/env bash
set -euo pipefail

lua_files=(addon/AuraGlance/*.lua tests/test_*.lua)
for file in "${lua_files[@]}"; do
    luac5.1 -p "$file"
done
for test in tests/test_*.lua; do
    lua5.1 "$test"
done
