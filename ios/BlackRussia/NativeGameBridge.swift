import Foundation
import BlackRussiaCore

/// Temporary native bridge until the C++/Metal engine is ported.
/// Android JNI calls and ARM binaries are intentionally not reused.
final class NativeGameBridge: NativeGameBridgeProtocol {
    weak var statusDelegate: GameStatusDelegate?

    func initialize(width: Int, height: Int, nick: String, parameters: Data) throws {
        statusDelegate?.gameDidUpdateStatus("iOS engine initialized: \(width)x\(height)")
    }

    func resize(width: Int, height: Int) {
        statusDelegate?.gameDidUpdateStatus("Viewport: \(width)x\(height)")
    }

    func step() {}
    func pause() {}
    func resume() {}

    func sendChatMessage(_ text: String) throws {
        statusDelegate?.gameDidUpdateStatus("Chat: \(text)")
    }

    func sendJSON(guiID: Int, payload: Data) throws {
        statusDelegate?.gameDidUpdateStatus("GUI \(guiID): JSON received")
    }

    func sendTouch(action: Int, pointerID: Int, x: Int, y: Int) {}
}
