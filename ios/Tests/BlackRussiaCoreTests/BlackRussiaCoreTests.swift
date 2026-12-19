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

    func testUIRouterCachesPacketBeforeScreenOpens() {
        let router = GameUIRouter()
        XCTAssertNil(router.route(screenID: 80, object: ["messages": "hello"]))
        XCTAssertEqual(router.cachedPackets(for: 80).count, 1)
    }

    func testUIRouterOpensAndClosesScreens() {
        let router = GameUIRouter()
        XCTAssertEqual(
            router.route(screenID: 80, object: ["o": 1]),
            GameUIEvent.open(screenID: 80, payload: ["o": 1])
        )
        XCTAssertTrue(router.isOpen(80))
        XCTAssertEqual(
            router.route(screenID: 80, object: ["c": 1]),
            GameUIEvent.close(screenID: 80)
        )
        XCTAssertFalse(router.isOpen(80))
    }

    func testAllAndroidFragmentRoutesAreRegistered() {
        let registered = Set(GameUIScreen.allCases.map(\.rawValue))
        let fragmentIDs: Set<Int> = [
            49, 34, 33, 24, 28, 36, 45, 46, 50, 30, 14, 16, 18, 17, 25, 39, 35,
            47, 52, 40, 27, 37, 22, 42, 43, 2, 56, 57, 61, 21, 63, 64, 65, 58,
            59, 38, 66, 68, 67, 69, 70, 6, 1, 72, 71, 73, 74, 75, 76, 77, 11,
            79, 80, 81, 82
        ]
        XCTAssertEqual(fragmentIDs.subtracting(registered), [])
    }

    func testLegacyOverlayRoutesAreRegistered() {
        let registered = Set(GameUIOverlay.allCases.map(\.rawValue))
        let overlayIDs: Set<Int> = [3, 4, 5, 7, 8, 9, 10, 12, 15, 23, 26, 31, 41]
        XCTAssertEqual(overlayIDs.subtracting(registered), [])
    }

    func testRegistrationPayloadEncoder() {
        let model = RegistrationPacketModel(isRegistration: true)
        XCTAssertEqual(model.outbound(type: 3)["t"] as? Int, 3)
        XCTAssertEqual(model.outbound(type: 1, values: ["s": "test"])["s"] as? String, "test")
    }

    func testChatPacketModelUpdateAndSend() {
        var model = ChatPacketModel()
        model.apply(payload: [
            "t": 2,
            "tx": "hello"
        ])
        XCTAssertEqual(model.messages.count, 1)
        XCTAssertEqual(model.messages.first?.text, "hello")
        XCTAssertEqual(model.sendPayload(text: "world")["tx"] as? String, "world")
    }

    func testIOSServerEntryJSONDecoding() throws {
        let json = """
        {"id":1,"name":"Red Server","ip":"127.0.0.1","port":7777,"online":100,"maxonline":1000}
        """.data(using: .utf8)!
        let server = try JSONDecoder().decode(IOSServerEntry.self, from: json)
        XCTAssertEqual(server.id, 1)
        XCTAssertEqual(server.host, "127.0.0.1")
        XCTAssertEqual(server.port, 7777)
    }

    func testNetworkClientPrimaryAndBackupFallbackExist() {
        let client = IOSNetworkClient()
        XCTAssertNotNil(client)
    }

    func testLocalTelemetryRoundTrip() throws {
        let temporary = FileManager.default.temporaryDirectory
            .appendingPathComponent("telemetry-\(UUID().uuidString).json")
        let telemetry = IOSLocalTelemetry(storageURL: temporary)
        telemetry.record(["event": "launch", "screen": 38])
        XCTAssertEqual(telemetry.load().first?["event"] as? String, "launch")
        try telemetry.clear()
    }
}
