import XCTest
@testable import BlackRussiaCore

final class GameBridgeTests: XCTestCase {
    func testDefaultSettingsMatchAndroidDefaults() throws {
        let settings = GameSettings()
        XCTAssertEqual(settings.resolution, 100)
        XCTAssertEqual(settings.effectQuality, 1)
        XCTAssertEqual(settings.waterQuality, 0)
        XCTAssertEqual(settings.shadowQuality, 0)
        XCTAssertEqual(settings.hudVersion, 1)
        XCTAssertEqual(settings.chatVersion, 1)
    }

    func testSettingsRoundTrip() throws {
        let suiteName = "GameBridgeTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName)!
        let store = SettingsStore(defaults: defaults)
        var settings = GameSettings()
        settings.resolution = 75
        settings.effectQuality = 2

        try store.save(settings)

        XCTAssertEqual(store.load(), settings)

        let parametersData = try store.nativeParameters()
        let parameters = try XCTUnwrap(
            JSONSerialization.jsonObject(with: parametersData) as? [String: Any]
        )
        XCTAssertEqual(parameters["res"] as? Int, 75)
        XCTAssertEqual(parameters["effect"] as? Int, 2)
        XCTAssertEqual(parameters["hudVersion"] as? Int, 1)
    }

    func testBridgeRequiresNativeImplementation() throws {
        let bridge = GameBridge()
        XCTAssertThrowsError(try bridge.initialize(width: 1920, height: 1080, nick: "Player"))
    }
}
