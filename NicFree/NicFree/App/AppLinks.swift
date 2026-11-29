//
//  AppLinks.swift
//  NicFree
//

import Foundation

/// Links that leave the app. The one place to change them.
enum AppLinks {
    /// The App Store page, added to shared milestone cards. Nil leaves the link out, so a
    /// share never carries a broken URL. Fill in the real one, for example
    /// `URL(string: "https://apps.apple.com/app/id0000000000")`.
    static let appStore: URL? = nil
}
