#!/bin/sh
# Replaces source with a release of FPSpreadsheet.
# Usage: scripts/update.sh 2.0.0
# Then look at the changes with git diff, run tests/run.sh, and change the version in README.md.
set -e
if [ $# -ne 1 ]; then
  echo "Usage: $0 <version of FPSpreadsheet>" >&2
  exit 2
fi
VERSION=$1
cd "$(dirname "$0")/.."
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
trap 'exit 1' HUP INT TERM
curl -fsSL -o "$WORK/fps.zip" "https://downloads.sourceforge.net/project/lazarus-ccr/FPSpreadsheet/fpspreadsheet-$VERSION.zip"
unzip -q "$WORK/fps.zip" -d "$WORK"
FROM=$WORK/FPSpreadsheet/source

# The controls need the LCL of Lazarus, and so do the units that register them there.
rm -r "$FROM/visual" "$FROM/design"
rm "$FROM/export/fpsexportreg.pas"
# Belongs to no package of FPSpreadsheet, and does not compile
rm -f "$FROM/common/fpschartstyles.pas"
# Only prints and compares numbers in the tests of the AES units. It does not compile in the
# mode of Delphi.
rm -f "$FROM/crypto/3rdParty/aes/mem_util.pas"
if grep -rlE 'GNU General Public License' "$FROM"; then
  echo "The files above may be under the GPL. Look at them first." >&2
  exit 1
fi

# On Linux, FPSpreadsheet would take the separators from the locale. In the locale C, which
# services have, there is no separator for thousands, and #0 ends up in the files.
SETTING='{.$DEFINE FPS_DONT_USE_CLOCALE}'
if [ "$(grep -cF "$SETTING" "$FROM/fps.inc")" != 1 ]; then
  echo "fps.inc no longer has $SETTING. Look at this change again." >&2
  exit 1
fi
CR=$(printf '\r')
sed "s|^{\.\(\$DEFINE FPS_DONT_USE_CLOCALE}\)$CR*\$|{\1 // Changed for Arti Studio on $(date +%Y-%m-%d): the locale C broke files|" \
  "$FROM/fps.inc" > "$WORK/fps.inc"
if cmp -s "$WORK/fps.inc" "$FROM/fps.inc"; then
  echo "fps.inc could not be changed." >&2
  exit 1
fi
mv "$WORK/fps.inc" "$FROM/fps.inc"

rm -rf source resource
cp -R "$FROM" source
# The unit fpsDataset links the icon of its component.
mkdir resource
cp "$WORK/FPSpreadsheet/resource/fpsdatasetreg.res" resource/
find source resource -type f -exec chmod 644 {} +
echo "source has FPSpreadsheet $VERSION."
