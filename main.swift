// MenuBarCalendar — 极简菜单栏日历
// 原生 AppKit + EventKit，单文件，无第三方依赖。
// 功能：月历（农历/节气/节日）、南京天气（Open-Meteo 免 Key）、系统日历日程。
import AppKit
import EventKit
import CoreLocation

// MARK: - 配置（改城市改这里）
var CITY_NAME = "南京"
var LAT = 32.06
var LON = 118.80

// MARK: - 农历 / 节气
let lunarCal = Calendar(identifier: .chinese)
let lunarMonths = ["正月","二月","三月","四月","五月","六月","七月","八月","九月","十月","冬月","腊月"]
let lunarDays = ["初一","初二","初三","初四","初五","初六","初七","初八","初九","初十",
                 "十一","十二","十三","十四","十五","十六","十七","十八","十九","二十",
                 "廿一","廿二","廿三","廿四","廿五","廿六","廿七","廿八","廿九","三十"]
let ganzhi = ["甲","乙","丙","丁","戊","己","庚","辛","壬","癸"]
let dizhi  = ["子","丑","寅","卯","辰","巳","午","未","申","酉","戌","亥"]
let zodiac = ["鼠","牛","虎","兔","龙","蛇","马","羊","猴","鸡","狗","猪"]

func lunarText(_ date: Date) -> (month: String, day: String, yearName: String) {
    let c = lunarCal.dateComponents([.year, .month, .day], from: date)
    let m = (c.month ?? 1) - 1
    let d = (c.day ?? 1) - 1
    // 中国历 year 为干支纪年序号（1=甲子），取模映射
    let idx = ((c.year ?? 1) - 1) % 60
    let yearName = "\(ganzhi[idx % 10])\(dizhi[idx % 12])【\(zodiac[idx % 12])年】"
    let monthName = (c.isLeapMonth == true ? "闰" : "") + lunarMonths[max(0, min(11, m))]
    return (monthName, lunarDays[max(0, min(29, d))], yearName)
}

// 节气：寿星公式近似（21世纪），精度到日足够日历标注
let termNames = ["小寒","大寒","立春","雨水","惊蛰","春分","清明","谷雨","立夏","小满","芒种","夏至",
                 "小暑","大暑","立秋","处暑","白露","秋分","寒露","霜降","立冬","小雪","大雪","冬至"]
let termC: [Double] = [5.4055,20.12,3.87,18.73,5.63,20.646,4.81,20.1,5.52,21.04,5.678,21.37,
                       7.108,22.83,7.5,23.13,7.646,23.042,8.318,23.438,7.438,22.36,7.18,21.94]
func solarTerm(_ date: Date, cal: Calendar) -> String? {
    let c = cal.dateComponents([.year, .month, .day], from: date)
    guard let y = c.year, let m = c.month, let d = c.day else { return nil }
    for i in 0..<2 {
        let idx = (m - 1) * 2 + i
        let yy = Double(y % 100)
        var day = Int(yy * 0.2422 + termC[idx]) - Int((yy - 1) / 4)
        if idx == 1 && y == 2019 { day += 1 } // 大寒特例修正（历史年份）
        if day == d { return termNames[idx] }
    }
    return nil
}

let fixedFestivals: [String: String] = [
    "1-1":"元旦","2-14":"情人节","3-8":"妇女节","3-12":"植树节","4-1":"愚人节",
    "5-1":"劳动节","5-4":"青年节","6-1":"儿童节","7-1":"建党节","8-1":"建军节",
    "9-10":"教师节","10-1":"国庆节","12-25":"圣诞节"
]
let lunarFestivals: [String: String] = [
    "1-1":"春节","1-15":"元宵","5-5":"端午","7-7":"七夕","8-15":"中秋","9-9":"重阳","12-8":"腊八"
]

// MARK: - 天气
struct Weather { var temp: Double; var code: Int; var hi: Double; var lo: Double }
func weatherText(_ code: Int) -> String {
    switch code {
    case 0: return "晴"
    case 1, 2: return "多云"
    case 3: return "阴"
    case 45, 48: return "雾"
    case 51, 53, 55, 56, 57: return "毛毛雨"
    case 61, 63, 65, 66, 67, 80, 81, 82: return "雨"
    case 71, 73, 75, 77, 85, 86: return "雪"
    case 95, 96, 99: return "雷阵雨"
    default: return "—"
    }
}

// 日程分类色：关键词映射优先，否则标题哈希映射
func categoryColor(title: String, isAllDay: Bool) -> NSColor {
    let t = title.lowercased()
    if ["工作","拜访","会议","大赛","出差"].contains(where: { t.contains($0) }) && !t.contains("出差") { return .systemBlue }
    if ["出行","出差","车","mortgage"].contains(where: { t.contains($0) }) { return .systemTeal }
    if ["生活","家庭","房贷","house"].contains(where: { t.contains($0) }) { return .systemGreen }
    if ["医疗","医院","重要","续签"].contains(where: { t.contains($0) }) { return .systemRed }
    if isAllDay { return .systemOrange }
    let palette: [NSColor] = [.systemBlue, .systemTeal, .systemGreen, .systemOrange, .systemRed, .systemIndigo]
    var h = 0
    for u in title.unicodeScalars { h = (h &* 31 &+ Int(u.value)) & 0x7fffffff }
    return palette[h % palette.count]
}

// 浅/深成对色板（macOS 自带日历风格）
func dyn(_ light: (CGFloat,CGFloat,CGFloat), _ dark: (CGFloat,CGFloat,CGFloat)) -> NSColor {
    NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let c = isDark ? dark : light
        return NSColor(calibratedRed: c.0, green: c.1, blue: c.2, alpha: 1)
    }
}
let windowBg = dyn((1,1,1), (0.11,0.11,0.12))
let panelBg  = dyn((0.96,0.96,0.97), (0.17,0.17,0.18))
let labelC   = dyn((0.11,0.11,0.12), (1,1,1))
let secondaryC = dyn((0.43,0.43,0.45), (0.60,0.60,0.62))
let tertiaryC  = dyn((0.68,0.68,0.70), (0.39,0.39,0.40))
let separatorC = dyn((0.90,0.90,0.92), (0.22,0.22,0.23))
let accentRed  = dyn((1,0.23,0.19), (1,0.27,0.23))

// 法定节假日放假区间与调休上班日（国务院办公厅通知：2026 国办发明电〔2025〕7号、2027 国办发明电〔2026〕10号）
let holidayRanges: [(String, String)] = [
    ("2026-1-1","2026-1-3"), ("2026-2-15","2026-2-23"), ("2026-4-4","2026-4-6"),
    ("2026-5-1","2026-5-5"), ("2026-6-19","2026-6-21"), ("2026-9-25","2026-9-27"),
    ("2026-10-1","2026-10-7"),
    ("2027-1-1","2027-1-3"), ("2027-2-5","2027-2-13"), ("2027-4-3","2027-4-5"),
    ("2027-5-1","2027-5-5"), ("2027-6-9","2027-6-9"), ("2027-9-15","2027-9-15"),
    ("2027-10-1","2027-10-7")
]
let workdaySet: Set<String> = ["2026-1-4","2026-2-14","2026-2-28","2026-5-9","2026-9-20","2026-10-10",
                               "2027-1-31","2027-2-14","2027-5-8","2027-9-26","2027-10-9"]
