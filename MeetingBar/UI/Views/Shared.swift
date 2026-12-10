//
//  Shared.swift
//  MeetingBar
//
//  Created by Andrii Leitsius on 13.01.2021.
//  Copyright © 2021 Andrii Leitsius. All rights reserved.
//

import AppKit
import Defaults
import Foundation
import LaunchAtLogin
import SwiftUI
import UserNotifications

/// A nested, indented picker row for a "time before event" choice that
/// belongs to the toggle row above it. Matches the dependent-row treatment
/// used across the preferences forms.
private struct TimeBeforeEventPickerRow: View {
    @Binding var selection: TimeBeforeEvent

    var body: some View {
        Picker("", selection: $selection) {
            Text("general_when_event_starts".loco()).tag(TimeBeforeEvent.atStart)
            Text("general_one_minute_before".loco()).tag(TimeBeforeEvent.minuteBefore)
            Text("general_three_minute_before".loco()).tag(TimeBeforeEvent.threeMinuteBefore)
            Text("general_five_minute_before".loco()).tag(TimeBeforeEvent.fiveMinuteBefore)
            Text("general_ten_minutes_before".loco()).tag(TimeBeforeEvent.tenMinutesBefore)
            Text("general_fifteen_minutes_before".loco()).tag(TimeBeforeEvent.fifteenMinutesBefore)
            Text("general_thirty_minutes_before".loco()).tag(TimeBeforeEvent.thirtyMinutesBefore)
        }
        .labelsHidden()
        .fixedSize()
        .padding(.leading, 16)
    }
}

/**
 * users can decide to automatically open events in the configured application
 */
struct AutomaticEventJoinPicker: View {
    @Default(.automaticEventJoin) var automaticEventJoin
    @Default(.automaticEventJoinTime) var automaticEventJoinTime

    var body: some View {
        Toggle("shared_automatic_event_join_toggle".loco(), isOn: $automaticEventJoin)

        TimeBeforeEventPickerRow(selection: $automaticEventJoinTime)
            .disabled(!automaticEventJoin)

        if automaticEventJoin {
            Text("shared_automatic_event_join_tip".loco())
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.leading, 16)
        }
    }
}

struct FullscreenNotificationPicker: View {
    @Default(.fullscreenNotification) var fullscreenNotification
    @Default(.fullscreenNotificationTime) var fullscreenNotificationTime
    @Default(.fullscreenNotificationsForEventsWithoutMeetingLink)
    var fullscreenNotificationsForEventsWithoutMeetingLink

    var body: some View {
        Toggle("shared_fullscreen_notification_toggle".loco(), isOn: $fullscreenNotification)

        TimeBeforeEventPickerRow(selection: $fullscreenNotificationTime)
            .disabled(!fullscreenNotification)

        Toggle(
            "shared_fullscreen_notification_without_link_toggle".loco(),
            isOn: $fullscreenNotificationsForEventsWithoutMeetingLink
        )
        .disabled(!fullscreenNotification)
        .padding(.leading, 16)

        Text("shared_fullscreen_notification_without_link_help".loco())
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.leading, 16)
    }
}

/// Options of the fullscreen alert: travel time, sound, snooze buttons,
/// auto-close and the menu bar icon.
struct FullscreenAlertOptionsPicker: View {
    @Default(.fullscreenIncludesTravelTime) var includesTravelTime
    @Default(.fullscreenAlertSound) var sound
    @Default(.fullscreenSnooze1Minutes) var snooze1
    @Default(.fullscreenSnooze2Minutes) var snooze2
    @Default(.fullscreenAutoCloseMinutes) var autoClose
    @Default(.menuBarIconOnly) var menuBarIconOnly

    private static let systemSounds = [
        "Basso", "Blow", "Bottle", "Frog", "Funk", "Glass", "Hero", "Morse",
        "Ping", "Pop", "Purr", "Sosumi", "Submarine", "Tink"
    ]

    var body: some View {
        Toggle("preferences_fullscreen_alert_travel_time".loco(), isOn: $includesTravelTime)

        Picker("preferences_fullscreen_alert_sound".loco(), selection: $sound) {
            Text("preferences_fullscreen_alert_sound_none".loco()).tag("")
            ForEach(Self.systemSounds, id: \.self) { name in
                Text(name).tag(name)
            }
        }
        .onChange(of: sound) { name in
            if !name.isEmpty { NSSound(named: NSSound.Name(name))?.play() }
        }

        Stepper(value: $snooze1, in: 1...120) {
            Text("preferences_fullscreen_alert_snooze_1".loco(snooze1))
        }
        Stepper(value: $snooze2, in: 1...120) {
            Text("preferences_fullscreen_alert_snooze_2".loco(snooze2))
        }

        Picker("preferences_fullscreen_alert_auto_close".loco(), selection: $autoClose) {
            Text("preferences_fullscreen_alert_auto_close_never".loco()).tag(0)
            ForEach([5, 10, 15, 30, 60], id: \.self) { minutes in
                Text("preferences_fullscreen_alert_minutes".loco(minutes)).tag(minutes)
            }
        }

        Toggle("preferences_menu_bar_icon_only".loco(), isOn: $menuBarIconOnly)
    }
}

