//
//  FullscreenNotification.swift
//  MeetingBar
//
//  Created by Andrii Leitsius on 31.07.2023.
//  Copyright © 2023 Andrii Leitsius. All rights reserved.
//
//  Franklin's fork: a full-screen alert laid out like a classic meeting
//  reminder — clock in the corner, title, time range, countdown, notes and
//  calendar buttons, Join + Close, and a snooze row.
//

import AppKit
import Defaults
import SwiftUI

enum FullscreenNotificationAction: Equatable {
    case dismiss
    case join
}

struct FullscreenNotificationPresentation: Equatable {
    let actions: [FullscreenNotificationAction]

    static func make(for event: MBEvent) -> FullscreenNotificationPresentation {
        FullscreenNotificationPresentation(
            actions: event.meetingLink == nil ? [.dismiss] : [.dismiss, .join]
        )
    }
}

/// What the alert can ask its owner to do. The window coordinator owns the
/// window, the snooze timers and the auto-close timer.
struct FullscreenAlertActions {
    var close: @MainActor () -> Void = {}
    var join: @MainActor () -> Void = {}
    /// `nil` snoozes until the event starts.
    var snooze: @MainActor (_ minutes: Int?) -> Void = { _ in }
    var showInCalendar: @MainActor () -> Void = {}
}

/// Shared between the window (keyboard shortcuts) and the view (buttons).
@MainActor
final class FullscreenAlertModel: ObservableObject {
    let event: MBEvent
    let actions: FullscreenAlertActions
    let snooze1Minutes: Int
    let snooze2Minutes: Int
    @Published var showsNotes = false

    init(event: MBEvent, actions: FullscreenAlertActions) {
        self.event = event
        self.actions = actions
        snooze1Minutes = max(Defaults[.fullscreenSnooze1Minutes], 1)
        snooze2Minutes = max(Defaults[.fullscreenSnooze2Minutes], 1)
    }

    var cleanNotes: String? {
        guard let notes = event.notes else { return nil }
        let clean = cleanUpNotes(notes).trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? nil : clean
    }

    var canSnoozeUntilStart: Bool {
        event.startDate.timeIntervalSinceNow > 30
    }

    /// Keyboard shortcuts: Esc / Return close, ⌘1 ⌘2 ⌘3 snooze, ⌘J join,
    /// N toggles the notes. Returns whether the key was handled.
    func handleKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
        switch event.keyCode {
        case 53, 36, 76: // Escape, Return, keypad Enter
            actions.close()
            return true
        default:
            break
        }
        if flags == .command {
            switch chars {
            case "1": actions.snooze(snooze1Minutes); return true
            case "2": actions.snooze(snooze2Minutes); return true
            case "3":
                if canSnoozeUntilStart { actions.snooze(nil) }
                return true
            case "j":
                if self.event.meetingLink != nil { actions.join() }
                return true
            default: return false
            }
        }
        if flags.isEmpty, chars == "n", cleanNotes != nil {
            showsNotes.toggle()
            return true
        }
        return false
    }
}

enum FullscreenAlertStyle {
    static let accent = Color(red: 0xEF / 255, green: 0x99 / 255, blue: 0x0E / 255)
    static let buttonHeight: CGFloat = 34
    static let primaryWidth: CGFloat = 195
    static let snoozeWidth: CGFloat = 160
    static let cornerRadius: CGFloat = 8
}

struct FullscreenNotification: View {
    @ObservedObject var model: FullscreenAlertModel

    private var event: MBEvent { model.event }

    var body: some View {
        ZStack {
            Rectangle.semiOpaqueWindow()
            Color.black.opacity(0.35).ignoresSafeArea()

            TimelineView(.everyMinute) { context in
                ZStack(alignment: .topTrailing) {
                    Text(clockString(context.date))
                        .font(.system(size: 13, weight: .medium).monospacedDigit())
                        .foregroundStyle(.white.opacity(0.8))
                        .padding(.top, 10)
                        .padding(.trailing, 20)
                        .accessibilityLabel("fullscreen_alert_current_time".loco())
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)

                    content(now: context.date)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .foregroundStyle(.white)
        .colorScheme(.dark)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                if event.meetingLink != nil {
                    Image(nsImage: getIconForMeetingService(event.meetingLink?.service))
                        .resizable().frame(width: 34, height: 34)
                }
                Text(event.title)
                    .font(.system(size: 40, weight: .bold))
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
            }
            .frame(maxWidth: 1100)

            Text(timeRangeString)
                .font(.system(size: 24))
                .monospacedDigit()
                .padding(.top, 10)

            Text(countdownString(now: now))
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.85))
                .padding(.top, 6)