func dateKey(_ y: Int, _ m: Int, _ d: Int) -> Int { y * 10000 + m * 100 + d }
func parseKey(_ s: String) -> Int {
    let p = s.split(separator: "-").compactMap { Int($0) }
    return dateKey(p[0], p[1], p[2])
}
let holidaySet: Set<Int> = {
    var set = Set<Int>()
    for (a, b) in holidayRanges {
        var k = parseKey(a)
        while k <= parseKey(b) {
            set.insert(k)
            let y = k / 10000, m = (k / 100) % 100, d = k % 100
            let next = Calendar.current.date(byAdding: .day, value: 1,
                to: Calendar.current.date(from: DateComponents(year: y, month: m, day: d))!)!
            let c = Calendar.current.dateComponents([.year, .month, .day], from: next)
            k = dateKey(c.year!, c.month!, c.day!)
        }
    }
    return set
}()
let workdayKeySet: Set<Int> = Set(workdaySet.map { parseKey($0) })
func isHoliday(_ y: Int, _ m: Int, _ d: Int) -> Bool { holidaySet.contains(dateKey(y, m, d)) }
func inclusiveEndDate(for event: EKEvent, cal: Calendar) -> Date {
    let end = event.endDate ?? event.startDate ?? Date()
    if event.isAllDay, end > (event.startDate ?? end), cal.startOfDay(for: end) == end {
        return cal.date(byAdding: .day, value: -1, to: end)!
    }
    return end
}

