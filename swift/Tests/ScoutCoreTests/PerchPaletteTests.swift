import SwiftUI
import XCTest
@testable import ScoutCore

final class PerchPaletteTests: XCTestCase {
    func testBrandColorPairsClearFourPointFiveToOne() {
        XCTAssertGreaterThanOrEqual(contrast(PerchBrand.lightInk, PerchBrand.lightChip), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(PerchBrand.darkInk, PerchBrand.darkChip), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(0xFFFFFF, PerchBrand.lightFill), 4.5)
        XCTAssertGreaterThanOrEqual(contrast(0xFFFFFF, PerchBrand.darkFill), 4.5)
    }

    func testAppearanceOverridesAndSavedAccentKeysArePreserved() {
        XCTAssertEqual(perchAppearanceScheme("light"), .light)
        XCTAssertEqual(perchAppearanceScheme("dark"), .dark)
        XCTAssertNil(perchAppearanceScheme("system"))
        XCTAssertEqual(perchAccentName("ocean"), "Evergreen")
        XCTAssertEqual(Set(perchAccentOptions), Set(["ocean", "blue", "teal", "green", "mint", "cyan", "indigo"]))
        XCTAssertEqual(appAccent("blue", scheme: .dark), .blue)
        XCTAssertEqual(appAccent("mint", scheme: .light), .mint)
    }

    func testNewAndMissingSettingsDefaultToLightWithoutRewritingExistingChoices() throws {
        XCTAssertEqual(Settings().appearance, "light")
        XCTAssertEqual(Settings().backdrop, "soft")
        let defaulted = try JSONDecoder().decode(Settings.self, from: Data("{}".utf8))
        XCTAssertEqual(perchAppearanceScheme(defaulted.appearance), .light)
        XCTAssertEqual(defaulted.backdrop, "soft")
        for selection in ["light", "dark", "system"] {
            let data = try JSONSerialization.data(withJSONObject: ["appearance": selection, "backdrop": "deep"])
            let old = try JSONDecoder().decode(Settings.self, from: data)
            XCTAssertEqual(old.appearance, selection)
            XCTAssertEqual(old.backdrop, "deep")
            let restored = try JSONDecoder().decode(Settings.self, from: JSONEncoder().encode(old))
            XCTAssertEqual(restored.appearance, selection)
            XCTAssertEqual(restored.backdrop, "deep")
        }
    }

    func testLightNavigationIconsClearFourPointFiveToOne() {
        for group in PerchPage.groups {
            for item in group.items {
                XCTAssertEqual(item.lightNavigationBadgeStops.count, 2)
                for stop in item.lightNavigationBadgeStops {
                    XCTAssertGreaterThanOrEqual(contrast(0xFFFFFF, stop), 4.5, item.rawValue)
                }
            }
        }
    }

    func testResultFilterTextAndOutlinesContrastWithTheirSurfaces() {
        for dark in [false, true] {
            let idle = PerchResultFilterPalette.colors(active: false, dark: dark)
            let active = PerchResultFilterPalette.colors(active: true, dark: dark)
            XCTAssertNotEqual(idle.fill, active.fill)
            XCTAssertNotEqual(idle.outline, active.outline)
            for palette in [idle, active] {
                XCTAssertGreaterThanOrEqual(contrast(palette.ink, palette.fill), 4.5)
                XCTAssertGreaterThanOrEqual(contrast(palette.outline, palette.fill), 3)
                let card: UInt32 = dark ? 0x172320 : 0xFFFFFF
                XCTAssertGreaterThanOrEqual(contrast(palette.outline, card), 3)
            }
        }
    }

    func testBookPaperIsWhiteAndReadingInksRemainDistinctAndReadable() {
        XCTAssertEqual(PerchBookPalette.paper, 0xFFFFFF)
        XCTAssertGreaterThanOrEqual(contrast(PerchBookPalette.ink, PerchBookPalette.paper), 12)
        XCTAssertGreaterThanOrEqual(contrast(PerchBookPalette.secondaryInk, PerchBookPalette.paper), 7)
        XCTAssertNotEqual(PerchBookPalette.ink, PerchBookPalette.secondaryInk)
        XCTAssertEqual(Settings().backdrop, "soft")
        XCTAssertTrue(perchUsesBookPaper("soft"))
        XCTAssertFalse(perchUsesBookPaper("deep"))
        XCTAssertFalse(perchUsesBookPaper("midnight"))
    }

    func testWhiteSearchAndApplicationLabelsClearFourPointFiveToOne() {
        for accent in perchAccentOptions {
            XCTAssertGreaterThanOrEqual(contrast(0xFFFFFF, perchLightActionAccentRGB(accent)), 4.5, accent)
        }
        for external in [false, true] {
            for stop in perchLightApplicationStops(external: external) {
                XCTAssertGreaterThanOrEqual(contrast(0xFFFFFF, stop), 4.5)
            }
        }
    }

    private func contrast(_ first: UInt32, _ second: UInt32) -> Double {
        let one = luminance(first), two = luminance(second)
        return (max(one, two) + 0.05) / (min(one, two) + 0.05)
    }

    private func luminance(_ rgb: UInt32) -> Double {
        func linear(_ shift: UInt32) -> Double {
            let value = Double((rgb >> shift) & 255) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(16) + 0.7152 * linear(8) + 0.0722 * linear(0)
    }
}
