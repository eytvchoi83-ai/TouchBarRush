#!/bin/zsh
# TouchBarRush.app 빌드 스크립트
set -e
cd "$(dirname "$0")"

swift build -c release

APP=TouchBarRush.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp .build/release/TouchBarRush "$APP/Contents/MacOS/"
cp Resources/*.txt "$APP/Contents/Resources/"
if [ -d Resources/Sounds ]; then
    cp -R Resources/Sounds "$APP/Contents/Resources/"
fi

cat > "$APP/Contents/Info.plist" <<'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
    <key>CFBundleIdentifier</key><string>com.rainy.touchbarrush</string>
    <key>CFBundleName</key><string>TouchBarRush</string>
    <key>CFBundleDisplayName</key><string>터치바 타자게임</string>
    <key>CFBundleExecutable</key><string>TouchBarRush</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
    <key>NSHighResolutionCapable</key><true/>
</dict></plist>
EOF

IDENTITY=$(security find-identity -v -p codesigning | grep -q "D2RMM Dev" && echo "D2RMM Dev" || echo "-")
codesign --force --deep --sign "$IDENTITY" "$APP"
echo "OK: $(pwd)/$APP"
