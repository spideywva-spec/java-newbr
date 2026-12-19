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
    case woundSystem = 40
    case entertainment = 42
    case entertainmentFinal = 43
    case family = 45
    case fractions = 46
    case settings = 47
    case craft = 49
    case spawnLocation = 50
    case socialNetworkLink = 52
    case electric = 56
    case catchStreamer = 57
    case gasman = 58
    case fishing = 59
    case youtube = 61
    case interactionWithNpc = 63
    case halloweenAward = 64
    case activeTask = 65
    case adminTools = 66
    case simBanner = 67
    case upgradeObjectEvent = 68
    case gifts = 69
    case panelInfo = 70
    case calendar = 71
    case rateApp = 72
    case cases = 73
    case bpRewards = 74
    case tanpinBanner = 75
    case videoPlayer = 76
    case marketplace = 77
    case radialMenu = 27
    case blackPassBanner = 35
    case clicker = 79
    case chat = 80
    case moduleDialog = 81
    case rating = 82
}

public enum GameUIOverlay: Int, CaseIterable {
    case diner = 3
    case hack = 4
    case robbery = 5
    case dialogWindow = 10
    case fingerprint = 12
    case dance = 15
    case sawmill = 23
    case captcha = 26
    case miniGameEvent = 31
    case vipAccount = 41
    case wires = 7
    case pipes = 8
    case audio = 9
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
