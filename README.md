# MiniCalendar

A tiny, native macOS menu bar calendar. One Swift file, no third-party dependencies, ~10-20 MB resident memory.

![Platform](https://img.shields.io/badge/platform-macOS%2013%2B-blue) ![Swift](https://img.shields.io/badge/Swift-AppKit-orange) ![License](https://img.shields.io/badge/license-MIT-green)

> **Note:** MiniCalendar is designed primarily for users in China. The lunar calendar, solar terms, statutory holiday data (2026-2027), and make-up workday markers follow mainland China conventions, and the weather fallback city is Nanjing. Weather data itself works worldwide via Open-Meteo and follows your current location, but the calendar annotations will be most meaningful in China. The UI is in Chinese.

## Features

- **Menu bar icon** showing today's date; click to open, click elsewhere to dismiss
- **Month view** with Chinese lunar calendar, solar terms, traditional festivals, and statutory holidays (2026-2027, including make-up workdays marked 休/班)
- **Hand-drawn circles** marking days that have your own events (public/subscribed calendars excluded, circle color follows the event's calendar)
- **Weather** for your current location via Open-Meteo (no API key), with a temperature range bar; falls back to Nanjing if location is unavailable
- **System calendar integration** (EventKit): two-way sync, add/edit/delete events, date-time ranges and all-day events
- **Next 7 days** panel that follows the selected date; multi-day events in progress are pinned on top
- **Per-calendar filters**: choose which calendars appear in the 7-day list and which get circled, picked live from your system calendars
- **Keyboard**: arrow keys move by day/week, `T` jumps to today, `Cmd+1/2` switch months
- **Hover tooltip** on the menu bar icon showing your next event
- **Launch at login** toggle in the right-click menu; light/dark appearance aware
- Reopens on today after being closed for more than 2 minutes; refreshes across midnight, wake, and time zone changes

## Build & Install

Requires macOS 13+ and Xcode Command Line Tools.

```bash
bash make_dmg.sh   # builds MiniCalendar.app and packages MiniCalendar.dmg
open MiniCalendar.dmg
```

Drag the app to Applications. The build is ad-hoc signed, so on first launch right-click the app and choose **Open**.

Note: `AppIcon.png` is not included in this repository snapshot; drop your own 1024x1024 PNG next to the scripts before building, or remove the icon step from the build scripts.

## How it works

Everything lives in a single `main.swift` (~1,000 lines) using AppKit with custom drawing — no SwiftUI, no dependencies. Lunar dates come from the system Chinese calendar; solar terms use the standard approximate formula (accurate to the day). Statutory holiday data for 2026-2027 is embedded.

## License

MIT

## Disclaimer

This software is provided "as is", without warranty of any kind, express or implied, including but not limited to the warranties of merchantability, fitness for a particular purpose, and noninfringement. In no event shall the authors or copyright holders be liable for any claim, damages, or other liability arising from the use of this software.

Calendar data (lunar dates, solar terms, statutory holidays, and make-up workdays) is provided for reference only and may contain errors or become outdated; always verify against official announcements before relying on it for work, travel, or legal purposes. Weather data comes from the third-party Open-Meteo service and its accuracy is not guaranteed. This project is not affiliated with Apple Inc. macOS is a trademark of Apple Inc.
