//
//  ShareMessage.swift
//  NicFree
//

import Foundation

/// The line that goes with a shared card. A fact about free days, never a dare or a boast,
/// and the App Store link when there is one.
enum ShareMessage {
    static func text(days: Int, link: URL? = AppLinks.appStore) -> String {
        let line = String(localized: "I've had \(days) nicotine-free days with NicFree.")
        guard let link else { return line }
        return line + "\n" + link.absoluteString
    }
}
