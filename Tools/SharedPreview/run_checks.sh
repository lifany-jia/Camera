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
# 变换后擦除：屏幕坐标经逆变换记录的笔迹，在旋转缩放后的线稿上仍落在屏幕笔迹范围内，并随线稿一起变换；共享画面一致。
GUIDE="例子/淡奶油色女孩姿态线稿.png"
REF="例子/淡奶油色女孩.jpg"
if [ -f "$GUIDE" ] && [ -f "$REF" ]; then
  xcrun swiftc -O -o "$OUT/erasecheck" Tools/EraseCheck/main.swift Tools/SharedPreview/Frames.swift \
    Tools/SharedPreview/Geometry.swift Camera/GuideOverlay.swift Camera/ReferenceGuide.swift \
    Camera/GuideV3.swift Camera/GuideV3Kernels.c
  "$OUT/erasecheck" "$GUIDE" "$REF" "$OUT/erase-verify.png"
else
  echo "跳过变换后擦除检查：找不到 $GUIDE"
fi
