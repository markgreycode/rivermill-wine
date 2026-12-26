# rivermill-wine

The Wine that [Rivermill](https://www.rivermill.pro) for Mac downloads to run Windows games and programs.
Rivermill downloads one release of this repository, checks its SHA-256, and gives every game its own drive C:.

One archive, one `wine/` folder:

| Part | Where it comes from | Licence |
| --- | --- | --- |
| Wine (`bin`, `lib`, `share`) | Built here from CodeWeavers' [CrossOver sources](https://www.codeweavers.com/crossover/source) with the scripts of [GabLeRoux/macos-crossover-wine-cloud-builder](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder) | LGPL 2.1+ |
| `lib/*.dylib` (FreeType, GnuTLS, SDL2, MoltenVK…) | Unchanged from [WineHQ's macOS package](https://github.com/Gcenx/macOS_Wine_builds) | their own, listed in `wine/LICENSES/NOTICE` |
| `dxmt/` (Direct3D 10/11 on Metal) | Unchanged from [DXMT](https://github.com/3Shain/dxmt) releases | LGPL 2.1+ |
| `bin/cabextract` | Built here from the cabextract sources in the CrossOver archive | GPL 3+ |

All versions and their SHA-256 are in [`versions.sh`](versions.sh). This is **not CrossOver**: it holds none of the
CrossOver application, and CodeWeavers does not make, endorse or support it. CrossOver is a trademark of
CodeWeavers, Inc. It holds no Apple D3DMetal either.

## How it is made

[`.github/workflows/build.yml`](.github/workflows/build.yml) runs on a GitHub Intel macOS runner (about two hours):
the builder at its pinned commit builds Wine, [`package.sh`](package.sh) assembles the archive,
[`smoke.sh`](smoke.sh) checks it, and a run started with "publish" makes the release. A release is never replaced;
a new archive of the same versions gets the next `BUILD` number.

Wine is built for Intel: on Apple silicon it runs through Rosetta 2. DXMT needs macOS 14 or later.

The scripts in this repository are under the [MIT licence](LICENSE).
