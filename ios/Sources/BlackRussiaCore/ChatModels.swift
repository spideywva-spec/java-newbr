import Foundation

public enum ChatMessageType: Int, Codable {
    case mine = 1
    case enemy = 2
    case middle = 3
}

public struct ChatMessage: Codable, Equatable, Identifiable {
    public let id: UUID
    public let text: String
    public let name: String
    public let type: ChatMessageType

    public init(
        id: UUID = UUID(),
        text: String,
        name: String = "",
        type: ChatMessageType = .mine
    ) {
        self.id = id
        self.text = text
        self.name = name
        self.type = type
    }

    private enum CodingKeys: String, CodingKey {
        case text
        case name
        case type
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = UUID()
        text = try container.decodeIfPresent(String.self, forKey: .text) ?? ""
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? ""
        type = ChatMessageType(
            rawValue: try container.decodeIfPresent(Int.self, forKey: .type) ?? 1
        ) ?? .mine
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(text, forKey: .text)
        try container.encode(name, forKey: .name)
        try container.encode(type.rawValue, forKey: .type)
    }
}

public struct ChatPacketModel: Equatable {
    public private(set) var timerSeconds: Int
    public private(set) var messages: [ChatMessage]

    public init(timerSeconds: Int = 0, messages: [ChatMessage] = []) {
        self.timerSeconds = timerSeconds
        self.messages = messages
    }

    public mutating func apply(payload: [String: Any]) {
        timerSeconds = payload["sec"] as? Int ?? timerSeconds
        if let rawMessages = payload["tx"] as? [[String: Any]] {
            messages = rawMessages.map { item in
                let type = ChatMessageType(rawValue: item["type"] as? Int ?? 1) ?? .mine
                return ChatMessage(
                    text: item["text"] as? String ?? "",
                    name: item["name"] as? String ?? "",
                    type: type
                )
            }
        } else if (payload["t"] as? Int) == 2,
                  let text = payload["tx"] as? String {
            messages.append(ChatMessage(text: text, type: .mine))
        }
    }

    public func sendPayload(text: String) -> [String: Any] {
        ["t": 2, "tx": text]
    }

    public func votePayload() -> [String: Any] {
        ["t": 1]
    }
}
