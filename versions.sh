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
# Wine Mono, the .NET Framework for Wine: the version Wine 11.0's mscoree.dll asks for (WINE_MONO_VERSION)
WINE_MONO_VERSION=10.4.1
WINE_MONO_URL=https://github.com/wine-mono/wine-mono/releases/download/wine-mono-10.4.1/wine-mono-10.4.1-x86.tar.xz
WINE_MONO_SHA256=a16606ef0724202e6a6848ece6e0cbba64d11e2f11aefe744af1d93c6d9f99bb
# raise for a new archive of the same versions: a published release is never replaced
BUILD=2
NAME="rivermill-wine-cx${CROSS_OVER_VERSION}-dxmt${DXMT_VERSION}-${BUILD}"
