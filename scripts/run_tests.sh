#!/usr/bin/env bash
# Builds and runs each tests/*_test.zc in parallel. Exits with 1 if any fails.
# Usage: scripts/run_tests.sh [tests/x_test.zc ...]
set -u
cd "$(dirname "$0")/.."
ZC="${ZC:-../../toolchain/bin/zc}"
mkdir -p build/tests
files=("$@")
[ ${#files[@]} -eq 0 ] && files=(tests/*_test.zc)
for f in "${files[@]}"; do
  name=$(basename "$f" .zc)
  ( "$ZC" run -w "$f" -o "build/tests/$name" > "build/tests/$name.log" 2>&1; echo $? > "build/tests/$name.status" ) &
done
wait
failed=0
for f in "${files[@]}"; do
  name=$(basename "$f" .zc)
  status=$(cat "build/tests/$name.status")
  if [ "$status" = "0" ]; then
    echo "ok    $name ($(grep -c 'TEST:' "build/tests/$name.log") tests)"
  else
    failed=1
    echo "FAIL  $name"
    grep -vE 'warning:|note:|^[0-9]+ warnings? generated' "build/tests/$name.log" | sed 's/^/      /' | head -40
  fi
done
exit $failed