            if let details = detailsLine {
                Text(details)
                    .font(.system(size: 13))
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .frame(maxWidth: 900)
                    .padding(.top, 6)
            }

            iconRow.padding(.top, 12)

            if model.showsNotes, let notes = model.cleanNotes {
                ScrollView {
                    Text(notes)
                        .font(.system(size: 13))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)
                }
                .frame(width: 620)
                .frame(maxHeight: 220)
                .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                .padding(.top, 12)
            }

            HStack(spacing: 12) {
                if event.meetingLink != nil {
                    Button(action: model.actions.join) {
                        Label(
                            "notifications_meetingbar_join_event_action".loco(),
                            systemImage: "video.fill"
                        )
                        .labelStyle(.titleAndIcon)
                    }
                    .buttonStyle(AlertButtonStyle(kind: .join, width: FullscreenAlertStyle.primaryWidth))
                    .help("fullscreen_alert_join_help".loco())
                }
                Button(action: model.actions.close) {
                    Text("fullscreen_alert_close".loco())
                }
                .buttonStyle(AlertButtonStyle(kind: .primary, width: FullscreenAlertStyle.primaryWidth))
            }
            .padding(.top, 44)

            Text("fullscreen_alert_snooze".loco())
                .font(.system(size: 15, weight: .medium))
                .padding(.top, 75)

            snoozeRow.padding(.top, 10)
        }
        .padding(.horizontal, 40)
        // Sit a little below the middle of the screen, like the classic layout.
        .padding(.top, 72)
    }

    private var iconRow: some View {
        HStack(spacing: 10) {
            if model.cleanNotes != nil {
                Button {
                    model.showsNotes.toggle()
                } label: {
                    Image(systemName: model.showsNotes ? "note.text.badge.plus" : "note.text")
                        .font(.system(size: 15))
                }
                .buttonStyle(AlertIconButtonStyle())
                .help("fullscreen_alert_view_notes".loco() + " (N)")
                .accessibilityLabel("fullscreen_alert_view_notes".loco())
            }
            if event.calendarOpenURL != nil {
                Button(action: model.actions.showInCalendar) {
                    Image(systemName: "calendar")
                        .font(.system(size: 15))
                }
                .buttonStyle(AlertIconButtonStyle())
                .help("fullscreen_alert_show_in_calendar".loco())
                .accessibilityLabel("fullscreen_alert_show_in_calendar".loco())
            }
        }
    }

    private var snoozeRow: some View {
        HStack(spacing: 10) {
            Button { model.actions.snooze(model.snooze1Minutes) } label: {
                Text(snoozeLabel(model.snooze1Minutes))
            }
            .buttonStyle(AlertButtonStyle(kind: .secondary, width: FullscreenAlertStyle.snoozeWidth))
            .help("fullscreen_alert_snooze".loco() + " (⌘1)")

            Button { model.actions.snooze(model.snooze2Minutes) } label: {
                Text(snoozeLabel(model.snooze2Minutes))
            }
            .buttonStyle(AlertButtonStyle(kind: .secondary, width: FullscreenAlertStyle.snoozeWidth))
            .help("fullscreen_alert_snooze".loco() + " (⌘2)")

            if model.canSnoozeUntilStart {
                Button { model.actions.snooze(nil) } label: {
                    Text("fullscreen_alert_snooze_until_start".loco())
                }
                .buttonStyle(AlertButtonStyle(kind: .secondary, width: FullscreenAlertStyle.snoozeWidth))
                .help("fullscreen_alert_snooze".loco() + " (⌘3)")
            }

            Menu {
                ForEach([2, 10, 15, 30, 60], id: \.self) { minutes in
                    Button(snoozeLabel(minutes)) { model.actions.snooze(minutes) }
                }
            } label: {
                Image(systemName: "ellipsis.circle")
                    .font(.system(size: 20))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .fixedSize()
            .frame(width: 32, height: 32)
            .help("fullscreen_alert_custom_snooze".loco())
            .accessibilityLabel("fullscreen_alert_custom_snooze".loco())
        }
    }

    // MARK: - Strings

    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = I18N.instance.locale
        formatter.dateFormat = Defaults[.timeFormat] == .am_pm ? "h:mm a" : "HH:mm"
        return formatter
    }

    private func clockString(_ date: Date) -> String {
        timeFormatter.string(from: date)
    }

    private var timeRangeString: String {
        let formatter = timeFormatter
        return "\(formatter.string(from: event.startDate)) – \(formatter.string(from: event.endDate))"
    }

    private func countdownString(now: Date) -> String {
        let interval = event.startDate.timeIntervalSince(now)
        if abs(interval) < 60 {
            return "fullscreen_alert_starts_now".loco()
        }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = I18N.instance.locale
        formatter.unitsStyle = .full
        formatter.dateTimeStyle = .numeric
        // Whole minutes, rounded toward the start, like "in 9 minutes".
        let minutes = (interval / 60).rounded(.towardZero) * 60
        let relative = formatter.localizedString(fromTimeInterval: minutes)
        return interval > 0
            ? "fullscreen_alert_will_start".loco(relative)
            : "fullscreen_alert_started".loco(relative)
    }

    private var detailsLine: String? {
        var parts: [String] = []
        if let location = event.location?.trimmingCharacters(in: .whitespacesAndNewlines),
           !location.isEmpty,
           event.meetingLink.map({ !location.contains($0.url.absoluteString) }) ?? true {
            parts.append(location)
        }
        if event.travelTime > 0 {
            let formatter = DateComponentsFormatter()
            formatter.unitsStyle = .full
            formatter.allowedUnits = [.hour, .minute]
            if let travel = formatter.string(from: event.travelTime) {
                parts.append("fullscreen_alert_travel_time".loco(travel))
            }
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private func snoozeLabel(_ minutes: Int) -> String {
        minutes == 1
            ? "fullscreen_alert_snooze_after_one_minute".loco()
            : "fullscreen_alert_snooze_after_minutes".loco(minutes)
    }
}

private struct AlertButtonStyle: ButtonStyle {
    enum Kind { case primary, join, secondary }
    let kind: Kind
    let width: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: kind == .secondary ? .regular : .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .padding(.horizontal, 10)
            .frame(width: width, height: FullscreenAlertStyle.buttonHeight)
            .foregroundStyle(foreground)
            .background(
                RoundedRectangle(cornerRadius: FullscreenAlertStyle.cornerRadius)
                    .fill(background(pressed: configuration.isPressed))
            )
            .overlay(
                RoundedRectangle(cornerRadius: FullscreenAlertStyle.cornerRadius)
                    .strokeBorder(.white.opacity(kind == .secondary ? 0.35 : 0), lineWidth: 1)
            )
            .contentShape(Rectangle())
    }

    private var foreground: Color {
        switch kind {
        case .primary, .join: .black
        case .secondary: .white
        }
    }

    private func background(pressed: Bool) -> Color {
        switch kind {
        case .primary: FullscreenAlertStyle.accent.opacity(pressed ? 0.75 : 1)
        case .join: Color.white.opacity(pressed ? 0.7 : 0.92)
        case .secondary: Color.white.opacity(pressed ? 0.18 : 0.0001)
        }
    }
}

private struct AlertIconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 35, height: 34)
            .foregroundStyle(.white)
            .background(
                RoundedRectangle(cornerRadius: FullscreenAlertStyle.cornerRadius)
                    .fill(.white.opacity(configuration.isPressed ? 0.22 : 0.1))
            )
            .contentShape(Rectangle())
    }
}

public extension View {
    static func semiOpaqueWindow() -> some View {
        VisualEffect()
            .ignoresSafeArea()
    }
}

/// A dark blur of whatever is behind the alert.
struct VisualEffect: NSViewRepresentable {
    func makeNSView(context _: Context) -> NSView {
        let view = NSVisualEffectView()
        view.material = .fullScreenUI
        view.blendingMode = .behindWindow
        view.appearance = NSAppearance(named: .darkAqua)
        view.state = .active
        return view
    }

    func updateNSView(_: NSView, context _: Context) {}
}

#if DEBUG
#Preview {
    FullscreenNotification(
        model: FullscreenAlertModel(event: generateFakeEvent(), actions: FullscreenAlertActions())
    )
}
#endif
