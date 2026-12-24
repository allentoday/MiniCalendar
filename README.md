# MiniCalendar

A tiny, native macOS menu bar calendar. One Swift file, no third-party dependencies, ~10-20 MB resident memory.

![MiniCalendar](screenshot.png)

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue) ![Swift](https://img.shields.io/badge/Swift-AppKit-orange) ![License](https://img.shields.io/badge/license-MIT-green)

> **Note:** MiniCalendar is designed primarily for users in China. The lunar calendar, solar terms, statutory holiday data (2026-2027), and make-up workday markers follow mainland China conventions, and the weather fallback city is Nanjing. Weather data itself works worldwide via Open-Meteo and follows your current location, but the calendar annotations will be most meaningful in China. The UI is in Chinese.

## Features

- **In your menu bar, out of your way** — the date, always visible; the full calendar, one click away
- **Crafted for China** — lunar calendar, solar terms, festivals, and statutory holidays with make-up workdays, elegantly annotated
- **Circled by hand** — days that hold your events are marked with a hand-drawn circle, so a busy month reads at a glance
- **Weather, quietly present** — local conditions and the day's temperature range, right beside your schedule
- **In sync with your Mac** — reads and writes your system calendars directly; add, edit, or remove events without leaving the popover
- **A week in view** — the next seven days follow your selection, with ongoing events pinned where you'll see them
- **Featherweight** — a single native Swift file, zero dependencies, 10-20 MB of memory

## 功能

- **常驻菜单栏，不打扰** — 日期一眼可见，完整日历一点即开
- **为中国而作** — 农历、节气、传统节日、法定节假日与调休，标注得体克制
- **手写圈标注** — 有日程的日子以手绘圆圈标记，忙闲一目了然
- **天气相伴** — 当地天气与全天温度区间，与日程并排呈现
- **与系统日历同步** — 直接读写 macOS 日历，弹窗内即可增删改日程
- **一周尽览** — 未来七天随选中日期联动，跨期日程置顶提醒
- **极致轻量** — 原生 Swift 单文件，零依赖，常驻内存仅 10–20 MB

## Build & Install

Requires macOS 13+ and Xcode Command Line Tools.

```bash
bash make_dmg.sh   # builds MiniCalendar.app and packages MiniCalendar.dmg
open MiniCalendar.dmg
```

Drag the app to Applications. The build is ad-hoc signed, so on first launch right-click the app and choose **Open**.

## How it works

Everything lives in a single `main.swift` (~1,000 lines) using AppKit with custom drawing — no SwiftUI, no dependencies. Lunar dates come from the system Chinese calendar; solar terms use the standard approximate formula (accurate to the day). Statutory holiday data for 2026-2027 is embedded.

## License

MIT

## Disclaimer

This software is provided "as is", without warranty of any kind, express or implied, including but not limited to the warranties of merchantability, fitness for a particular purpose, and noninfringement. In no event shall the authors or copyright holders be liable for any claim, damages, or other liability arising from the use of this software.

Calendar data (lunar dates, solar terms, statutory holidays, and make-up workdays) is provided for reference only and may contain errors or become outdated; always verify against official announcements before relying on it for work, travel, or legal purposes. Weather data comes from the third-party Open-Meteo service and its accuracy is not guaranteed. This project is not affiliated with Apple Inc. macOS is a trademark of Apple Inc.
