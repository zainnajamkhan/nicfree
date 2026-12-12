//
//  LaunchRouter.swift
//  NicFree
//

import AppIntents
import Foundation
import Observation

/// Where the app should go when something outside it asks: the Lock Screen widget and the
/// Control Centre control (through `nicfree://craving`), and the Action Button or Siri
/// (through `StartCravingIntent`).
///
/// A craving is the one moment the app has to be a single tap away. Being on your phone is
/// itself a common trigger, so every extra step between the urge and the breathing circle
/// is a chance to give up on opening the app.
@MainActor @Observable
final class LaunchRouter {
    static let shared = LaunchRouter()

    /// Set when something asked for the craving screen. The tabs read it and clears it.
    var pendingCraving = false

    /// Set when the evening note's reminder was tapped. Today reads it and clears it.
    var pendingEvening = false

    /// True from the moment the craving screen opens until it and the slip sheet after it are
    /// gone, so nothing on Today opens on top of either.
    var isRidingOut = false

    /// `nicfree://craving` opens the craving screen. `nicfree://challenge` just opens Home.
    func handle(_ url: URL) {
        guard url.scheme == "nicfree" else { return }
        if url.host == "craving" { pendingCraving = true }
    }
}

/// The Action Button, Siri and Shortcuts entry. Opens the app straight into the breathing
/// exercise.
struct StartCravingIntent: AppIntent {
    static let title: LocalizedStringResource = "Ride out a craving"
    static let description = IntentDescription("Opens NicFree on the breathing exercise.")
    static let openAppWhenRun = true

    @MainActor
    func perform() async throws -> some IntentResult {
        LaunchRouter.shared.pendingCraving = true
        return .result()
    }
}

struct NicFreeShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartCravingIntent(),
            phrases: [
                "I’m having a craving in \(.applicationName)",
                "Ride out a craving in \(.applicationName)",
            ],
            shortTitle: "Ride out a craving",
            systemImageName: "wind"
        )
    }
}
