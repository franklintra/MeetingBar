//
//  FullscreenAlertPause.swift
//  MeetingBar
//
//  Franklin's fork: pause the fullscreen alerts for a while, for example
//  while sharing the screen. A pause only skips alerts; it schedules nothing.
//

import Defaults
import Foundation

enum FullscreenAlertPause {
    enum Option: String, CaseIterable {
        case fifteenMinutes
        case thirtyMinutes
        case oneHour
        case today
        case indefinitely

        var title: String {
            switch self {
            case .fifteenMinutes: "status_bar_pause_alerts_15_minutes".loco()
            case .thirtyMinutes: "status_bar_pause_alerts_30_minutes".loco()
            case .oneHour: "status_bar_pause_alerts_1_hour".loco()
            case .today: "status_bar_pause_alerts_today".loco()
            case .indefinitely: "status_bar_pause_alerts_indefinitely".loco()
            }
        }

        func until(now: Date, calendar: Calendar = .current) -> Date {
            switch self {
            case .fifteenMinutes: now.addingTimeInterval(15 * 60)
            case .thirtyMinutes: now.addingTimeInterval(30 * 60)
            case .oneHour: now.addingTimeInterval(60 * 60)
            case .today:
                calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
                    ?? now.addingTimeInterval(24 * 60 * 60)
            case .indefinitely: .distantFuture
            }
        }
    }

    /// The end of the current pause, or nil when alerts are on.
    static func pausedUntil(now: Date) -> Date? {
        guard let until = Defaults[.fullscreenAlertsPausedUntil], until > now else { return nil }
        return until
    }

    static func isPaused(now: Date) -> Bool {
        pausedUntil(now: now) != nil
    }

    static func pause(_ option: Option, now: Date) {
        Defaults[.fullscreenAlertsPausedUntil] = option.until(now: now)
    }

    static func resume() {
        Defaults[.fullscreenAlertsPausedUntil] = nil
    }

    static func pausedTitle(until: Date) -> String {
        if until == .distantFuture {
            return "status_bar_alerts_paused".loco()
        }
        let formatter = DateFormatter()
        formatter.locale = I18N.instance.locale
        formatter.dateFormat = Defaults[.timeFormat] == .am_pm ? "h:mm a" : "HH:mm"
        return "status_bar_alerts_paused_until".loco(formatter.string(from: until))
    }
}