// MARK: - 主视图
final class CalendarView: NSView {
    var displayMonth: Date = Date()          // 当前显示的月份（任意一天）
    var selected: Date = Date()
    var weather: Weather?
    var events: [EKEvent] = []
    var ongoingEvents: [EKEvent] = []
    var calendarAccessDenied = false
    var onSelect: ((Date) -> Void)?
    var onAddEvent: ((Date) -> Void)?
    var onEventClick: ((EKEvent) -> Void)?
    var eventRects: [(NSRect, EKEvent)] = []
    var eventsScroll: CGFloat = 0
    var dayDots: [String: NSColor] = [:]
    let cal: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone.current
        c.firstWeekday = 1 // 周日
        return c
    }()
    let headerH: CGFloat = 44
    let weekH: CGFloat = 22
    let sideW: CGFloat = 209

    override var isFlipped: Bool { true }

    func monthStart(_ d: Date) -> Date {
        cal.date(from: cal.dateComponents([.year, .month], from: d))!
    }
    func gridStart() -> Date {
        let first = monthStart(displayMonth)
        let wd = cal.component(.weekday, from: first) // 1=周日
        return cal.date(byAdding: .day, value: -(wd - 1), to: first)!
    }

    var hoverPoint: NSPoint?
    static let timeFmt: DateFormatter = { let f = DateFormatter(); f.dateFormat = "HH:mm"; return f }()
    static let dayFmt: DateFormatter = { let f = DateFormatter(); f.dateFormat = "M/d"; return f }()
    override var acceptsFirstResponder: Bool { true }
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        trackingAreas.forEach { removeTrackingArea($0) }
        addTrackingArea(NSTrackingArea(rect: bounds, options: [.mouseMoved, .mouseEnteredAndExited, .activeAlways], owner: self))
    }
    var lastHoverCell: Int = -1
    var lastHoverEvent: Int = -1
    override func mouseMoved(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        hoverPoint = p
        let cell = cellIndexAt(p)
        let ev = eventRects.firstIndex { $0.0.contains(p) } ?? -1
        if cell != lastHoverCell || ev != lastHoverEvent {
            lastHoverCell = cell; lastHoverEvent = ev; needsDisplay = true
        }
    }
    func cellIndexAt(_ p: NSPoint) -> Int {
        let gridW = bounds.width - sideW
        let cellW = (gridW - 32) / 7
        let cellH = (bounds.height - headerH - weekH - 8) / 6
        let col = Int((p.x - 16) / cellW), row = Int((p.y - headerH - weekH) / cellH)
        guard (0..<7).contains(col), (0..<6).contains(row) else { return -1 }
        return row * 7 + col
    }
    override func mouseExited(with event: NSEvent) { hoverPoint = nil; needsDisplay = true }
    override func keyDown(with event: NSEvent) {
        let chars = event.charactersIgnoringModifiers ?? ""
        if event.modifierFlags.contains(.command), chars == "1" { shiftMonth(-1); needsDisplay = true; return }
        if event.modifierFlags.contains(.command), chars == "2" { shiftMonth(1); needsDisplay = true; return }
        switch event.keyCode {
        case 123: selected = cal.date(byAdding: .day, value: -1, to: selected)!; displayMonth = selected; onSelect?(selected)
        case 124: selected = cal.date(byAdding: .day, value: 1, to: selected)!; displayMonth = selected; onSelect?(selected)
        case 126: selected = cal.date(byAdding: .day, value: -7, to: selected)!; displayMonth = selected; onSelect?(selected)
        case 125: selected = cal.date(byAdding: .day, value: 7, to: selected)!; displayMonth = selected; onSelect?(selected)
        default:
            if chars.lowercased() == "t" { selected = Date(); displayMonth = Date(); onSelect?(selected) }
            else { super.keyDown(with: event); return }
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let accent = accentRed
        windowBg.setFill(); bounds.fill()
        panelBg.setFill()
        NSRect(x: bounds.width - sideW, y: 0, width: sideW, height: bounds.height).fill()
        let gridW = bounds.width - sideW
        let pad: CGFloat = 16
        let cellW = (gridW - pad * 2) / 7
        let cellH = (bounds.height - headerH - weekH - 8) / 6
        let today = cal.startOfDay(for: Date())
        let mc = cal.dateComponents([.year, .month], from: displayMonth)

        // 左右竖分隔线
        separatorC.setFill()
        NSRect(x: gridW, y: 12, width: 1, height: bounds.height - 24).fill()

        // 顶部栏：2026年12月 + 年份菜单 + chevron + 今天
        drawText("\(mc.month!)月", x: pad, y: 10, size: 20, bold: true, color: labelC)
        drawText("\(mc.year!) ⌄", x: pad + 62, y: 17, size: 12, bold: false, color: secondaryC)
        drawCentered("‹", cx: pad + 128, y: 10, size: 18, color: secondaryC)
        drawCentered("›", cx: pad + 152, y: 10, size: 18, color: secondaryC)
        drawText("今天", x: gridW - 40, y: 15, size: 13, bold: false, color: accent)

        // 星期行
        let weeks = ["周日","周一","周二","周三","周四","周五","周六"]
        for i in 0..<7 {
            drawCentered(weeks[i], cx: pad + cellW * CGFloat(i) + cellW / 2, y: headerH + 2,
                         size: 11, color: secondaryC)
        }

        // 日期格
        let start = gridStart()
        for i in 0..<42 {
            let date = cal.date(byAdding: .day, value: i, to: start)!
            let dc = cal.dateComponents([.year, .month, .day, .weekday], from: date)
            let inMonth = dc.month == mc.month
            let col = CGFloat(i % 7), row = CGFloat(i / 7)
            let x = pad + col * cellW, y = headerH + weekH + row * cellH
            let isToday = cal.isDate(date, inSameDayAs: today)
            let isSel = cal.isDate(date, inSameDayAs: selected)
            let cellRect = NSRect(x: x, y: y, width: cellW, height: cellH)
            if let hp = hoverPoint, cellRect.contains(hp), !isSel {
                NSColor.quaternaryLabelColor.withAlphaComponent(0.35).setFill()
                NSBezierPath(roundedRect: NSRect(x: x + 2, y: y + 2, width: cellW - 4, height: cellH - 4),
                             xRadius: 5, yRadius: 5).fill()
            }
            if isSel {
                (isToday ? accent : separatorC).setFill()
                NSBezierPath(roundedRect: NSRect(x: x + cellW / 2 - 15, y: y + 2, width: 30, height: 30),
                             xRadius: 5, yRadius: 5).fill()
            } else if isToday {
                accent.setStroke()
                let ring = NSBezierPath(roundedRect: NSRect(x: x + cellW / 2 - 15, y: y + 2, width: 30, height: 30),
                                        xRadius: 5, yRadius: 5)
                ring.lineWidth = 1.5; ring.stroke()
            }
            var dayColor: NSColor = labelC
            if dc.weekday == 1 || dc.weekday == 7 { dayColor = accentRed.withAlphaComponent(0.85) }
            if isHoliday(dc.year!, dc.month!, dc.day!) { dayColor = accentRed.withAlphaComponent(0.9) }
            if workdayKeySet.contains(dateKey(dc.year!, dc.month!, dc.day!)) { dayColor = labelC }
            if !inMonth { dayColor = NSColor.labelColor.withAlphaComponent(0.25) }
            if isSel { dayColor = isToday ? .white : labelC }
            if isToday && !isSel { dayColor = accent }
            drawCentered("\(dc.day!)", cx: x + cellW / 2, y: y + 7, size: 15, bold: true, color: dayColor)

            let lt = lunarText(date)
            var sub = lt.day == "初一" ? lt.month : lt.day
            var subColor: NSColor = secondaryC
            if dc.weekday == 1 || dc.weekday == 7 { subColor = accentRed.withAlphaComponent(0.5) }
            if let t = solarTerm(date, cal: cal) { sub = t; subColor = secondaryC }
            let lc = lunarCal.dateComponents([.month, .day], from: date)
            if let f = lunarFestivals["\(lc.month!)-\(lc.day!)"] { sub = f; subColor = accentRed }
            if let f = fixedFestivals["\(dc.month!)-\(dc.day!)"] { sub = f; subColor = accentRed }
            if !inMonth { subColor = subColor.withAlphaComponent(0.3) }
            if isSel { subColor = isToday ? NSColor.white.withAlphaComponent(0.9) : secondaryC }
            drawCentered(sub, cx: x + cellW / 2, y: y + 34, size: 10, color: subColor)
            // 休/班角标
            let key = "\(dc.year!)-\(dc.month!)-\(dc.day!)"
            if inMonth && isHoliday(dc.year!, dc.month!, dc.day!) {
                accentRed.setFill()
                NSBezierPath(roundedRect: NSRect(x: x + cellW - 16, y: y + 2, width: 13, height: 13),
                             xRadius: 3, yRadius: 3).fill()
                drawCentered("休", cx: x + cellW - 9.5, y: y + 3, size: 9, color: .white)
            } else if inMonth && workdayKeySet.contains(dateKey(dc.year!, dc.month!, dc.day!)) {
                secondaryC.setFill()
                NSBezierPath(roundedRect: NSRect(x: x + cellW - 16, y: y + 2, width: 13, height: 13),
                             xRadius: 3, yRadius: 3).fill()
                drawCentered("班", cx: x + cellW - 9.5, y: y + 3, size: 9, color: .white)
            }
            // 有日程：手写圈标注日期数字
            if let dotColor = dayDots[key], inMonth {
                let cx = x + cellW / 2, cy = y + 17
                let seed = CGFloat((dc.day! * 37 + dc.month! * 13) % 10) / 10
                let rx: CGFloat = 18 + seed * 2, ry: CGFloat = 15 + seed
                let circleColor = isSel && isToday ? NSColor.white : dotColor
                // 毛笔圈：分段绘制，线宽由细到粗再收尾，不完全闭合
                let startA: CGFloat = .pi * (0.85 + seed * 0.2)
                let sweep: CGFloat = .pi * 1.92
                let steps = 48
                for i in 0..<steps {
                    let t0 = CGFloat(i) / CGFloat(steps), t1 = CGFloat(i + 1) / CGFloat(steps)
                    let a0 = startA + sweep * t0, a1 = startA + sweep * t1
                    let wob0 = 1 + 0.04 * sin(a0 * 3 + seed * 6)
                    let wob1 = 1 + 0.04 * sin(a1 * 3 + seed * 6)
                    let seg = NSBezierPath()
                    seg.move(to: NSPoint(x: cx + cos(a0) * rx * wob0, y: cy + sin(a0) * ry * wob0))
                    seg.line(to: NSPoint(x: cx + cos(a1) * rx * wob1, y: cy + sin(a1) * ry * wob1))
                    circleColor.withAlphaComponent(0.92).setStroke()
                    seg.lineWidth = 0.9 + 3.0 * sin(t0 * .pi)
                    seg.lineCapStyle = .round
                    seg.stroke()
                }
            }
        }

        // 右侧栏三区块
        let sx = gridW + pad
        let sw = sideW - pad * 2
        var yy: CGFloat = 14
        // 1. 日期区
        let sc = cal.dateComponents([.month, .day, .weekday], from: selected)
        let weekNames = ["星期日","星期一","星期二","星期三","星期四","星期五","星期六"]
        let lt = lunarText(selected)
        drawText("\(sc.day!)", x: sx, y: yy, size: 56, bold: true,
                 color: cal.isDate(selected, inSameDayAs: today) ? accent : labelC)
        drawText(weekNames[sc.weekday! - 1], x: sx + 78, y: yy + 14, size: 15, bold: false, color: labelC)
        drawText("\(lt.month)\(lt.day)", x: sx + 78, y: yy + 38, size: 12, bold: false, color: secondaryC)
        let badge = String(lt.yearName.prefix(2)) + "年"
        separatorC.setFill()
        NSBezierPath(roundedRect: NSRect(x: sx + 78, y: yy + 55, width: 52, height: 20), xRadius: 6, yRadius: 6).fill()
        drawCentered(badge, cx: sx + 104, y: yy + 58, size: 12, color: secondaryC)
        yy += 84
        // 2. 天气区
        drawText("\(CITY_NAME)天气", x: sx, y: yy, size: 11, bold: true, color: tertiaryC)
        yy += 18
        if let w = weather {
            let symbol: String
            switch w.code {
            case 0: symbol = "sun.max.fill"
            case 1, 2: symbol = "cloud.sun.fill"
            case 3: symbol = "cloud.fill"
            case 45, 48: symbol = "cloud.fog.fill"
            case 71, 73, 75, 77, 85, 86: symbol = "cloud.snow.fill"
            case 95, 96, 99: symbol = "cloud.bolt.rain.fill"
            default: symbol = "cloud.rain.fill"
            }
            if let img = NSImage(systemSymbolName: symbol, accessibilityDescription: nil) {
                img.draw(in: NSRect(x: sx, y: yy + 2, width: 26, height: 26))
            }
            let tempColor: NSColor = labelC
            drawText("\(Int(w.temp.rounded()))°", x: sx + 34, y: yy, size: 32, bold: true, color: tempColor)
            drawText(weatherText(w.code), x: sx + 96, y: yy + 2, size: 12, bold: false, color: secondaryC)
            drawText("\(Int(w.lo.rounded()))°~\(Int(w.hi.rounded()))°", x: sx + 96, y: yy + 18, size: 12, bold: false, color: tertiaryC)
            yy += 42
            // 温度条：青→橙渐变 + 当前温度圆点
            drawText("\(Int(w.lo.rounded()))°", x: sx, y: yy, size: 11, bold: false, color: tertiaryC)
            drawText("\(Int(w.hi.rounded()))°", x: sx + sw - 24, y: yy, size: 11, bold: false, color: tertiaryC)
            let barX = sx + 28, barW = sw - 56
            NSColor.quaternaryLabelColor.withAlphaComponent(0.4).setFill()
            NSBezierPath(roundedRect: NSRect(x: barX, y: yy + 4, width: barW, height: 4), xRadius: 2, yRadius: 2).fill()
            if let grad = NSGradient(starting: NSColor(calibratedRed: 0, green: 0.65, blue: 1, alpha: 1),
                                     ending: NSColor(calibratedRed: 1, green: 0.65, blue: 0, alpha: 1)) {
                grad.draw(in: NSRect(x: barX, y: yy + 4, width: barW, height: 4), angle: 0)
            }
            let ratio = w.hi > w.lo ? min(1, max(0, (w.temp - w.lo) / (w.hi - w.lo))) : 0.5
            NSColor.white.setFill()
            NSBezierPath(ovalIn: NSRect(x: barX + barW * CGFloat(ratio) - 4, y: yy + 2, width: 8, height: 8)).fill()
            secondaryC.setStroke()
            let tdot = NSBezierPath(ovalIn: NSRect(x: barX + barW * CGFloat(ratio) - 4, y: yy + 2, width: 8, height: 8))
            tdot.lineWidth = 1; tdot.stroke()
            yy += 18
            yy += 6
        }
        // 3. 日程区
        let selC = cal.dateComponents([.month, .day], from: selected)
        drawText("\(selC.month!)/\(selC.day!) 起 7 天", x: sx, y: yy, size: 11, bold: true, color: tertiaryC)
        drawText("\(events.count + ongoingEvents.count) 项", x: sx + sw - 52, y: yy, size: 11, bold: false, color: tertiaryC)
        yy += 20
        eventRects = []
        if events.isEmpty && ongoingEvents.isEmpty {
            if let img = NSImage(systemSymbolName: "checkmark.circle", accessibilityDescription: nil) {
                img.draw(in: NSRect(x: sx + sw / 2 - 11, y: yy + 8, width: 22, height: 22))
            }
            drawCentered(calendarAccessDenied ? "无日历权限，请在系统设置中授权" : "该时段没有日程", cx: sx + sw / 2, y: yy + 36, size: 12, color: tertiaryC)
        } else {
            NSGraphicsContext.saveGraphicsState()
            NSBezierPath(rect: NSRect(x: sx - 4, y: yy, width: sw + 8, height: bounds.height - yy - 8)).setClip()
            var ly = yy - eventsScroll
            let fmt = Self.timeFmt; fmt.timeZone = cal.timeZone
            let dfmt = Self.dayFmt; dfmt.timeZone = cal.timeZone
            var lastDay = ""
            for e in ongoingEvents {
                let rowRect = NSRect(x: sx - 4, y: ly - 2, width: sw + 8, height: 34)
                eventRects.append((rowRect, e))
                categoryColor(title: e.title ?? "", isAllDay: e.isAllDay).withAlphaComponent(0.85).setFill()
                NSBezierPath(roundedRect: NSRect(x: sx, y: ly + 2, width: 3, height: 28),
                             xRadius: 1.5, yRadius: 1.5).fill()
                var t = e.title ?? ""
                if t.count > 10 { t = String(t.prefix(10)) + "…" }
                drawText(t, x: sx + 8, y: ly, size: 13, bold: false, color: labelC)
                let ec = cal.dateComponents([.month, .day], from: inclusiveEndDate(for: e, cal: cal))
                drawText("持续中 · 至 \(ec.month!)月\(ec.day!)日", x: sx + 8, y: ly + 17, size: 11, bold: false, color: secondaryC)
                ly += 38
            }
            for e in events.prefix(20) {
                let dayKey = dfmt.string(from: e.startDate)
                if dayKey != lastDay {
                    lastDay = dayKey
                    let wd = weekNames[cal.component(.weekday, from: e.startDate) - 1]
                    drawText(dayKey, x: sx, y: ly, size: 11, bold: false, color: secondaryC)
                    let isWeekend = [1, 7].contains(cal.component(.weekday, from: e.startDate))
                    drawText("周" + String(wd.suffix(1)), x: sx + 42, y: ly, size: 11, bold: false,
                             color: isWeekend ? .systemRed : tertiaryC)
                    ly += 17
                }
                let rowRect = NSRect(x: sx - 4, y: ly - 2, width: sw + 8, height: 22)
                eventRects.append((rowRect, e))
                if let hp = hoverPoint, rowRect.contains(hp) {
                    NSColor.quaternaryLabelColor.withAlphaComponent(0.35).setFill()
                    NSBezierPath(roundedRect: rowRect, xRadius: 6, yRadius: 6).fill()
                }
                if cal.isDate(e.startDate, inSameDayAs: today) {
                    separatorC.withAlphaComponent(0.5).setFill()
                    NSBezierPath(roundedRect: rowRect, xRadius: 6, yRadius: 6).fill()
                }
                categoryColor(title: e.title ?? "", isAllDay: e.isAllDay).withAlphaComponent(0.85).setFill()
                NSBezierPath(roundedRect: NSRect(x: sx, y: ly + 2, width: 3, height: 16),
                             xRadius: 1.5, yRadius: 1.5).fill()
                let time = e.isAllDay ? "全天" : fmt.string(from: e.startDate)
                drawText(time, x: sx + 8, y: ly + 2, size: 11, bold: false, color: secondaryC)
                var title = e.title ?? ""
                if title.count > 10 { title = String(title.prefix(10)) + "…" }
                drawText(title, x: sx + 62, y: ly + 1, size: 13, bold: false, color: labelC)
                ly += 24
            }
            if events.count > 20 {
                drawText("另有 \(events.count - 20) 项未显示", x: sx, y: ly, size: 11, bold: false, color: tertiaryC)
            }
            NSGraphicsContext.restoreGraphicsState()
            // 底部渐隐（材质色近似：用窗口背景色渐变）
            let totalH = CGFloat(events.count) * 24 + 60
            if totalH - eventsScroll > bounds.height - yy {
                if let fade = NSGradient(starting: panelBg.withAlphaComponent(0),
                                         ending: panelBg.withAlphaComponent(0.9)) {
                    fade.draw(in: NSRect(x: sx - 4, y: bounds.height - 24, width: sw + 8, height: 24), angle: 90)
                }
            }
        }
    }

    func drawText(_ s: String, x: CGFloat, y: CGFloat, size: CGFloat, bold: Bool, color: NSColor) {
        let size = size * 0.94
        let font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        (s as NSString).draw(at: NSPoint(x: x, y: y),
                             withAttributes: [.font: font, .foregroundColor: color])
    }
    func drawCentered(_ s: String, cx: CGFloat, y: CGFloat, size: CGFloat, bold: Bool = false, color: NSColor) {
        let size = size * 0.94
        let font = bold ? NSFont.boldSystemFont(ofSize: size) : NSFont.systemFont(ofSize: size)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let w = (s as NSString).size(withAttributes: attrs).width
        (s as NSString).draw(at: NSPoint(x: cx - w / 2, y: y), withAttributes: attrs)
    }

    func shiftMonth(_ delta: Int) {
        let day = cal.component(.day, from: selected)
        displayMonth = cal.date(byAdding: .month, value: delta, to: monthStart(displayMonth))!
        let daysInMonth = cal.range(of: .day, in: .month, for: displayMonth)!.count
        selected = cal.date(byAdding: .day, value: min(day, daysInMonth) - 1, to: displayMonth)!
        displayMonth = selected
        onSelect?(selected)
    }
    @objc func pickYear(_ sender: NSMenuItem) {
        let day = cal.component(.day, from: selected)
        let month = cal.component(.month, from: displayMonth)
        var dc = DateComponents(); dc.year = sender.tag; dc.month = month; dc.day = 1
        let first = cal.date(from: dc)!
        let daysInMonth = cal.range(of: .day, in: .month, for: first)!.count
        selected = cal.date(byAdding: .day, value: min(day, daysInMonth) - 1, to: first)!
        displayMonth = selected
        onSelect?(selected)
        needsDisplay = true
    }

    override func scrollWheel(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        guard p.x > bounds.width - sideW else { return }
        let maxScroll = max(0, CGFloat(min(events.count, 20)) * 24 + 40 - 150)
        eventsScroll = min(maxScroll, max(0, eventsScroll - event.scrollingDeltaY))
        needsDisplay = true
    }

    override func rightMouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        let gridW = bounds.width - sideW
        let cellW = (gridW - 32) / 7
        let cellH = (bounds.height - headerH - weekH - 8) / 6
        guard p.x < gridW, p.y >= headerH + weekH else { return }
        let col = Int((p.x - 16) / cellW), row = Int((p.y - headerH - weekH) / cellH)
        guard (0..<7).contains(col), (0..<6).contains(row) else { return }
        selected = cal.date(byAdding: .day, value: row * 7 + col, to: gridStart())!
        displayMonth = selected
        onSelect?(selected)
        needsDisplay = true
    }

    override func mouseDown(with event: NSEvent) {
        let p = convert(event.locationInWindow, from: nil)
        for (rect, e) in eventRects where rect.contains(p) {
            if event.clickCount == 2 { onEventClick?(e) }
            return
        }
        let gridW = bounds.width - sideW
        if p.y < headerH && p.x < gridW {
            if p.x > 70 && p.x < 122 {
                // 年份胶囊：弹出年份选择菜单
                let menu = NSMenu()
                let curYear = cal.component(.year, from: displayMonth)
                for y in (curYear - 5)...(curYear + 5) {
                    let item = NSMenuItem(title: "\(y)", action: #selector(pickYear(_:)), keyEquivalent: "")
                    item.target = self; item.tag = y
                    if y == curYear { item.state = .on }
                    menu.addItem(item)
                }
                menu.popUp(positioning: nil, at: NSPoint(x: 70, y: headerH + 4), in: self)
            } else if p.x > 128 && p.x < 152 {
                shiftMonth(-1)
            } else if p.x >= 152 && p.x < 176 {
                shiftMonth(1)
            } else if p.x >= gridW - 50 {
                displayMonth = Date(); selected = Date(); onSelect?(selected)
            }
            needsDisplay = true; return
        }
        let cellW = (gridW - 32) / 7
        let cellH = (bounds.height - headerH - weekH - 8) / 6
        guard p.x < gridW, p.y >= headerH + weekH else { return }
        let col = Int((p.x - 16) / cellW), row = Int((p.y - headerH - weekH) / cellH)
        guard (0..<7).contains(col), (0..<6).contains(row) else { return }
        selected = cal.date(byAdding: .day, value: row * 7 + col, to: gridStart())!
        displayMonth = selected
        onSelect?(selected)
        needsDisplay = true
        if event.clickCount == 2 { onAddEvent?(selected) }
    }
}

