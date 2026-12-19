import Foundation

public enum GameBridgeError: Error {
    case invalidPayload
}

public protocol NativeGameBridgeProtocol: AnyObject {
    func initialize(width: Int, height: Int, nick: String, parameters: Data) throws
    func resize(width: Int, height: Int)
    func step()
    func pause()
    func resume()
    func sendChatMessage(_ text: String) throws
    func sendServerCommand(_ command: String) throws
    func sendDialogResponse(dialogID: Int, buttonID: Int, listItem: Int, input: String) throws
    func requestClass(_ classID: Int) throws
    func connectServer(host: String, port: Int, nick: String) throws
    func sendJSON(guiID: Int, payload: Data) throws
    func sendTouch(action: Int, pointerID: Int, x: Int, y: Int)
}

public final class GameBridge {
    public private(set) var isInitialized = false
    private let settingsStore: SettingsStore
    private var nativeBridge: NativeGameBridgeProtocol?

    public init(settingsStore: SettingsStore = SettingsStore()) {
        self.settingsStore = settingsStore
    }

    public func attach(_ nativeBridge: NativeGameBridgeProtocol) {
        self.nativeBridge = nativeBridge
    }

    public func initialize(width: Int, height: Int, nick: String) throws {
        guard let nativeBridge else {
            throw GameBridgeError.invalidPayload
        }
        let parameters = try settingsStore.nativeParameters()
        try nativeBridge.initialize(width: width, height: height, nick: nick, parameters: parameters)
        isInitialized = true
    }

    public func resize(width: Int, height: Int) {
        nativeBridge?.resize(width: width, height: height)
    }

    public func step() {
        guard isInitialized else { return }
        nativeBridge?.step()
    }

    public func pause() {
        nativeBridge?.pause()
    }

    public func resume() {
        nativeBridge?.resume()
    }

    public func sendChatMessage(_ text: String) throws {
        guard isInitialized else { throw GameBridgeError.invalidPayload }
        try nativeBridge?.sendChatMessage(text)
    }

    public func sendServerCommand(_ command: String) throws {
        guard isInitialized else { throw GameBridgeError.invalidPayload }
        try nativeBridge?.sendServerCommand(command)
    }

    public func sendDialogResponse(dialogID: Int, buttonID: Int, listItem: Int, input: String) throws {
        guard isInitialized else { throw GameBridgeError.invalidPayload }
        try nativeBridge?.sendDialogResponse(
            dialogID: dialogID,
            buttonID: buttonID,
            listItem: listItem,
            input: input
        )
    }

    public func requestClass(_ classID: Int) throws {
        guard isInitialized else { throw GameBridgeError.invalidPayload }
        try nativeBridge?.requestClass(classID)
    }

    public func connectServer(host: String, port: Int, nick: String) throws {
        guard isInitialized else { throw GameBridgeError.invalidPayload }
        try nativeBridge?.connectServer(host: host, port: port, nick: nick)
    }

    public func sendJSON(guiID: Int, object: [String: Any]) throws {
        guard isInitialized else { throw GameBridgeError.invalidPayload }
        guard JSONSerialization.isValidJSONObject(object) else {
            throw GameBridgeError.invalidPayload
        }
        let payload = try JSONSerialization.data(withJSONObject: object)
        try nativeBridge?.sendJSON(guiID: guiID, payload: payload)
    }

    public func sendTouch(action: Int, pointerID: Int, x: Int, y: Int) {
        nativeBridge?.sendTouch(action: action, pointerID: pointerID, x: x, y: y)
    }
}
