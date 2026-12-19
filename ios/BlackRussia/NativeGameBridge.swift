import Foundation
import BlackRussiaCore

/// Temporary native bridge until the C++/Metal engine is ported.
/// Android JNI calls and ARM binaries are intentionally not reused.
final class NativeGameBridge: NativeGameBridgeProtocol {
    weak var statusDelegate: GameStatusDelegate?
    private let engine = BRNativeEngine()
    private let uiRouter = GameUIRouter()

    func initialize(width: Int, height: Int, nick: String, parameters: Data) throws {
        engine.initialize(withNick: nick)
        engine.setParameters(parameters)
        statusDelegate?.gameDidUpdateStatus("Загрузка серверов")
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
           let object = try? JSONSerialization.jsonObject(with: payload) as? [String: Any] {
            let guiID = Int(engine.lastPacketGuiID())
            if guiID >= 0,
               let event = uiRouter.route(screenID: guiID, object: object) {
                switch event {
                case .open(let screenID, let payload):
                    statusDelegate?.gameDidUpdateStatus("Открыт экран \(screenID)")
                    let values = payload.reduce(into: [String: Any]()) { $0[$1.key] = $1.value.base }
                    statusDelegate?.gameDidOpenScreen(screenID, payload: values)
                case .update(let screenID, let payload):
                    statusDelegate?.gameDidUpdateStatus("Обновлён экран \(screenID)")
                    let values = payload.reduce(into: [String: Any]()) { $0[$1.key] = $1.value.base }
                    statusDelegate?.gameDidUpdateScreen(screenID, payload: values)
                case .close(let screenID):
                    statusDelegate?.gameDidUpdateStatus("Закрыт экран \(screenID)")
                }
            } else if let type = object["t"] as? Int {
                statusDelegate?.gameDidUpdateStatus("Игровой пакет: \(type)")
            }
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

    func sendServerCommand(_ command: String) throws {
        _ = engine.sendServerCommand(command)
    }

    func sendDialogResponse(dialogID: Int, buttonID: Int, listItem: Int, input: String) throws {
        _ = engine.sendDialogResponse(
            withDialogID: UInt16(dialogID),
            buttonID: UInt8(buttonID),
            listItem: UInt16(listItem),
            input: input
        )
    }

    func requestClass(_ classID: Int) throws {
        _ = engine.requestClass(Int32(classID))
    }

    func connectServer(host: String, port: Int, nick: String) throws {
        _ = engine.connect(toHost: host, port: UInt16(port), nick: nick)
        statusDelegate?.gameDidUpdateStatus("Подключение: \(host):\(port)")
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
