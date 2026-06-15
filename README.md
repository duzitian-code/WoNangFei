# WoNangFei (窝囊费)

A SwiftUI iOS app that shows real-time per-second earnings and highlights unpaid overtime.

## Features implemented

- First-run input for monthly salary and daily work hours.
- Dynamic per-second earning calculation with real-time ticking.
- Calendar-aware workday counting with legal holidays and make-up workdays.
- Auto detect current year and fetch holiday calendar from online API (`timor.tech`), with local cache fallback.
- Temporary paid overtime entry with configurable multiplier.
- Unpaid overtime detection and warning: "你当前的工作是没有薪水的".
- Dashboard with day-type info, monthly dynamic workday count, and detailed daily stats.
- Reports page for today's income/work-time structure and effective vs lost income.
- Weekly/monthly trend charts.
- CSV export for historical daily summaries.
- Settings page for salary, daily hours, and default overtime multipliers by day type.
- Local reminders for unpaid overtime at 15/30/60 minutes.

## Generate project

This repository uses XcodeGen:

1. Install full Xcode from App Store and open it once to finish setup.
2. Install XcodeGen if needed: `brew install xcodegen`
3. In this folder run: `xcodegen generate`
4. Open `WoNangFei.xcodeproj` and run on simulator/device.

## Current assumptions

- Normal workday compensation applies until daily standard hours are consumed.
- Beyond daily standard hours, if no paid overtime is active, the app treats it as unpaid overtime and applies negative per-second delta.
- Weekend or legal holiday work is unpaid unless paid overtime is explicitly started.
- Overtime sheet suggests a multiplier based on the current day type and user settings.
- Holiday data is fetched by year at runtime and cached locally; if network fails, weekend rules are used as fallback.
