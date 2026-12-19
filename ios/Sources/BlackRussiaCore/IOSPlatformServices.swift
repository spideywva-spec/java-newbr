import Foundation
#if os(iOS)
import StoreKit
import UserNotifications
#endif

public enum IOSPlatformServiceError: Error {
    case missingProduct
    case purchaseFailed
}

#if os(iOS)
@available(iOS 15.0, *)
public final class IOSStoreKitService {
    public init() {}

    public func fetchProducts(ids: Set<String>) async throws -> [Product] {
        try await Product.products(for: ids)
    }

    public func purchase(product: Product) async throws -> Bool {
        let result = try await product.purchase()
        switch result {
        case .success(let verification):
            switch verification {
            case .verified(let transaction):
                await transaction.finish()
                return true
            case .unverified:
                return false
            }
        case .pending:
            return false
        case .userCancelled:
            return false
        @unknown default:
            return false
        }
    }
}
#endif

#if os(iOS)
public final class IOSNotificationService {
    public init() {}

    public func requestAuthorization(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
        #endif
    }

    public func schedule(title: String, body: String, seconds: Double = 1) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(seconds, 1), repeats: false)
        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: content,
            trigger: trigger
        )
        UNUserNotificationCenter.current().add(request)
    }
}

public final class IOSLocalTelemetry {
    private let storageURL: URL

    public init(storageURL: URL = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("BlackRussiaTelemetry.json")) {
        self.storageURL = storageURL
    }

    public func record(_ event: [String: Any]) {
        var events = load()
        events.append(event)
        if let data = try? JSONSerialization.data(withJSONObject: events) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }

    public func load() -> [[String: Any]] {
        guard let data = try? Data(contentsOf: storageURL),
              let events = try? JSONSerialization.jsonObject(with: data) as? [[String: Any]] else {
            return []
        }
        return events
    }

    public func clear() throws {
        try? FileManager.default.removeItem(at: storageURL)
    }
}