// MARK: - App
final class AppDelegate: NSObject, NSApplicationDelegate, CLLocationManagerDelegate, NSPopoverDelegate {
    var statusItem: NSStatusItem!
    let popover = NSPopover()
    let view = CalendarView(frame: NSRect(x: 0, y: 0, width: 620, height: 384))
    let store = EKEventStore()
    let locManager = CLLocationManager()
    var timer: Timer?

    func applicationDidFinishLaunching(_ n: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.action = #selector(statusClicked)
        statusItem.button?.target = self
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])

        let vc = NSViewController(); vc.view = view
        popover.contentViewController = vc
        popover.behavior = .transient
        popover.delegate = self
        NotificationCenter.default.addObserver(self, selector: #selector(externalChange),
            name: .EKEventStoreChanged, object: store)
        NotificationCenter.default.addObserver(self, selector: #selector(externalChange),
            name: .NSCalendarDayChanged, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(externalChange),
            name: Notification.Name.NSSystemTimeZoneDidChange, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(externalChange),
            name: NSWorkspace.didWakeNotification, object: nil)
        view.onSelect = { [weak self] d in self?.loadEvents(for: d) }

        store.requestAccess(to: .event) { [weak self] _, _ in
            DispatchQueue.main.async { self?.loadEvents(for: Date()) }
        }
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            if self?.popover.isShown == true { self?.popover.performClose(nil) }
        }
        view.onAddEvent = { [weak self] d in self?.addEvent(on: d) }
        view.onEventClick = { [weak self] e in self?.showEventEditor(existing: e, defaultDate: e.startDate ?? Date()) }
        locManager.delegate = self
        locManager.desiredAccuracy = kCLLocationAccuracyKilometer
        locManager.requestWhenInUseAuthorization()
        locManager.startUpdatingLocation()
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 1800, repeats: true) { [weak self] _ in self?.refresh() }
    }

    @objc func statusClicked() {
        if NSApp.currentEvent?.type == .rightMouseUp {
            let menu = NSMenu()
            menu.addItem(NSMenuItem(title: "打开日历", action: #selector(toggle), keyEquivalent: ""))
            menu.addItem(NSMenuItem(title: "设置…", action: #selector(openSettings), keyEquivalent: ","))
            let loginItem = NSMenuItem(title: "开机自启", action: #selector(toggleLogin), keyEquivalent: "")
            loginItem.state = FileManager.default.fileExists(atPath: loginPlistPath) ? .on : .off
            menu.addItem(loginItem)
            menu.addItem(.separator())
            menu.addItem(NSMenuItem(title: "退出", action: #selector(quit), keyEquivalent: "q"))
            statusItem.menu = menu
            statusItem.button?.performClick(nil)
            statusItem.menu = nil
            return
        }
        toggle()
    }
    @objc func quit() { NSApp.terminate(nil) }

    var loginPlistPath: String {
        NSHomeDirectory() + "/Library/LaunchAgents/com.allen.minicalendar.plist"
    }
    @objc func toggleLogin() {
        let fm = FileManager.default
        if fm.fileExists(atPath: loginPlistPath) {
            try? fm.removeItem(atPath: loginPlistPath)
        } else {
            let appPath = Bundle.main.bundlePath
            let plist = """
            <?xml version="1.0" encoding="UTF-8"?>
            <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
            <plist version="1.0"><dict>
              <key>Label</key><string>com.allen.minicalendar</string>
              <key>ProgramArguments</key><array><string>\(appPath)/Contents/MacOS/MenuBarCalendar</string></array>
              <key>RunAtLoad</key><true/>
            </dict></plist>
            """
            try? fm.createDirectory(atPath: NSHomeDirectory() + "/Library/LaunchAgents",
                                    withIntermediateDirectories: true)
            try? plist.write(toFile: loginPlistPath, atomically: true, encoding: .utf8)
        }
    }

    var lastCloseTime: Date?
    func popoverDidClose(_ notification: Notification) { lastCloseTime = Date() }
    @objc func externalChange() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.loadEvents(for: self.view.selected)
            self.refresh()
            self.view.needsDisplay = true
        }
    }
    @objc func toggle() {
        if popover.isShown { popover.performClose(nil); return }
        let idleLong = lastCloseTime.map { Date().timeIntervalSince($0) > 120 } ?? true
        if idleLong {
            view.displayMonth = Date(); view.selected = Date()
            view.eventsScroll = 0
        }
        loadEvents(for: view.selected); view.needsDisplay = true
        if let btn = statusItem.button {
            popover.show(relativeTo: btn.bounds, of: btn, preferredEdge: .minY)
        }
    }

    func addEvent(on date: Date) { showEventEditor(existing: nil, defaultDate: date) }
    static func editorIcon(day: Int) -> NSImage {
        let size: CGFloat = 64
        let img = NSImage(size: NSSize(width: size, height: size))
        img.lockFocus()
        let m = size * 0.08
        let rect = NSRect(x: m, y: m, width: size - 2 * m, height: size - 2 * m)
        NSColor.white.setFill()
        NSBezierPath(roundedRect: rect, xRadius: size * 0.18, yRadius: size * 0.18).fill()
        NSColor(calibratedRed: 0.9, green: 0.18, blue: 0.14, alpha: 1).setFill()
        NSBezierPath(roundedRect: NSRect(x: m, y: size - m - size * 0.24, width: size - 2 * m, height: size * 0.24),
                     xRadius: size * 0.18, yRadius: size * 0.18).fill()
        NSRect(x: m, y: size - m - size * 0.24, width: size - 2 * m, height: size * 0.1).fill()
        let s = "\(day)" as NSString
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.boldSystemFont(ofSize: size * 0.42),
            .foregroundColor: NSColor(calibratedWhite: 0.12, alpha: 1)]
        let w = s.size(withAttributes: attrs).width
        s.draw(at: NSPoint(x: (size - w) / 2, y: size * 0.16), withAttributes: attrs)
        img.unlockFocus()
        return img
    }
    func showError(_ msg: String) {
        let a = NSAlert(); a.messageText = msg; a.addButton(withTitle: "好"); a.runModal()
    }

    // 添加/编辑日程：标题 + 起止日期时间段 + 全天
    func showEventEditor(existing: EKEvent?, defaultDate: Date) {
        popover.performClose(nil)
        NSApp.activate(ignoringOtherApps: true)
        let cal = view.cal
        let df = DateFormatter(); df.dateFormat = "yyyy-MM-dd"; df.timeZone = cal.timeZone
        let tf = DateFormatter(); tf.dateFormat = "HH:mm"; tf.timeZone = cal.timeZone
        let start0 = existing?.startDate ?? cal.date(byAdding: .hour, value: 9, to: cal.startOfDay(for: defaultDate))!
        let end0 = existing.map { inclusiveEndDate(for: $0, cal: cal) } ?? cal.date(byAdding: .hour, value: 1, to: start0)!

        let alert = NSAlert()
        alert.icon = Self.editorIcon(day: cal.component(.day, from: start0))
        alert.messageText = existing == nil ? "添加日程" : "编辑日程"
        alert.addButton(withTitle: "保存")
        alert.addButton(withTitle: "取消")
        if existing != nil { alert.addButton(withTitle: "删除日程") }
        func field(_ value: String, _ ph: String, x: CGFloat, y: CGFloat, w: CGFloat) -> NSTextField {
            let f = NSTextField(frame: NSRect(x: x, y: y, width: w, height: 24))
            f.stringValue = value; f.placeholderString = ph
            return f
        }
        func label(_ t: String, x: CGFloat, y: CGFloat) -> NSTextField {
            let l = NSTextField(labelWithString: t)
            l.frame = NSRect(x: x, y: y, width: 34, height: 20)
            l.font = NSFont.systemFont(ofSize: 12); l.textColor = secondaryC
            return l
        }
        let titleField = field(existing?.title ?? "", "日程标题", x: 0, y: 104, w: 300)
        let startDate = field(df.string(from: start0), "yyyy-MM-dd", x: 38, y: 70, w: 110)
        let startTime = field(tf.string(from: start0), "HH:mm", x: 156, y: 70, w: 70)
        let endDate = field(df.string(from: end0), "yyyy-MM-dd", x: 38, y: 38, w: 110)
        let endTime = field(tf.string(from: end0), "HH:mm", x: 156, y: 38, w: 70)
        let allDay = NSButton(checkboxWithTitle: "全天", target: nil, action: nil)
        allDay.frame = NSRect(x: 238, y: 40, width: 60, height: 20)
        allDay.state = (existing?.isAllDay == true) ? .on : .off
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 300, height: 132))
        [titleField, label("开始", x: 0, y: 72), startDate, startTime,
         label("结束", x: 0, y: 40), endDate, endTime, allDay].forEach { box.addSubview($0) }
        alert.accessoryView = box
        alert.window.initialFirstResponder = titleField
        let resp = alert.runModal()
        if resp == .alertThirdButtonReturn, let e = existing {
            if e.calendar?.allowsContentModifications == false {
                showError("该日程属于只读日历，无法删除。")
            } else {
                do { try store.remove(e, span: .thisEvent) }
                catch { showError("删除失败：\(error.localizedDescription)") }
            }
            loadEvents(for: view.selected)
            return
        }
        guard resp == .alertFirstButtonReturn,
              !titleField.stringValue.isEmpty else { return }

        let event = existing ?? EKEvent(eventStore: store)
        event.title = titleField.stringValue
        if event.calendar == nil { event.calendar = store.defaultCalendarForNewEvents }
        func parse(_ d: String, _ t: String) -> Date? {
            let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd HH:mm"; f.timeZone = cal.timeZone
            return f.date(from: "\(d) \(t)")
        }
        if existing != nil && event.calendar?.allowsContentModifications == false {
            showError("该日程属于只读日历，无法修改。")
            return
        }
        if allDay.state == .on {
            event.isAllDay = true
            let newStart = cal.startOfDay(for: df.date(from: startDate.stringValue) ?? defaultDate)
            var newEndDay = cal.startOfDay(for: df.date(from: endDate.stringValue) ?? newStart)
            if newEndDay < newStart { newEndDay = newStart }
            event.startDate = newStart
            event.endDate = cal.date(byAdding: .day, value: 1, to: newEndDay)!
        } else {
            event.isAllDay = false
            let newStart = parse(startDate.stringValue, startTime.stringValue) ?? start0
            var newEnd = parse(endDate.stringValue, endTime.stringValue)
                ?? cal.date(byAdding: .hour, value: 1, to: newStart)!
            if newEnd <= newStart {
                newEnd = cal.date(byAdding: .hour, value: 1, to: newStart)!
            }
            event.startDate = newStart
            event.endDate = newEnd
        }
        do { try store.save(event, span: .thisEvent) }
        catch { showError("保存失败：\(error.localizedDescription)") }
        loadEvents(for: view.selected)
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        manager.stopUpdatingLocation()
        LAT = loc.coordinate.latitude; LON = loc.coordinate.longitude
        CLGeocoder().reverseGeocodeLocation(loc) { [weak self] marks, _ in
            if let city = marks?.first?.locality ?? marks?.first?.administrativeArea {
                CITY_NAME = city.replacingOccurrences(of: "市", with: "")
            }
            self?.refresh()
        }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // 定位失败保留默认南京
    }

    // 点击日程：编辑 / 删除菜单
    func eventMenu(_ event: EKEvent) {
        let menu = NSMenu()
        let edit = NSMenuItem(title: "编辑「\(event.title ?? "")」", action: #selector(editEvent(_:)), keyEquivalent: "")
        edit.target = self; edit.representedObject = event
        let del = NSMenuItem(title: "删除", action: #selector(deleteEvent(_:)), keyEquivalent: "")
        del.target = self; del.representedObject = event
        menu.addItem(edit); menu.addItem(del)
        if let btn = statusItem.button {
            menu.popUp(positioning: nil, at: NSPoint(x: 0, y: btn.bounds.height + 290), in: btn)
        }
    }
    @objc func deleteEvent(_ sender: NSMenuItem) {
        guard let e = sender.representedObject as? EKEvent else { return }
        if e.calendar?.allowsContentModifications == false {
            showError("该日程属于只读日历，无法删除。")
        } else {
            do { try store.remove(e, span: .thisEvent) }
            catch { showError("删除失败：\(error.localizedDescription)") }
        }
        loadEvents(for: view.selected)
    }
    @objc func editEvent(_ sender: NSMenuItem) {
        guard let e = sender.representedObject as? EKEvent else { return }
        showEventEditor(existing: e, defaultDate: e.startDate)
    }

    var selectedCalendarIDs: Set<String>? {
        get {
            guard let arr = UserDefaults.standard.array(forKey: "selectedCalendars") as? [String] else { return nil }
            return Set(arr)
        }
        set { UserDefaults.standard.set(newValue.map { Array($0) }, forKey: "selectedCalendars") }
    }
    var circleCalendarIDs: Set<String>? {
        get {
            guard let arr = UserDefaults.standard.array(forKey: "circleCalendars") as? [String] else { return nil }
            return Set(arr)
        }
        set { UserDefaults.standard.set(newValue.map { Array($0) }, forKey: "circleCalendars") }
    }
    func circleCalendars() -> [EKCalendar] {
        let all = store.calendars(for: .event)
        if let ids = circleCalendarIDs {
            return all.filter { ids.contains($0.calendarIdentifier) }
        }
        return visibleCalendars()
    }
    func visibleCalendars() -> [EKCalendar] {
        let all = store.calendars(for: .event)
        if let ids = selectedCalendarIDs {
            return all.filter { ids.contains($0.calendarIdentifier) }
        }
        // 默认：个人日历（排除订阅/节假日类公共日历）
        return all.filter { cal in
            cal.type != .subscription && cal.type != .birthday
                && !["节气","节假日","农历"].contains(where: { cal.title.contains($0) })
        }
    }
    @objc func openSettings() {
        popover.performClose(nil)
        NSApp.activate(ignoringOtherApps: true)
        let all = store.calendars(for: .event)
        let visible = Set(visibleCalendars().map { $0.calendarIdentifier })
        let circled = Set(circleCalendars().map { $0.calendarIdentifier })
        let alert = NSAlert()
        alert.messageText = "设置"
        alert.addButton(withTitle: "保存")
        alert.addButton(withTitle: "取消")
        let rowH: CGFloat = 24
        let sectionH = rowH * CGFloat(all.count) + 26
        let box = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: sectionH * 2 + 8))
        func section(title: String, topY: CGFloat, checked: Set<String>) -> [(NSButton, EKCalendar)] {
            let label = NSTextField(labelWithString: title)
            label.frame = NSRect(x: 0, y: topY - 20, width: 320, height: 18)
            label.font = NSFont.boldSystemFont(ofSize: 12)
            label.textColor = secondaryC
            box.addSubview(label)
            var result: [(NSButton, EKCalendar)] = []
            for (i, cal) in all.enumerated() {
                let y = topY - 26 - rowH * CGFloat(i + 1)
                let dot = NSView(frame: NSRect(x: 2, y: y + 6, width: 12, height: 12))
                dot.wantsLayer = true
                dot.layer?.backgroundColor = (cal.color ?? .systemGray).cgColor
                dot.layer?.cornerRadius = 3
                box.addSubview(dot)
                let btn = NSButton(checkboxWithTitle: cal.title, target: nil, action: nil)
                btn.frame = NSRect(x: 22, y: y, width: 290, height: rowH)
                btn.state = checked.contains(cal.calendarIdentifier) ? .on : .off
                box.addSubview(btn)
                result.append((btn, cal))
            }
            return result
        }
        let listBoxes = section(title: "未来 7 天显示", topY: sectionH * 2 + 8, checked: visible)
        let circleBoxes = section(title: "日期手写圈标注", topY: sectionH, checked: circled)
        alert.accessoryView = box
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        selectedCalendarIDs = Set(listBoxes.filter { $0.0.state == .on }.map { $0.1.calendarIdentifier })
        circleCalendarIDs = Set(circleBoxes.filter { $0.0.state == .on }.map { $0.1.calendarIdentifier })
        loadEvents(for: Date())
    }

    func loadEvents(for date: Date) {
        let status = EKEventStore.authorizationStatus(for: .event)
        view.calendarAccessDenied = (status == .denied || status == .restricted)
        let cal = view.cal
        let start = cal.startOfDay(for: date)
        let end = cal.date(byAdding: .day, value: 7, to: start)!
        let visCals = visibleCalendars()
        if visCals.isEmpty {
            view.events = []; view.ongoingEvents = []
        } else {
            let pred = store.predicateForEvents(withStart: start, end: end, calendars: visCals)
            let allInWindow = store.events(matching: pred).filter { $0.startDate != nil }
            view.events = allInWindow.filter { ($0.startDate ?? .distantPast) >= start }
                .sorted { ($0.startDate ?? .distantPast) < ($1.startDate ?? .distantPast) }
            view.ongoingEvents = allInWindow.filter {
                    ($0.startDate ?? .distantFuture) < start && ($0.endDate ?? $0.startDate ?? .distantPast) > start }
                .sorted { ($0.endDate ?? .distantFuture) < ($1.endDate ?? .distantFuture) }
        }
        // 菜单栏悬停提示：下一项日程
        if let next = view.events.first(where: { ($0.startDate ?? .distantPast) >= Date() }) {
            let f = DateFormatter(); f.dateFormat = "M月d日 HH:mm"; f.timeZone = cal.timeZone
            statusItem.button?.toolTip = "下一项：\(next.title ?? "日程") · \(f.string(from: next.startDate ?? Date()))"
        } else {
            statusItem.button?.toolTip = "未来 7 天无日程"
        }
        // 当月日程圆点（首个日程分类色）
        let mStart = cal.date(from: cal.dateComponents([.year, .month], from: view.displayMonth))!
        let mEnd = cal.date(byAdding: .month, value: 1, to: mStart)!
        let circCals = circleCalendars()
        var dots: [String: NSColor] = [:]
        if !circCals.isEmpty {
            let mPred = store.predicateForEvents(withStart: mStart, end: mEnd, calendars: circCals)
            let monthEvents = store.events(matching: mPred).filter { $0.startDate != nil }
                .sorted { ($0.startDate ?? .distantPast) < ($1.startDate ?? .distantPast) }
            for e in monthEvents {
                guard let eStart = e.startDate else { continue }
                let c = cal.dateComponents([.year, .month, .day], from: eStart)
                let key = "\(c.year!)-\(c.month!)-\(c.day!)"
                if dots[key] == nil { dots[key] = e.calendar?.color ?? .systemGray }
            }
        }
        view.dayDots = dots
        view.needsDisplay = true
    }

    func refresh() {
        updateTitle(weather: view.weather)
        let urlStr = "https://api.open-meteo.com/v1/forecast?latitude=\(LAT)&longitude=\(LON)"
            + "&current=temperature_2m,weather_code&daily=temperature_2m_max,temperature_2m_min"
            + "&timezone=auto&forecast_days=1"
        guard let url = URL(string: urlStr) else { return }
        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard let self, let data,
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let cur = obj["current"] as? [String: Any],
                  let daily = obj["daily"] as? [String: Any],
                  let temp = cur["temperature_2m"] as? Double,
                  let code = cur["weather_code"] as? Int,
                  let his = daily["temperature_2m_max"] as? [Double],
                  let los = daily["temperature_2m_min"] as? [Double],
                  let hi = his.first, let lo = los.first else { return }
            let w = Weather(temp: temp, code: code, hi: hi, lo: lo)
            DispatchQueue.main.async {
                self.view.weather = w
                self.view.needsDisplay = true
                self.updateTitle(weather: w)
            }
        }.resume()
    }


    func calendarIcon(day: Int) -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18))
        img.lockFocus()
        let rect = NSRect(x: 1.5, y: 1.5, width: 15, height: 15)
        NSColor.labelColor.setStroke()
        let path = NSBezierPath(roundedRect: rect, xRadius: 3, yRadius: 3)
        path.lineWidth = 1.2; path.stroke()
        NSColor.systemRed.setFill()
        NSBezierPath(roundedRect: NSRect(x: 1.5, y: 12.5, width: 15, height: 4), xRadius: 2, yRadius: 2).fill()
        let s = "\(day)" as NSString
        let attrs: [NSAttributedString.Key: Any] = [.font: NSFont.boldSystemFont(ofSize: 8.5),
                                                    .foregroundColor: NSColor.labelColor]
        let w = s.size(withAttributes: attrs).width
        s.draw(at: NSPoint(x: 9 - w / 2, y: 2.5), withAttributes: attrs)
        img.unlockFocus()
        return img
    }

    func updateTitle(weather: Weather?) {
        let cal = view.cal
        let c = cal.dateComponents([.month, .day, .weekday], from: Date())
        let wk = ["日","一","二","三","四","五","六"][c.weekday! - 1]
        _ = wk; _ = weather
        statusItem.button?.image = calendarIcon(day: c.day!)
        statusItem.button?.title = ""
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // 不占 Dock
app.run()
