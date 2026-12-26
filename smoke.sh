#!/bin/bash
# Checks an engine archive before it is published: nothing links into Homebrew or MacPorts, every library Wine
# loads by name is in the archive or in macOS, Wine makes a drive C: and runs 64- and 32-bit programs without
# Homebrew's libraries, cabextract runs, and winemac exports the table DXMT needs.
set -euo pipefail
archive=$1
t=$(mktemp -d)
tar -xJf "$archive" -C "$t"
W="$t/wine"

echo "== links"
python3 - "$W" <<'PY'
import os, subprocess, sys
w = sys.argv[1]
bad = []
for top in ("bin", "lib"):
    for d, _, files in os.walk(os.path.join(w, top)):
        for f in files:
            p = os.path.join(d, f)
            if f.endswith((".dll", ".exe")) or os.path.islink(p):
                continue
            r = subprocess.run(["otool", "-L", p], capture_output=True, text=True)
            if r.returncode or "is not an object file" in r.stdout:
                continue
            ident = subprocess.run(["otool", "-D", p], capture_output=True, text=True).stdout.split("\n")[1:2]
            for line in r.stdout.split("\n")[1:]:
                dep = line.strip().split(" (")[0]
                # a library's own install name is not a link (MacPorts left /opt/local/… in SDL2's)
                if dep and dep not in ident and dep.startswith(("/usr/local/", "/opt/homebrew/", "/opt/local/")):
                    bad.append(f"{os.path.relpath(p, w)} -> {dep}")
if bad:
    sys.exit("links outside the archive and macOS:\n" + "\n".join(sorted(set(bad))[:30]))
print("no links outside the archive and macOS")
PY

echo "== libraries Wine loads by name"
python3 - "$W" <<'PY'
import ctypes, glob, os, re, sys
w = sys.argv[1]
names = set()
for so in glob.glob(f"{w}/lib/wine/x86_64-unix/*.so"):
    data = open(so, "rb").read()
    names.update(m.decode() for m in re.findall(rb"(lib[A-Za-z0-9_.+-]+\.dylib)\x00", data))
    # a full path to a build machine's library is never there on a user's Mac
    for m in re.findall(rb"((?:/usr/local|/opt/homebrew|/opt/local)/[^\x00]*\.dylib)\x00", data):
        sys.exit(f"{os.path.basename(so)} loads {m.decode()}")
missing = []
for n in sorted(names):
    if os.path.exists(f"{w}/lib/{n}"):
        continue
    try:
        ctypes.CDLL(f"/usr/lib/{n}")
    except OSError:
        missing.append(n)
print("loaded by name:", " ".join(sorted(names)))
# without these, games have no text, no HTTPS, no controllers
essential = [n for n in missing if re.match(r"lib(freetype|gnutls|SDL2|MoltenVK)", n)]
if missing:
    print("not in the archive nor in macOS:", " ".join(missing))
if essential:
    sys.exit("essential libraries missing: " + " ".join(essential))
PY

echo "== Wine without Homebrew"
# GitHub's Intel runners have a paravirtualized GPU (Metal 2) on which MoltenVK aborts while Wine lists the GPUs:
# WineHQ's own 11.0 build hangs there the same way (diagnosed 2026-12-27, runs 51998161389 and after). There Wine is
# checked without Vulkan; on a real Mac with it. MoltenVK itself is still required above.
if system_profiler SPDisplaysDataType 2>/dev/null | grep -q 'Paravirtualized'; then
  echo "paravirtualized GPU: booting without MoltenVK"
  mv "$W/lib/libMoltenVK.dylib" "$t/"
fi
export DYLD_FALLBACK_LIBRARY_PATH=/usr/lib
# MoltenVK lists every Vulkan extension at info level, which buries Wine's own errors
export WINEPREFIX="$t/prefix" WINEDLLOVERRIDES="mscoree,mshtml=" WINEDEBUG=err+all MVK_CONFIG_LOG_LEVEL=1
"$W/bin/wine" --version
"$W/bin/wine" wineboot --init > "$t/boot.log" 2>&1 || { tail -40 "$t/boot.log"; exit 1; }
"$W/bin/wineserver" -w
if grep -iE 'freetype|gnutls|cannot find' "$t/boot.log"; then echo "a library is missing"; exit 1; fi
[ -d "$WINEPREFIX/drive_c/windows/syswow64" ] || { echo "no drive C:"; exit 1; }
for exe in 'C:\windows\system32\hostname.exe' 'C:\windows\syswow64\hostname.exe'; do
  out=$("$W/bin/wine" "$exe" 2>/dev/null | tr -d '\r')
  [ -n "$out" ] || { echo "$exe printed nothing"; exit 1; }
  echo "$exe: $out"
done
"$W/bin/wineserver" -k || true

echo "== cabextract and DXMT"
"$W/bin/cabextract" --version
for f in x86_64-windows/d3d11.dll x86_64-windows/dxgi.dll x86_64-windows/winemetal.dll i386-windows/d3d11.dll i386-windows/winemetal.dll x86_64-unix/winemetal.so; do
  [ -f "$W/dxmt/$f" ] || { echo "dxmt/$f is missing"; exit 1; }
done
nm -gU "$W/lib/wine/x86_64-unix/winemac.so" | grep -q 'macdrv_functions' || { echo "winemac.so does not export macdrv_functions: DXMT cannot work"; exit 1; }
du -sh "$W"
echo "all checks passed"
