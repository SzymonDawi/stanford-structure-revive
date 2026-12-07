#!/usr/bin/env bash
# Build STRUCTURE (C kernel + Java GUI) into a runnable dist/ directory.
# Works on Linux and macOS (on macOS the C programs are universal: arm64 + x86_64).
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

# Old C code: -fcommon allows globals defined in headers (GCC >= 10 / clang reject
# that by default); the -Wno-error flags stop modern compilers from failing on
# K&R-era idioms they now treat as errors.
LEGACY_CFLAGS="-fcommon -w -Wno-error=implicit-function-declaration -Wno-error=implicit-int -Wno-error=int-conversion -Wno-error=incompatible-pointer-types"

CC="${CC:-gcc}"
if [ "$(uname -s)" = "Darwin" ]; then
  CC="cc -arch arm64 -arch x86_64 -mmacosx-version-min=11.0"
fi

rm -rf "$BUILD" "$DIST"
mkdir -p "$BUILD/classes" "$DIST/bin" "$DIST/library/neighbor/plots"

echo "==> Building C kernel ($CC)"
make -C "$ROOT/kernel" clean >/dev/null
make -C "$ROOT/kernel" CC="$CC" CFLAGS="$LEGACY_CFLAGS" >/dev/null
cp "$ROOT/kernel/structure" "$DIST/bin/structure"
make -C "$ROOT/kernel" clean >/dev/null

echo "==> Building neighbor (tree plotting tool)"
cp -r "$FE/library/neighbor" "$BUILD/neighbor"
rm -f "$BUILD/neighbor/neighbor" "$BUILD/neighbor/drawtree"   # shipped binaries are macOS i386
make -C "$BUILD/neighbor" CC="$CC" CFLAGS="-O2 $LEGACY_CFLAGS" LIBS=-lm LDLIBS=-lm neighbor >/dev/null
cp "$BUILD/neighbor/neighbor" "$FE/library/neighbor/NOTE" "$FE/library/neighbor/COPYRIGHT" \
   "$FE/library/neighbor/fontfile" "$DIST/library/neighbor/"

echo "==> Compiling Java GUI"
# Third-party libraries (jas plotting, Sun Jimi imaging) ship only as .class files.
cp -r "$FE/jas" "$FE/com" "$BUILD/classes/"
find "$FE" -name '*.java' ! -name '._*' > "$BUILD/sources.txt"
javac -nowarn -encoding ISO-8859-1 -cp "$BUILD/classes" -d "$BUILD/classes" @"$BUILD/sources.txt" 2>&1 \
  | grep -E 'error' || true
[ -f "$BUILD/classes/RunStructure.class" ] || { echo "Java compile failed" >&2; exit 1; }
jar --create --file "$DIST/Structure.jar" --main-class RunStructure -C "$BUILD/classes" .

cp -r "$FE/images" "$DIST/images"
find "$DIST" \( -name '._*' -o -name '.DS_Store' \) -delete

cat > "$DIST/structure" <<'EOF'
#!/usr/bin/env bash
# The GUI looks up bin/, images/ and library/ relative to the working directory.
cd "$(dirname "$0")"
exec java -jar Structure.jar "$@"
EOF
chmod +x "$DIST/structure"

rm -rf "$BUILD"
echo "==> Done. Run: $DIST/structure"
