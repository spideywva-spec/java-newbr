import UIKit
import MetalKit
import BlackRussiaCore

protocol GameStatusDelegate: AnyObject {
    func gameDidUpdateStatus(_ status: String)
    func gameDidOpenScreen(_ screenID: Int, payload: [String: Any]?)
    func gameDidUpdateScreen(_ screenID: Int, payload: [String: Any]?)
}

final class GameViewController: UIViewController, GameStatusDelegate, MTKViewDelegate, UITextFieldDelegate {
    private let bridge = GameBridge()
    private let nativeBridge = NativeGameBridge()
    private var displayLink: CADisplayLink?
    private let metalView = MTKView()
    private var hasPresentedServerSelection = false
    private let chatField: UITextField = {
        let field = UITextField()
        field.translatesAutoresizingMaskIntoConstraints = false
        field.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        field.textColor = .white
        field.tintColor = .white
        field.attributedPlaceholder = NSAttributedString(
            string: "Чат",
            attributes: [.foregroundColor: UIColor(white: 1, alpha: 0.6)]
        )
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        field.leftViewMode = .always
        field.layer.cornerRadius = 12
        field.returnKeyType = .send
        field.autocorrectionType = .no
        return field
    }()

    private let statusLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textAlignment = .center
        label.numberOfLines = 0
        label.textColor = .white
        label.font = .monospacedSystemFont(ofSize: 16, weight: .semibold)
        return label
    }()

    override var prefersStatusBarHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureMetalView()
        view.addSubview(statusLabel)
        chatField.delegate = self
        view.addSubview(chatField)

        NSLayoutConstraint.activate([
            statusLabel.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -24),
            statusLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            chatField.leadingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.leadingAnchor, constant: 16),
            chatField.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -12),
            chatField.widthAnchor.constraint(equalToConstant: 280),
            chatField.heightAnchor.constraint(equalToConstant: 44)
        ])

        nativeBridge.statusDelegate = self
        bridge.attach(nativeBridge)

        do {
            try bridge.initialize(
                width: Int(view.bounds.width * view.contentScaleFactor),
                height: Int(view.bounds.height * view.contentScaleFactor),
                nick: "Player"
            )
        } catch {
            statusLabel.text = "Не удалось инициализировать iOS-движок"
        }

        displayLink = CADisplayLink(target: self, selector: #selector(stepGame))
        displayLink?.preferredFramesPerSecond = 60
        displayLink?.add(to: .main, forMode: .common)
    }

    private func configureMetalView() {
        metalView.translatesAutoresizingMaskIntoConstraints = false
        metalView.device = MTLCreateSystemDefaultDevice()
        metalView.delegate = self
        metalView.enableSetNeedsDisplay = false
        metalView.framebufferOnly = false
        metalView.clearColor = MTLClearColor(red: 0.02, green: 0.02, blue: 0.025, alpha: 1)
        metalView.isPaused = false
        view.addSubview(metalView)
        view.sendSubviewToBack(metalView)

        NSLayoutConstraint.activate([
            metalView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            metalView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            metalView.topAnchor.constraint(equalTo: view.topAnchor),
            metalView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    @objc private func stepGame() {
        bridge.step()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        bridge.resize(
            width: Int(view.bounds.width * view.contentScaleFactor),
            height: Int(view.bounds.height * view.contentScaleFactor)
        )
        bridge.resume()
        displayLink?.isPaused = false
        if !hasPresentedServerSelection {
            hasPresentedServerSelection = true
            let controller = ServerSelectionViewController(bridge: bridge)
            controller.modalPresentationStyle = .overFullScreen
            present(controller, animated: true)
        }
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: nil) { [weak self] _ in
            guard let self else { return }
            let scale = self.view.contentScaleFactor
            self.bridge.resize(width: Int(size.width * scale), height: Int(size.height * scale))
        }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        sendTouches(touches, action: 0)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        sendTouches(touches, action: 2)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        sendTouches(touches, action: 1)
    }

    private func sendTouches(_ touches: Set<UITouch>, action: Int) {
        for (index, touch) in touches.enumerated() {
            let point = touch.location(in: view)
            bridge.sendTouch(
                action: action,
                pointerID: index,
                x: Int(point.x),
                y: Int(point.y)
            )
        }
    }

    func gameDidUpdateStatus(_ status: String) {
        statusLabel.text = status
    }

    func gameDidOpenScreen(_ screenID: Int, payload: [String: Any]?) {
        presentFeatureScreen(screenID, payload: payload)
    }

    func gameDidUpdateScreen(_ screenID: Int, payload: [String: Any]?) {
        presentFeatureScreen(screenID, payload: payload)
    }

    private func presentFeatureScreen(_ screenID: Int, payload: [String: Any]?) {
        if presentedViewController != nil {
            return
        }
        if screenID == 38 {
            let controller = RegistrationViewController(bridge: bridge)
            controller.modalPresentationStyle = .overFullScreen
            present(controller, animated: true)
        } else if screenID == 80 {
            let controller = ChatViewController(bridge: bridge)
            controller.modalPresentationStyle = .overFullScreen
            present(controller, animated: true)
        } else {
            let controller = GenericFeatureViewController(
                bridge: bridge,
                screenID: screenID,
                payload: payload
            )
            controller.modalPresentationStyle = .overFullScreen
            present(controller, animated: true)
        }
    }

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if let message = textField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
           !message.isEmpty {
            do {
                try bridge.sendChatMessage(message)
                textField.text = nil
            } catch {
                statusLabel.text = "Не удалось отправить сообщение"
            }
        }
        textField.resignFirstResponder()
        return true
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        bridge.pause()
        displayLink?.isPaused = true
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        bridge.resize(width: Int(size.width), height: Int(size.height))
    }

    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let commandQueue = view.device?.makeCommandQueue(),
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let passDescriptor = view.currentRenderPassDescriptor else {
            return
        }

        let encoder = commandBuffer.makeRenderCommandEncoder(descriptor: passDescriptor)
        encoder?.endEncoding()
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
}
