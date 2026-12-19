import UIKit
import BlackRussiaCore

final class FeatureContainerViewController: UIViewController {
    let bridge: GameBridge

    init(bridge: GameBridge) {
        self.bridge = bridge
        super.init(nibName: nil, bundle: nil)
        modalPresentationCapturesStatusBarAppearance = true
    }

    required init?(coder: NSCoder) {
        return nil
    }

    func makePanel() -> UIView {
        let panel = UIView()
        panel.translatesAutoresizingMaskIntoConstraints = false
        panel.backgroundColor = UIColor(white: 0.07, alpha: 0.96)
        panel.layer.cornerRadius = 18
        panel.layer.borderWidth = 1
        panel.layer.borderColor = UIColor.white.withAlphaComponent(0.12).cgColor
        view.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            panel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            panel.widthAnchor.constraint(equalToConstant: 420),
            panel.heightAnchor.constraint(lessThanOrEqualToConstant: 260)
        ])
        return panel
    }

    func makeButton(_ title: String, action: Selector) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = title
        config.baseBackgroundColor = UIColor(red: 0.18, green: 0.42, blue: 0.88, alpha: 1)
        config.cornerStyle = .medium
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: action, for: .touchUpInside)
        return button
    }
}

final class RegistrationViewController: FeatureContainerViewController {
    private var model = RegistrationPacketModel()
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.text = "Регистрация"
        label.textColor = .white
        label.font = .boldSystemFont(ofSize: 22)
        return label
    }()
    private let passwordField: UITextField = {
        let field = UITextField()
        field.translatesAutoresizingMaskIntoConstraints = false
        field.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        field.textColor = .white
        field.attributedPlaceholder = NSAttributedString(
            string: "Пароль",
            attributes: [.foregroundColor: UIColor(white: 1, alpha: 0.55)]
        )
        field.isSecureTextEntry = true
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        field.leftViewMode = .always
        field.layer.cornerRadius = 10
        return field
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.3)

        let panel = makePanel()
        panel.addSubview(titleLabel)
        panel.addSubview(passwordField)
        let sexButton = makeButton("Мужской", action: #selector(selectMale))
        let continueButton = makeButton("Продолжить", action: #selector(continueRegistration))
        let closeButton = makeButton("Закрыть", action: #selector(closeScreen))
        panel.addSubview(sexButton)
        panel.addSubview(continueButton)
        panel.addSubview(closeButton)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: panel.topAnchor, constant: 24),
            titleLabel.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 24),
            passwordField.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 18),
            passwordField.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 24),
            passwordField.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -24),
            passwordField.heightAnchor.constraint(equalToConstant: 44),
            sexButton.topAnchor.constraint(equalTo: passwordField.bottomAnchor, constant: 18),
            sexButton.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 24),
            sexButton.widthAnchor.constraint(equalToConstant: 110),
            sexButton.heightAnchor.constraint(equalToConstant: 44),
            continueButton.topAnchor.constraint(equalTo: passwordField.bottomAnchor, constant: 18),
            continueButton.leadingAnchor.constraint(equalTo: sexButton.trailingAnchor, constant: 12),
            continueButton.widthAnchor.constraint(equalToConstant: 130),
            continueButton.heightAnchor.constraint(equalToConstant: 44),
            closeButton.topAnchor.constraint(equalTo: passwordField.bottomAnchor, constant: 18),
            closeButton.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -24),
            closeButton.widthAnchor.constraint(equalToConstant: 100),
            closeButton.heightAnchor.constraint(equalToConstant: 44),
            closeButton.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -24)
        ])
    }

    @objc private func selectMale() {
        model.sex = true
    }

    @objc private func continueRegistration() {
        let password = passwordField.text ?? ""
        do {
            try bridge.sendJSON(
                guiID: 38,
                object: model.outbound(type: 1, values: ["s": password, "p": password])
            )
        } catch {}
    }

    @objc private func closeScreen() {
        dismiss(animated: true)
    }
}

