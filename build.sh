#!/bin/bash
# 一键构建并安装 MiniCalendar.app 到 /Applications
set -e
cd "$(dirname "$0")"
APP="MiniCalendar.app"
rm -rf "$APP"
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
  <key>LSMinimumSystemVersion</key><string>14.0</string>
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
rm -rf /Applications/MiniCalendar.app
cp -R "$APP" /Applications/
open /Applications/MiniCalendar.app
echo "已安装并启动。菜单栏右上角应出现日期+天气，点击弹出日历。"
echo "开机自启：系统设置 → 通用 → 登录项 → 添加 MiniCalendar"
