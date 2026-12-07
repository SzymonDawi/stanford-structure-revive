#!/usr/bin/env bash
# Build STRUCTURE (C kernel + Java GUI) into a runnable dist/ directory.
#
# Layout produced (the GUI resolves these paths relative to its working dir):
#   dist/Structure.jar
#   dist/structure                  launcher script
#   dist/bin/structure              C kernel (command-line program)
#   dist/images/                    GUI icons
#   dist/library/neighbor/          neighbor-joining tree tool + notes
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUILD="$ROOT/build"
DIST="$ROOT/dist"
FE="$ROOT/frontend"

rm -rf "$BUILD" "$DIST"
mkdir -p "$BUILD/classes" "$DIST/bin" "$DIST/library/neighbor/plots"

echo "==> Building C kernel"
# -fcommon: the 2000s-era sources define globals in headers (GCC >= 10 rejects that by default).
make -C "$ROOT/kernel" clean >/dev/null
make -C "$ROOT/kernel" CFLAGS="-Wall -pedantic -fcommon -w" >/dev/null
cp "$ROOT/kernel/structure" "$DIST/bin/structure"
make -C "$ROOT/kernel" clean >/dev/null

echo "==> Building neighbor (tree plotting tool)"
cp -r "$FE/library/neighbor" "$BUILD/neighbor"
rm -f "$BUILD/neighbor/neighbor" "$BUILD/neighbor/drawtree"   # shipped binaries are macOS i386
make -C "$BUILD/neighbor" CFLAGS="-O2 -w" LIBS=-lm neighbor >/dev/null
cp "$BUILD/neighbor/neighbor" "$FE/library/neighbor/NOTE" "$FE/library/neighbor/COPYRIGHT" \
   "$FE/library/neighbor/fontfile" "$DIST/library/neighbor/"

echo "==> Compiling Java GUI"
# Third-party libraries (jas plotting, Sun Jimi imaging) ship only as .class files.
cp -r "$FE/jas" "$FE/com" "$BUILD/classes/"
find "$FE" -name '*.java' > "$BUILD/sources.txt"
javac -nowarn -encoding ISO-8859-1 -cp "$BUILD/classes" -d "$BUILD/classes" @"$BUILD/sources.txt" 2>&1 \
  | grep -E 'error' || true
[ -f "$BUILD/classes/RunStructure.class" ] || { echo "Java compile failed" >&2; exit 1; }
jar --create --file "$DIST/Structure.jar" --main-class RunStructure -C "$BUILD/classes" .

cp -r "$FE/images" "$DIST/images"

cat > "$DIST/structure" <<'EOF'
#!/usr/bin/env bash
# The GUI looks up bin/, images/ and library/ relative to the working directory.
cd "$(dirname "$(readlink -f "$0")")"
exec java -jar Structure.jar "$@"
EOF
chmod +x "$DIST/structure"

rm -rf "$BUILD"
echo "==> Done. Run: $DIST/structure"
