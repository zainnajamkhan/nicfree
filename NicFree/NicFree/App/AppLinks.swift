//
//  AppLinks.swift
//  NicFree
//

import Foundation

/// Links that leave the app. The one place to change them.
enum AppLinks {
    /// The App Store page, added to shared milestone cards. Optional so a share can leave
    /// the link out rather than carry a broken URL. App ID from App Store Connect.
    static let appStore: URL? = URL(string: "https://apps.apple.com/app/id6826886983")
}
