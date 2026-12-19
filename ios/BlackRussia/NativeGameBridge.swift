import Foundation
import BlackRussiaCore

/// Temporary native bridge until the C++/Metal engine is ported.
/// Android JNI calls and ARM binaries are intentionally not reused.
final class NativeGameBridge: NativeGameBridgeProtocol {
    weak var statusDelegate: GameStatusDelegate?
    private let engine = BRNativeEngine()

    func initialize(width: Int, height: Int, nick: String, parameters: Data) throws {
        engine.initialize(withNick: nick)
        engine.setParameters(parameters)
        engine.connect(toHost: "94.198.51.12", port: 2603, nick: nick)
        statusDelegate?.gameDidUpdateStatus("Подключение: 94.198.51.12:2603")
    }

    func resize(width: Int, height: Int) {
        statusDelegate?.gameDidUpdateStatus("Viewport: \(width)x\(height)")
    }

    func step() {
        engine.step()
        if engine.isConnected() {
            statusDelegate?.gameDidUpdateStatus("Сервер подключен")
        }
        if let payload = engine.lastPacketPayload(),
           let object = try? JSONSerialization.jsonObject(with: payload) as? [String: Any],
           let type = object["t"] as? Int {
            statusDelegate?.gameDidUpdateStatus("Игровой пакет: \(type)")
        }
    }

    func pause() {
        engine.pause()
    }

    func resume() {
        engine.resume()
    }

    func sendChatMessage(_ text: String) throws {
        engine.sendChatMessage(text)
        statusDelegate?.gameDidUpdateStatus("Chat: \(text)")
    }

    func sendJSON(guiID: Int, payload: Data) throws {
        engine.sendJSON(withGuiID: Int32(guiID), payload: payload)
        statusDelegate?.gameDidUpdateStatus("GUI \(guiID): JSON received")
    }

    func sendTouch(action: Int, pointerID: Int, x: Int, y: Int) {
        engine.sendTouch(
            withAction: Int32(action),
            pointerID: Int32(pointerID),
            x: Int32(x),
            y: Int32(y)
        )
    }
}
