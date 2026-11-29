import Foundation
import Testing

@testable import NicFree

@Suite("Share message")
struct ShareMessageTests {

    @Test("The App Store link goes on its own line when there is one")
    func shareIncludesLink() throws {
        let link = try #require(URL(string: "https://apps.apple.com/app/id1"))
        let text = ShareMessage.text(days: 7, link: link)
        #expect(text.contains("7"))
        #expect(text.hasSuffix("\nhttps://apps.apple.com/app/id1"))
    }

    @Test("Without a link the message is just the line, never a broken URL")
    func shareWithoutLink() {
        let text = ShareMessage.text(days: 30, link: nil)
        #expect(text.contains("30"))
        #expect(!text.contains("http"))
        #expect(!text.contains("\n"))
    }
}