struct JoinEventNotificationPicker: View {
    @Default(.joinEventNotification) var joinEventNotification
    @Default(.joinEventNotificationTime) var joinEventNotificationTime

    var notificationSettings: (noAlertStyle: Bool, disabled: Bool) {
        checkNotificationSettings()
    }

    var body: some View {
        Toggle("shared_send_notification_toggle".loco(), isOn: $joinEventNotification)

        TimeBeforeEventPickerRow(selection: $joinEventNotificationTime)
            .disabled(!joinEventNotification)

        if joinEventNotification {
            if notificationSettings.noAlertStyle, !notificationSettings.disabled {
                Text("shared_send_notification_no_alert_style_tip".loco())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 16)
            }

            if notificationSettings.disabled {
                Text("shared_send_notification_disabled_tip".loco())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 16)
            }
        }
    }
}

struct EndEventNotificationPicker: View {
    @Default(.endOfEventNotification) var endOfEventNotification
    @Default(.endOfEventNotificationTime) var endOfEventNotificationTime

    var body: some View {
        Toggle("general_end_of_event_notification_toggle".loco(), isOn: $endOfEventNotification)

        Picker("", selection: $endOfEventNotificationTime) {
            Text("general_when_event_ends".loco()).tag(TimeBeforeEventEnd.atEnd)
            Text("general_one_minute_before".loco()).tag(TimeBeforeEventEnd.minuteBefore)
            Text("general_three_minute_before".loco()).tag(TimeBeforeEventEnd.threeMinuteBefore)
            Text("general_five_minute_before".loco()).tag(TimeBeforeEventEnd.fiveMinuteBefore)
        }
        .labelsHidden()
        .fixedSize()
        .padding(.leading, 16)
        .disabled(!endOfEventNotification)
    }
}

func checkNotificationSettings() -> (Bool, Bool) {
    let center = UNUserNotificationCenter.current()
    let group = DispatchGroup()
    let result = NotificationSettingsResult()
    group.enter()

    center.getNotificationSettings { notificationSettings in
        result.update(
            noAlertStyle: notificationSettings.alertStyle != .alert,
            notificationsDisabled: notificationSettings.authorizationStatus == .denied
        )
        group.leave()
    }

    group.wait()
    return result.value
}

/// `UNUserNotificationCenter.getNotificationSettings` invokes a Sendable
/// callback. This tiny holder keeps the synchronous Preferences helper
/// warning-free while the callback writes its result.
private final class NotificationSettingsResult: @unchecked Sendable {
    private let lock = NSLock()
    private var storedValue = (noAlertStyle: false, notificationsDisabled: false)

    var value: (Bool, Bool) {
        lock.withLock { storedValue }
    }

    func update(noAlertStyle: Bool, notificationsDisabled: Bool) {
        lock.withLock {
            storedValue = (noAlertStyle, notificationsDisabled)
        }
    }
}

struct LaunchAtLoginANDPreferredLanguagePicker: View {
    @Default(.preferredLanguage) var preferredLanguage

    var body: some View {
        LaunchAtLogin.Toggle {
            Text("preferences_general_option_login_launch".loco())
        }

        Picker(
            "preferences_general_option_preferred_language_title".loco(),
            selection: $preferredLanguage
        ) {
            Text("preferences_general_option_preferred_language_system_value".loco()).tag(AppLanguage.system)
            Section {
                Group {
                    Text("English").tag(AppLanguage.english)
                    Text("Українська").tag(AppLanguage.ukrainian)
                    Text("Deutsch").tag(AppLanguage.german)
                    Text("Français").tag(AppLanguage.french)
                    Text("Hrvatski").tag(AppLanguage.croatian)
                    Text("Norsk").tag(AppLanguage.norwegian)
                    Text("Čeština").tag(AppLanguage.czech)
                    Text("日本語").tag(AppLanguage.japanese)
                    Text("Polski").tag(AppLanguage.polish)
                    Text("עברית‎").tag(AppLanguage.hebrew)
                }
                Group {
                    Text("Türkçe").tag(AppLanguage.turkish)
                    Text("Italiano").tag(AppLanguage.italian)
                    Text("Español").tag(AppLanguage.spanish)
                    Text("Português").tag(AppLanguage.portuguese)
                    Text("Slovenčina").tag(AppLanguage.slovak)
                    Text("Nederlands").tag(AppLanguage.dutch)
                }
            }
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        AutomaticEventJoinPicker()
        Divider()
        FullscreenNotificationPicker()
        Divider()
        JoinEventNotificationPicker()
        Divider()
        EndEventNotificationPicker()
        Divider()
        LaunchAtLoginANDPreferredLanguagePicker()
    }.padding()
}
