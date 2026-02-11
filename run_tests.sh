#!/usr/bin/env bash
set -euo pipefail
LC_ALL=C

if [ ! -x ./calc ]; then
  echo "Compilando calc..."
  make -s
fi

mkdir -p tests

./calc < tests/tests.txt | sed 's/[[:space:]]*$//' > tests/out.txt

echo "== Diff (expected vs actual) =="
if diff -u tests/expected.txt tests/out.txt; then
  echo "Todas las pruebas PASAN"
else
  echo "Pruebas con diferencias"
  exit 1
fi
