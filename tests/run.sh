#!/bin/sh
# Compiles all units with the options of Arti Studio, and runs the tests.
# Set FPC to the compiler to choose another one, and LAZUTILS to the units of saaksin/lazutils
# when that repository is not next to this one.
set -e
cd "$(dirname "$0")/.."
LAZUTILS=${LAZUTILS:-$(cd .. && pwd)/lazutils/src}
if [ ! -f "$LAZUTILS/lazutf8.pas" ]; then
  echo "There are no units of LazUtils in $LAZUTILS. Set LAZUTILS." >&2
  exit 1
fi
PACKAGE_PATHS="-Fu$LAZUTILS -Fi$LAZUTILS"
for dir in . common dataset export crypto crypto/3rdParty/aes crypto/3rdParty/fcl-hash; do
  PACKAGE_PATHS="$PACKAGE_PATHS -Fusource/$dir -Fisource/$dir"
done
. scripts/fpc.sh
OUT=build/tests
rm -rf "$OUT"
mkdir -p "$OUT"
# A program that uses every unit, so that none is forgotten
{
  echo 'program AllUnits;'
  echo 'uses'
  find source -name '*.pas' -o -name '*.pp' | sort | \
    sed 's|.*/||; s|\.[a-z]*$||; $!s|$|,|; $s|$|;|'
  echo 'begin'
  echo 'end.'
} > "$OUT/AllUnits.dpr"
compile -v0e "-FU$OUT" "-FE$OUT" "$OUT/AllUnits.dpr"
"$OUT/AllUnits"
compile -v0e -gl "-FU$OUT" "-FE$OUT" tests/SpreadsheetTests.dpr
"$OUT/SpreadsheetTests"