final class ChatViewController: FeatureContainerViewController, UITableViewDataSource {
    private var model = ChatPacketModel()
    private let tableView = UITableView()
    private let inputField: UITextField = {
        let field = UITextField()
        field.translatesAutoresizingMaskIntoConstraints = false
        field.backgroundColor = UIColor.white.withAlphaComponent(0.08)
        field.textColor = .white
        field.attributedPlaceholder = NSAttributedString(
            string: "Сообщение",
            attributes: [.foregroundColor: UIColor(white: 1, alpha: 0.55)]
        )
        field.leftView = UIView(frame: CGRect(x: 0, y: 0, width: 12, height: 1))
        field.leftViewMode = .always
        field.layer.cornerRadius = 10
        return field
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.backgroundColor = .clear
        tableView.separatorStyle = .none

        let panel = makePanel()
        panel.addSubview(tableView)
        panel.addSubview(inputField)
        let sendButton = makeButton("Отправить", action: #selector(sendMessage))
        let closeButton = makeButton("Закрыть", action: #selector(closeScreen))
        panel.addSubview(sendButton)
        panel.addSubview(closeButton)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: panel.topAnchor, constant: 12),
            tableView.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 12),
            tableView.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -12),
            tableView.bottomAnchor.constraint(equalTo: inputField.topAnchor, constant: -12),
            inputField.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 24),
            inputField.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -24),
            inputField.widthAnchor.constraint(equalToConstant: 210),
            inputField.heightAnchor.constraint(equalToConstant: 44),
            sendButton.leadingAnchor.constraint(equalTo: inputField.trailingAnchor, constant: 12),
            sendButton.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -24),
            sendButton.widthAnchor.constraint(equalToConstant: 120),
            sendButton.heightAnchor.constraint(equalToConstant: 44),
            closeButton.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -24),
            closeButton.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -24),
            closeButton.widthAnchor.constraint(equalToConstant: 90),
            closeButton.heightAnchor.constraint(equalToConstant: 44)
        ])
    }

    final class GenericFeatureViewController: FeatureContainerViewController {
        private static let names: [Int: String] = [
            1:"Пластины", 2:"Заправка", 6:"Аренда", 11:"Серверы", 13:"Уведомления",
            14:"Меню", 16:"Такси", 17:"Заказ такси", 18:"Рейтинг такси", 21:"Карта такси",
            22:"Донат", 24:"Редактор SMI", 25:"Список игроков", 27:"Радиальное меню",
            28:"Тюнинг", 30:"События", 33:"Инвентарь", 34:"Багажник", 35:"Баннер Black Pass",
            36:"Социальные действия", 37:"Автошкола", 39:"Обучение", 40:"Ранения",
            42:"Развлечения", 43:"Результат развлечений", 45:"Семья", 46:"Фракция",
            47:"Настройки", 49:"Крафт", 50:"Спавн", 52:"Соцсеть", 56:"Электрик",
            57:"Стример", 58:"Газонокосильщик", 59:"Рыбалка", 61:"YouTube",
            63:"Взаимодействие с NPC", 64:"Хэллоуин", 65:"Активные задания",
            66:"Админ-панель", 67:"Баннер SIM", 68:"Upgrade event", 69:"Подарки",
            70:"Информация", 71:"Календарь", 72:"Оценка приложения", 73:"Кейсы",
            74:"Награды BP", 75:"Tanpin", 76:"Видео", 77:"Маркетплейс",
            79:"Кликер", 81:"Модульный диалог", 82:"Рейтинг"
        ]

        override func viewDidLoad() {
            super.viewDidLoad()
            view.backgroundColor = UIColor.black.withAlphaComponent(0.35)
            let panel = makePanel()
            let label = UILabel()
            label.translatesAutoresizingMaskIntoConstraints = false
            label.textColor = .white
            label.textAlignment = .center
            label.numberOfLines = 0
            label.font = .boldSystemFont(ofSize: 20)
            label.text = "Экран не полностью перенесён"
            panel.addSubview(label)
            let close = makeButton("Закрыть", action: #selector(closeScreen))
            panel.addSubview(close)
            NSLayoutConstraint.activate([
                label.topAnchor.constraint(equalTo: panel.topAnchor, constant: 24),
                label.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 24),
                label.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -24),
                close.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 22),
                close.centerXAnchor.constraint(equalTo: panel.centerXAnchor),
                close.widthAnchor.constraint(equalToConstant: 150),
                close.heightAnchor.constraint(equalToConstant: 44),
                close.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -24)
            ])
        }

        @objc private func closeScreen() {
            dismiss(animated: true)
        }
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        model.messages.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let message = model.messages[indexPath.row]
        let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        cell.backgroundColor = .clear
        cell.textLabel?.textColor = .white
        cell.textLabel?.text = message.name.isEmpty ? message.text : "\(message.name): \(message.text)"
        cell.detailTextLabel?.text = nil
        return cell
    }

    @objc private func sendMessage() {
        guard let text = inputField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return }
        do {
            try bridge.sendChatMessage(text)
            model.apply(payload: model.sendPayload(text: text))
            inputField.text = nil
            tableView.reloadData()
        } catch {}
    }

    @objc private func closeScreen() {
        dismiss(animated: true)
    }
}
