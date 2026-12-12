//
//  CravingActivity.swift
//  NicFree
//

import ActivityKit
import Foundation

/// The craving on the Lock Screen while it's being ridden out: a timer, and how long theirs
/// usually last. Started and ended by the craving screen, never by a push.
struct CravingActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {}

    let startedAt: Date
    /// Nil until there are enough to say something true.
    let usualSeconds: Int?
}
