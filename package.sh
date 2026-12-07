#!/usr/bin/env bash
# Package dist/ (from build.sh) into a self-contained app with a bundled Java runtime.
#
#   macOS: out/Structure.app and out/Structure-<version>.dmg
#   Linux: out/Structure/ (app image) and out/Structure-<version>-linux-x86_64.tar.gz
#
# Environment:
#   VERSION                  app version, default 1.0.0 (macOS needs N[.N[.N]], first N > 0)
#   MACOS_BUNDLE_ID          default io.github.szymondawi.structure
#   MACOS_SIGN_IDENTITY      e.g. "Developer ID Application: Name (TEAMID)". When set, the app
#                            and its bundled programs are signed for distribution; when unset
#                            the app is left with the ad-hoc signature (fine on your own Mac).
#   NOTARIZE=1               also notarize + staple the .dmg (needs MACOS_SIGN_IDENTITY and
#                            APPLE_ID, APPLE_TEAM_ID, APPLE_APP_PASSWORD)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DIST="$ROOT/dist"
OUT="$ROOT/out"
STAGE="$ROOT/build/package-input"
VERSION="${VERSION:-1.0.0}"
NAME=Structure
# java.base/desktop/rmi are what jdeps finds; the rest cover reflective lookups
# (XML parser wrappers, logging, preferences used by Swing).
MODULES="java.base,java.desktop,java.rmi,java.xml,java.logging,java.prefs,java.naming,jdk.unsupported"

[ -f "$DIST/Structure.jar" ] || { echo "Run ./build.sh first" >&2; exit 1; }

rm -rf "$OUT" "$STAGE"
mkdir -p "$OUT" "$STAGE"
# Everything except the shell launcher goes inside the app; AppPaths finds it next to the jar.
cp -R "$DIST/Structure.jar" "$DIST/bin" "$DIST/images" "$DIST/library" "$STAGE/"
chmod +x "$STAGE/bin/structure" "$STAGE/library/neighbor/neighbor"

COMMON=(--name "$NAME" --input "$STAGE" --main-jar Structure.jar --main-class RunStructure
        --app-version "$VERSION" --add-modules "$MODULES" --dest "$OUT"
        --description "STRUCTURE population genetics software")

case "$(uname -s)" in
Darwin)
  BUNDLE_ID="${MACOS_BUNDLE_ID:-io.github.szymondawi.structure}"
  SIGN_ARGS=()
  if [ -n "${MACOS_SIGN_IDENTITY:-}" ]; then
    echo "==> Signing bundled programs"
    for bin in "$STAGE/bin/structure" "$STAGE/library/neighbor/neighbor"; do
      codesign --force --options runtime --timestamp --sign "$MACOS_SIGN_IDENTITY" "$bin"
    done
    # jpackage (JDK 21) takes only the "Name (TEAMID)" part and prepends
    # "Developer ID Application: " itself.
    SIGN_ARGS=(--mac-sign --mac-signing-key-user-name "${MACOS_SIGN_IDENTITY#Developer ID Application: }")
    [ -n "${MACOS_KEYCHAIN:-}" ] && SIGN_ARGS+=(--mac-signing-keychain "$MACOS_KEYCHAIN")
  fi

  echo "==> Building $NAME.app"
  jpackage --type app-image "${COMMON[@]}" --mac-package-identifier "$BUNDLE_ID" \
    --mac-package-name "$NAME" ${SIGN_ARGS[@]+"${SIGN_ARGS[@]}"}

  echo "==> Building disk image"
  DMG="$OUT/$NAME-$VERSION.dmg"
  hdiutil create -volname "$NAME" -srcfolder "$OUT/$NAME.app" -ov -format UDZO "$DMG" >/dev/null
  if [ -n "${MACOS_SIGN_IDENTITY:-}" ]; then
    codesign --force --timestamp --sign "$MACOS_SIGN_IDENTITY" "$DMG"
  fi

  if [ "${NOTARIZE:-0}" = "1" ]; then
    echo "==> Notarizing (this can take a few minutes)"
    xcrun notarytool submit "$DMG" --apple-id "$APPLE_ID" --team-id "$APPLE_TEAM_ID" \
      --password "$APPLE_APP_PASSWORD" --wait
    xcrun stapler staple "$DMG"
  fi

  codesign --verify --deep --strict --verbose=1 "$OUT/$NAME.app"
  echo "==> Done: $DMG"
  ;;
Linux)
  echo "==> Building $NAME app image"
  jpackage --type app-image "${COMMON[@]}"
  TARBALL="$OUT/$NAME-$VERSION-linux-$(uname -m).tar.gz"
  tar -C "$OUT" -czf "$TARBALL" "$NAME"
  echo "==> Done: $TARBALL (run $NAME/bin/$NAME)"
  ;;
*)
  echo "Unsupported platform: $(uname -s)" >&2; exit 1 ;;
esac

rm -rf "$STAGE"
