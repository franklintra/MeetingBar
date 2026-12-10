//
//  NotificationsTab.swift
//  MeetingBar
//

import SwiftUI

struct NotificationsTab: View {
    var body: some View {
        PreferencesGroupedForm {
            Section(header: Text("preferences_notifications_alerts_title".loco())) {
                FullscreenNotificationPicker()
            }

            Section(header: Text("preferences_fullscreen_alert_title".loco())) {
                FullscreenAlertOptionsPicker()
            }

            Section {
                JoinEventNotificationPicker()
            }

            Section {
                EndEventNotificationPicker()
            }

            Section(header: Text("preferences_notifications_automation_title".loco())) {
                AutomaticEventJoinPicker()
            }
        }
    }
}
