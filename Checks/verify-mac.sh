#!/bin/bash
# Run from the project folder using bash Checks/verify-mac.sh
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d -t VocalVision)
echo "Build and logs: $work"
xcodebuild -version
xcodebuild -list -project VocalVision.xcodeproj
xcrun --sdk macosx clang -O2 -c SayLume/LabDSP.c -o "$work/LabDSP.o"
xcrun --sdk macosx clang -O2 -c SayLume/MapFusion.c -o "$work/MapFusion.o"
xcrun --sdk macosx swiftc -swift-version 5 -import-objc-header SayLume/LabDSP.h \
  SayLume/LabAnalysis.swift SayLume/LabAlignment.swift SayLume/PracticeCoach.swift \
  SayLume/VoiceFeatures.swift SayLume/FeatureFusion.swift SayLume/UnifiedPronunciationMap.swift \
  SayLume/UnifiedMapGenerator.swift SayLume/FeedbackEngine.swift SayLume/Models.swift \
  SayLume/LabTarget.swift SayLume/AudioAnalysisEngine.swift Checks/main.swift \
  "$work/LabDSP.o" "$work/MapFusion.o" -o "$work/VoiceCheck"
"$work/VoiceCheck"
xcodebuild -project VocalVision.xcodeproj -scheme VocalVision -configuration Debug \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -derivedDataPath "$work/DerivedData" CODE_SIGNING_ALLOWED=NO build 2>&1 | tee "$work/build.log"
app="$work/DerivedData/Build/Products/Debug-iphonesimulator/VocalVision.app"
exe=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Info.plist")
test -n "$exe"
test -x "$app/$exe"
plutil -lint "$app/PrivacyInfo.xcprivacy"
for src in SayLume/Resources/References/*; do
  cmp "$src" "$app/$(basename "$src")"
done
echo 'PASS — Swift checks, simulator build, executable, privacy manifest and bundled references.'
