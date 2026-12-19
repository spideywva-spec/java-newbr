import Foundation

public enum GameUIEvent: Equatable {
    case open(screenID: Int, payload: [String: AnyHashable])
    case update(screenID: Int, payload: [String: AnyHashable])
    case close(screenID: Int)
}

public enum GameUIScreen: Int, CaseIterable {
    case plates = 1
    case fuelFill = 2
    case rent = 6
    case chooseServer = 11
    case notification = 13
    case menu = 14
    case taxi = 16
    case taxiOrder = 17
    case taxiRating = 18
    case taxiMap = 21
    case donate = 22
    case smiEditor = 24
    case playersList = 25
    case tuning = 28
    case holidayEvents = 30
    case inventory = 33
    case trunk = 34
    case socialInteraction = 36
    case drivingSchool = 37
    case registration = 38
    case tutorial = 39
    case chat = 80
}

public final class GameUIRouter {
    private var openScreens: Set<Int> = []
    private var packetCache: [Int: [[String: AnyHashable]]] = [:]

    public init() {}

    public func route(screenID: Int, object: [String: Any]) -> GameUIEvent? {
        let payload = object.reduce(into: [String: AnyHashable]()) { result, item in
            if let value = item.value as? any Hashable {
                result[item.key] = AnyHashable(value)
            }
        }

        if object["o"] as? Int == 1 {
            openScreens.insert(screenID)
            packetCache.removeValue(forKey: screenID)
            return .open(screenID: screenID, payload: payload)
        }

        if object["c"] as? Int == 1 {
            openScreens.remove(screenID)
            packetCache.removeValue(forKey: screenID)
            return .close(screenID: screenID)
        }

        if openScreens.contains(screenID),
           let screen = GameUIScreen(rawValue: screenID) {
            return .update(screenID: screen.rawValue, payload: payload)
        }

        var cached = packetCache[screenID] ?? []
        cached.append(payload)
        packetCache[screenID] = cached
        return nil
    }

    public func cachedPackets(for screenID: Int) -> [[String: AnyHashable]] {
        let packets = packetCache[screenID] ?? []
        packetCache.removeValue(forKey: screenID)
        return packets
    }

    public func isOpen(_ screenID: Int) -> Bool {
        openScreens.contains(screenID)
    }
}
