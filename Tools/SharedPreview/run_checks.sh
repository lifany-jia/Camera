#!/bin/sh
# 双机共享的离线自测：画幅裁切、帧编解码（CheckGeometry）和 macOS 本机 MultipeerConnectivity 回环（LoopbackCheck）。
# 用法：sh Tools/SharedPreview/run_checks.sh
set -e
cd "$(dirname "$0")/../.."
OUT="${TMPDIR:-/tmp}/camera-shared-checks"
mkdir -p "$OUT/loop"
xcrun swiftc Tools/SharedPreview/Geometry.swift Tools/SharedPreview/CheckGeometry.swift -o "$OUT/check-geometry"
"$OUT/check-geometry"
cp Tools/SharedPreview/LoopbackCheck.swift "$OUT/loop/main.swift"
xcrun swiftc -O -o "$OUT/loopback" Tools/SharedPreview/Share.swift Tools/SharedPreview/Frames.swift \
  Tools/SharedPreview/Geometry.swift Camera/GuideOverlay.swift Camera/ReferenceGuide.swift \
  Camera/GuideV3.swift Camera/GuideV3Kernels.c "$OUT/loop/main.swift"
"$OUT/loopback" 2>&1 | grep -v '^\[MC'
