#!/bin/bash
# 构建 .app 并封装成 DMG（拖拽安装式）
set -e
cd "$(dirname "$0")"
APP="MiniCalendar.app"
# 先编译打包（复用 build.sh 的前半段逻辑，独立执行）
rm -rf "$APP" dmg_staging MiniCalendar.dmg
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>MiniCalendar</string>
  <key>CFBundleIdentifier</key><string>com.allen.menubarcalendar</string>
  <key>CFBundleExecutable</key><string>MiniCalendar</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSCalendarsFullAccessUsageDescription</key><string>读取系统日历，在菜单栏日历中显示当天日程</string>
  <key>NSLocationUsageDescription</key><string>定位所在城市，显示当地天气</string>
  <key>NSCalendarsUsageDescription</key><string>读取系统日历，在菜单栏日历中显示当天日程</string>
</dict>
</plist>
PLIST
bash make_icon.sh && iconutil -c icns AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns" && rm -rf AppIcon.iconset
swiftc -O -framework AppKit -framework EventKit -framework CoreLocation main.swift -o "$APP/Contents/MacOS/MiniCalendar"
codesign --force --deep --sign - "$APP" >/dev/null 2>&1 || true
mkdir dmg_staging
cp -R "$APP" dmg_staging/
ln -s /Applications dmg_staging/Applications
hdiutil create -volname "MiniCalendar" -srcfolder dmg_staging -ov -format UDZO MiniCalendar.dmg
rm -rf dmg_staging
echo "已生成 MiniCalendar.dmg，双击打开后把 App 拖到 Applications 即可。"
