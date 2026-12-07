import XCTest
import AppKit
@testable import PearCompanion

/// The capture pasteboard write. Every assertion runs against a PRIVATE named
/// pasteboard — never `.general`, which is the user's real clipboard and feeds
/// clipboard history.
@MainActor
final class ScreenshotPasteboardTests: XCTestCase {
    private func pngFixture() throws -> Data {
        let image = NSImage(size: NSSize(width: 4, height: 4))
        image.lockFocus()
        NSColor.systemTeal.setFill()
        NSRect(x: 0, y: 0, width: 4, height: 4).fill()
        image.unlockFocus()
        return try XCTUnwrap(image.pngData())
    }

    private func board(_ name: String) -> NSPasteboard {
        let pb = NSPasteboard(name: NSPasteboard.Name("com.pear.tests.\(name)"))
        pb.clearContents()
        return pb
    }

    func testWritesFileURLAndPNGButNoTIFF() throws {
        let item = ScreenshotService.pasteboardItem(
            pngData: try pngFixture(),
            fileURL: URL(fileURLWithPath: "/shots/Pear.png"))
        // A file paste (terminals, Finder) needs the URL type; editors need a
        // bitmap. Losing any of these silently breaks one paste target.
        XCTAssertTrue(item.types.contains(.fileURL))
        XCTAssertTrue(item.types.contains(.png))
        // Universal Clipboard ships every type to the other device; a Retina
        // full-screen TIFF made each cross-device paste ~30 MB.
        XCTAssertFalse(item.types.contains(.tiff))
    }

    func testFileURLPastesAsThePath() throws {
        let pb = board("fileurl")
        let item = ScreenshotService.pasteboardItem(
            pngData: try pngFixture(),
            fileURL: URL(fileURLWithPath: "/shots/Pear 2026-07-27 at 14.03.09.png"))
        pb.writeObjects([item])

        let url = try XCTUnwrap(pb.string(forType: .fileURL))
        XCTAssertEqual(URL(string: url)?.path, "/shots/Pear 2026-07-27 at 14.03.09.png")
    }
}
