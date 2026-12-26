#!/bin/bash
# Makes the engine archive Rivermill downloads. Its one folder, wine/, holds:
#   bin lib share       CrossOver's Wine, built by the builder from CodeWeavers' sources
#   lib/*.dylib         FreeType, GnuTLS, SDL2, MoltenVK and their libraries, unchanged from WineHQ's macOS package
#   dxmt/               DXMT unchanged from its release; Rivermill puts it in place for the games that use it
#   share/wine/mono/    Wine Mono unchanged from its release: every drive C: gets .NET without a download
#   bin/cabextract      built from the copy in CodeWeavers' sources, for winetricks
#   LICENSES NOTICE     the licences of all of it
set -euo pipefail
cd "$(dirname "$0")"
source ./versions.sh

fetch() { # url sha256 file
  curl -fsSL --retry 3 -o "$3" "$1"
  echo "$2  $3" | shasum -a 256 -c -
}

install=$(find builder/install -mindepth 1 -maxdepth 1 -type d -name 'wine-*' | head -1)
[ -x "$install/usr/local/bin/wine" ] || { echo "no Wine in builder/install"; exit 1; }
rm -rf work out
mkdir -p work out
cp -R "$install/usr/local" work/wine
mkdir -p work/wine/LICENSES
[ -d "$install/LICENSES" ] && cp -R "$install/LICENSES/." work/wine/LICENSES/
[ -f "$install/NOTICE" ] && cp "$install/NOTICE" work/wine/LICENSES/NOTICE-wine

# CodeWeavers' sources build Wine's Windows DLLs with debug info (msi.dll: 2.3 MB of it beside 0.6 MB of code), and
# Wine copies them into every drive C: (1.4 GB each, 2026-12-27). The code stays as built; only the debug info goes.
strip_pe="$(brew --prefix llvm@18 2>/dev/null || true)/bin/llvm-strip"
[ -x "$strip_pe" ] || strip_pe=$(command -v llvm-strip || command -v x86_64-w64-mingw32-strip || true)
[ -x "$strip_pe" ] || { echo "no llvm-strip for Wine's Windows DLLs"; exit 1; }
python3 - work/wine/lib/wine/x86_64-windows work/wine/lib/wine/i386-windows <<'PY' | xargs -0 "$strip_pe" --strip-debug
import os, sys
for top in sys.argv[1:]:
    for d, _, files in os.walk(top):
        for f in files:
            p = os.path.join(d, f)
            if not os.path.islink(p) and open(p, "rb").read(2) == b"MZ":
                sys.stdout.write(p + "\0")
PY
du -sh work/wine/lib/wine/x86_64-windows work/wine/lib/wine/i386-windows

