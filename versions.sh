# What goes into the engine archive. Every download is pinned by its SHA-256.
CROSS_OVER_VERSION=26.3.0
# GabLeRoux/macos-crossover-wine-cloud-builder (MIT), the commit of its last green build on 2026-12-26
BUILDER_SHA=a2d20a8610f91565cb8ed4ad4cb07503426e164a
# WineHQ's own macOS package: its FreeType, GnuTLS, SDL2, MoltenVK… libraries go into the archive unchanged
WINEHQ_URL=https://github.com/Gcenx/macOS_Wine_builds/releases/download/11.0_1/wine-stable-11.0_1-macos-x64.tar.xz
WINEHQ_SHA256=b50dc50ec7f41d58b115a6b685d4d1315ba3c797bd3aa0f49213f2703cb82388
# DXMT: Direct3D 10 and 11 on Metal
DXMT_VERSION=0.81
DXMT_URL=https://github.com/3Shain/dxmt/releases/download/v0.81/dxmt-v0.81.tar.gz
DXMT_SHA256=476e59eccd974c3dc74510ea8a9d8d923684414ff1a67c3c76d919cc05eccbe3
# raise for a new archive of the same versions: a published release is never replaced
BUILD=1
NAME="rivermill-wine-cx${CROSS_OVER_VERSION}-dxmt${DXMT_VERSION}-${BUILD}"
