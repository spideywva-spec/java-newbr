import Foundation

public enum RegistrationLayout: Int {
    case general = 0
    case sex = 1
    case person = 2
}

public enum RegistrationType: Int {
    case restore = 0
    case restoreNew = 1
    case restorePin = 2
    case restorePinNew = 3
    case restorePinAuth = 4
}

public struct RegistrationPacketModel: Equatable {
    public var isRegistration: Bool
    public var hasFingerprint: Bool
    public var needPasswordNow: Bool
    public var hasMail: Bool
    public var restoreState: RegistrationType?
    public var sex: Bool

    public init(
        isRegistration: Bool = true,
        hasFingerprint: Bool = false,
        needPasswordNow: Bool = false,
        hasMail: Bool = false,
        restoreState: RegistrationType? = nil,
        sex: Bool = true
    ) {
        self.isRegistration = isRegistration
        self.hasFingerprint = hasFingerprint
        self.needPasswordNow = needPasswordNow
        self.hasMail = hasMail
        self.restoreState = restoreState
        self.sex = sex
    }

    public init?(openingPayload: [String: Any]) {
        isRegistration = (openingPayload["r"] as? Int ?? 0) == 0
        hasFingerprint = (openingPayload["f"] as? Int ?? 0) != 0
        needPasswordNow = (openingPayload["f"] as? Int ?? 0) == 2
        hasMail = (openingPayload["p"] as? Int ?? 0) != 0
        restoreState = nil
        sex = true
    }

    public mutating func apply(type: Int, payload: [String: Any]) {
        switch type {
        case 1:
            restoreState = .restorePin
        case 2:
            restoreState = .restorePinNew
        case 3:
            isRegistration = true
        case 4:
            restoreState = .restore
        default:
            break
        }
    }

    public func outbound(type: Int, values: [String: Any] = [:]) -> [String: Any] {
        var payload: [String: Any] = ["t": type]
        for (key, value) in values {
            payload[key] = value
        }
        return payload
    }
}
