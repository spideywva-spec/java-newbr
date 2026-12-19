import Foundation

public struct GameSettings: Codable, Equatable {
    public var resolution: Int = 100
    public var effectQuality: Int = 1
    public var waterQuality: Int = 0
    public var shadowQuality: Int = 0
    public var reflectionOnCar: Int = 0
    public var drawDistance: Int = 1
    public var vegetation: Int = 0
    public var ssaa: Int = 0
    public var fps: Int = 60
    public var carControls: Int = 0
    public var carControlSensitivity: Float = 1
    public var carCameraXSensitivity: Float = 1
    public var carCameraYSensitivity: Float = 1
    public var aimCameraXSensitivity: Float = 1
    public var aimCameraYSensitivity: Float = 1
    public var lookBehind: Int = 1
    public var effectsVolume: Int = 100
    public var speakersVolume: Int = 100
    public var muteMicrophone: Int = -1
    public var showSpeakers: Int = 1
    public var showVoiceChat: Int = 1
    public var hudVersion: Int = 1
    public var chatVersion: Int = 1
    public var keyboardVersion: Int = 1
    public var censoredRadio: Int = 0

    public init() {}

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        resolution = try container.decodeIfPresent(Int.self, forKey: .resolution) ?? 100
        effectQuality = try container.decodeIfPresent(Int.self, forKey: .effectQuality) ?? 1
        waterQuality = try container.decodeIfPresent(Int.self, forKey: .waterQuality) ?? 0
        shadowQuality = try container.decodeIfPresent(Int.self, forKey: .shadowQuality) ?? 0
        reflectionOnCar = try container.decodeIfPresent(Int.self, forKey: .reflectionOnCar) ?? 0
        drawDistance = try container.decodeIfPresent(Int.self, forKey: .drawDistance) ?? 1
        vegetation = try container.decodeIfPresent(Int.self, forKey: .vegetation) ?? 0
        ssaa = try container.decodeIfPresent(Int.self, forKey: .ssaa) ?? 0
        fps = try container.decodeIfPresent(Int.self, forKey: .fps) ?? 60
        carControls = try container.decodeIfPresent(Int.self, forKey: .carControls) ?? 0
        carControlSensitivity = try container.decodeIfPresent(Float.self, forKey: .carControlSensitivity) ?? 1
        carCameraXSensitivity = try container.decodeIfPresent(Float.self, forKey: .carCameraXSensitivity) ?? 1
        carCameraYSensitivity = try container.decodeIfPresent(Float.self, forKey: .carCameraYSensitivity) ?? 1
        aimCameraXSensitivity = try container.decodeIfPresent(Float.self, forKey: .aimCameraXSensitivity) ?? 1
        aimCameraYSensitivity = try container.decodeIfPresent(Float.self, forKey: .aimCameraYSensitivity) ?? 1
        lookBehind = try container.decodeIfPresent(Int.self, forKey: .lookBehind) ?? 1
        effectsVolume = try container.decodeIfPresent(Int.self, forKey: .effectsVolume) ?? 100
        speakersVolume = try container.decodeIfPresent(Int.self, forKey: .speakersVolume) ?? 100
        muteMicrophone = try container.decodeIfPresent(Int.self, forKey: .muteMicrophone) ?? -1
        showSpeakers = try container.decodeIfPresent(Int.self, forKey: .showSpeakers) ?? 1
        showVoiceChat = try container.decodeIfPresent(Int.self, forKey: .showVoiceChat) ?? 1
        hudVersion = try container.decodeIfPresent(Int.self, forKey: .hudVersion) ?? 1
        chatVersion = try container.decodeIfPresent(Int.self, forKey: .chatVersion) ?? 1
        keyboardVersion = try container.decodeIfPresent(Int.self, forKey: .keyboardVersion) ?? 1
        censoredRadio = try container.decodeIfPresent(Int.self, forKey: .censoredRadio) ?? 0
    }
}

public final class SettingsStore {
    private let defaults: UserDefaults
    private let key = "black.russia.ios.game.settings"

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    public func load() -> GameSettings {
        guard let data = defaults.data(forKey: key),
              let settings = try? JSONDecoder().decode(GameSettings.self, from: data) else {
            return GameSettings()
        }
        return settings
    }

    public func save(_ settings: GameSettings) throws {
        let data = try JSONEncoder().encode(settings)
        defaults.set(data, forKey: key)
    }

    public func nativeParameters() throws -> Data {
        let settings = load()
        let parameters: [String: Any] = [
            "res": settings.resolution,
            "effect": settings.effectQuality,
            "water": settings.waterQuality,
            "shad": settings.shadowQuality,
            "refl": settings.reflectionOnCar,
            "dd": settings.drawDistance,
            "vegetation": settings.vegetation,
            "ssaa": settings.ssaa,
            "fps": settings.fps,
            "carcontrols": settings.carControls,
            "joysens": settings.carControlSensitivity,
            "camSensX": settings.carCameraXSensitivity,
            "camSensY": settings.carCameraYSensitivity,
            "aimCamSensX": settings.aimCameraXSensitivity,
            "aimCamSensY": settings.aimCameraYSensitivity,
            "lookbehind": settings.lookBehind,
            "effvolume": settings.effectsVolume,
            "speakervol": settings.speakersVolume,
            "mutemicro": settings.muteMicrophone,
            "showspeakers": settings.showSpeakers,
            "showvoicechat": settings.showVoiceChat,
            "hudVersion": settings.hudVersion,
            "chatVersion": settings.chatVersion,
            "keyboardVersion": settings.keyboardVersion,
            "censoredRadio": settings.censoredRadio
        ]
        return try JSONSerialization.data(withJSONObject: parameters)
    }
}
