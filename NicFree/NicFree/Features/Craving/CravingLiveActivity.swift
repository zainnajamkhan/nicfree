//
//  CravingLiveActivity.swift
//  NicFree
//

import ActivityKit
import Foundation
import os

/// Starts and stops the Live Activity. Quietly does nothing when they're switched off.
enum CravingLiveActivity {
    private static let logger = Logger(subsystem: "NicFree", category: "activity")

    /// Long enough for any craving. After this iOS greys it out if the app never came back.
    private static let staleAfter: TimeInterval = 30 * 60

    static func start(at date: Date, usualSeconds: Int?) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        do {
            _ = try Activity.request(
                attributes: CravingActivityAttributes(startedAt: date, usualSeconds: usualSeconds),
                content: ActivityContent(state: .init(), staleDate: date.addingTimeInterval(staleAfter))
            )
        } catch {
            logger.error("Could not start the Live Activity: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Ends every one, so one left behind by a closed app never stays on the Lock Screen.
    static func endAll() {
        // Listed now, not inside the task, or one started a moment later would be ended too.
        let current = Activity<CravingActivityAttributes>.activities
        Task {
            for activity in current {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