# the libraries WineHQ's Wine 11 ships, for CrossOver's Wine 11 (no clobber: Wine's own files stay)
fetch "$WINEHQ_URL" "$WINEHQ_SHA256" work/winehq.tar.xz
tar -xJf work/winehq.tar.xz -C work "Wine Stable.app/Contents/Resources/wine/lib"
libs="work/Wine Stable.app/Contents/Resources/wine/lib"
find "$libs" -maxdepth 1 -name '*.dylib' -exec cp -an {} work/wine/lib/ \;
# Wine's unix side loads them by name. WineHQ's build finds them in lib/ through an rpath on each .so; the build from
# CodeWeavers' sources has none (run 51976362641: "Wine cannot find the FreeType font library", no libgnutls)
for so in work/wine/lib/wine/x86_64-unix/*.so; do
  case "$(otool -l "$so")" in *'path @loader_path/../../ '*) continue ;; esac
  install_name_tool -add_rpath @loader_path/../../ "$so" 2>/dev/null
  codesign -f -s - "$so"
done

# DXMT
fetch "$DXMT_URL" "$DXMT_SHA256" work/dxmt.tar.gz
mkdir -p work/dxmt-src work/wine/dxmt
tar -xzf work/dxmt.tar.gz -C work/dxmt-src
cp -R "work/dxmt-src/v${DXMT_VERSION}/x86_64-windows" "work/dxmt-src/v${DXMT_VERSION}/i386-windows" "work/dxmt-src/v${DXMT_VERSION}/x86_64-unix" work/wine/dxmt/
mkdir -p work/wine/LICENSES/dxmt
curl -fsSL --retry 3 -o work/wine/LICENSES/dxmt/LICENSE "https://raw.githubusercontent.com/3Shain/dxmt/v${DXMT_VERSION}/LICENSE"
curl -fsSL --retry 3 -o work/wine/LICENSES/dxmt/COPYING.LIB "https://raw.githubusercontent.com/3Shain/dxmt/v${DXMT_VERSION}/COPYING.LIB"

# Wine Mono, shared: Wine finds it in share/wine/mono and puts only its small support package into each drive C:
fetch "$WINE_MONO_URL" "$WINE_MONO_SHA256" work/wine-mono.tar.xz
mkdir -p work/wine/share/wine/mono work/wine/LICENSES/wine-mono
tar -xJf work/wine-mono.tar.xz -C work/wine/share/wine/mono
curl -fsSL --retry 3 -o work/wine/LICENSES/wine-mono/COPYING "https://raw.githubusercontent.com/wine-mono/wine-mono/wine-mono-${WINE_MONO_VERSION}/COPYING"

# cabextract, so that winetricks needs no Homebrew. It is in CodeWeavers' archive, which the builder keeps
# next to itself but unpacks only wine and dxvk from (run 51962017469 failed on builder/sources/cabextract)
tar -xzf "builder/crossover-sources-${CROSS_OVER_VERSION}.tar.gz" -C work sources/cabextract
( cd work/sources/cabextract && ./configure --quiet && make -s )
cp work/sources/cabextract/cabextract work/wine/bin/
mkdir -p work/wine/LICENSES/cabextract
cp work/sources/cabextract/COPYING work/wine/LICENSES/cabextract/

cat > work/wine/LICENSES/NOTICE <<NOTICE
${NAME}: Wine for Rivermill on macOS, made by https://github.com/markgreycode/rivermill-wine

- Wine: built from CodeWeavers' CrossOver ${CROSS_OVER_VERSION} sources
  (https://media.codeweavers.com/pub/crossover/source/crossover-sources-${CROSS_OVER_VERSION}.tar.gz)
  with the scripts of https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder at ${BUILDER_SHA}.
  LGPL 2.1 or later, see the wine folder. This is not CrossOver; CodeWeavers does not make or support it.
- lib/*.dylib except Wine's own: unchanged from WineHQ's macOS package ${WINEHQ_URL}
  (built with MacPorts, https://github.com/Gcenx/macOS_Wine_builds). Each keeps its own licence
  (FreeType: FTL or GPL 2; GnuTLS, nettle, libtasn1, libunistring, libidn2, libintl, libiconv: LGPL;
  GMP: LGPL 3 or GPL 2; SDL2, zlib: zlib; MoltenVK: Apache 2.0; others: see their projects).
$(find "$libs" -maxdepth 1 -name '*.dylib' -exec basename {} \; | sort | sed 's/^/  /')
- dxmt/: DXMT ${DXMT_VERSION} by Feifan He for CodeWeavers, ${DXMT_URL}, LGPL 2.1 or later.
- bin/cabextract: built from the cabextract sources in the CrossOver archive, GPL 3 or later.
- share/wine/mono/: Wine Mono ${WINE_MONO_VERSION}, unchanged from ${WINE_MONO_URL}; LGPL, MIT X11 and others,
  see LICENSES/wine-mono/COPYING; sources: https://github.com/wine-mono/wine-mono/releases/tag/wine-mono-${WINE_MONO_VERSION}
NOTICE

tar -C work -cf - wine | xz -T0 -6 > "out/${NAME}.tar.xz"
( cd out && shasum -a 256 "${NAME}.tar.xz" > "${NAME}.tar.xz.sha256" )
cat "out/${NAME}.tar.xz.sha256"
ls -l out
