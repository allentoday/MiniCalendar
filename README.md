# MiniCalendar

A tiny, native macOS menu bar calendar. One Swift file, no third-party dependencies, ~10-20 MB resident memory.

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue) ![Swift](https://img.shields.io/badge/Swift-AppKit-orange) ![License](https://img.shields.io/badge/license-MIT-green)

> **Note:** MiniCalendar is designed primarily for users in China. The lunar calendar, solar terms, statutory holiday data (2026-2027), and make-up workday markers follow mainland China conventions, and the weather fallback city is Nanjing. Weather data itself works worldwide via Open-Meteo and follows your current location, but the calendar annotations will be most meaningful in China. The UI is in Chinese.

## Features

- **Always one click away** — today's date lives in your menu bar; click for the full calendar, click anywhere else to dismiss
- **Made for China** — lunar dates, solar terms, traditional festivals, and 2026-2027 statutory holidays with make-up workdays (休/班) clearly marked
- **Your days, circled by hand** — days with your own events get a hand-drawn circle in that calendar's color; public and subscribed calendars never clutter the view
- **Weather at a glance** — current conditions and a temperature range bar for wherever you are, powered by Open-Meteo with no API key
- **Your real calendar, in sync** — full EventKit integration: add, edit, and delete events with time ranges or all-day, right from the popover
- **The week ahead** — a next-7-days panel that follows whichever date you select, with ongoing multi-day events pinned on top
- **You choose what shows** — pick exactly which calendars appear in the week view and which ones get circled
- **Keyboard friendly** — arrows move by day or week, `T` for today, `Cmd+1/2` to flip months
- **Next event, on hover** — rest your cursor on the menu bar icon to see what's coming up
- **Set and forget** — optional launch at login, adapts to light and dark mode, reopens on today, and stays correct across midnight, wake, and time zone changes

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
