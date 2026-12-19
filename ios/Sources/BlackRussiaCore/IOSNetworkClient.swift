import Foundation

public struct IOSServerEntry: Codable, Equatable, Identifiable {
    public let id: Int
    public let name: String
    public let host: String
    public let port: Int
    public let online: Int
    public let maxOnline: Int

    public init(id: Int, name: String, host: String, port: Int, online: Int = 0, maxOnline: Int = 0) {
        self.id = id
        self.name = name
        self.host = host
        self.port = port
        self.online = online
        self.maxOnline = maxOnline
    }

    private enum CodingKeys: String, CodingKey {
        case id
        case name
        case host = "ip"
        case port
        case online
        case maxOnline = "maxonline"
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(Int.self, forKey: .id) ?? 0
        name = try container.decodeIfPresent(String.self, forKey: .name) ?? "Сервер"
        host = try container.decodeIfPresent(String.self, forKey: .host) ?? ""
        port = try container.decodeIfPresent(Int.self, forKey: .port) ?? 7777
        online = try container.decodeIfPresent(Int.self, forKey: .online) ?? 0
        maxOnline = try container.decodeIfPresent(Int.self, forKey: .maxOnline) ?? 0
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(host, forKey: .host)
        try container.encode(port, forKey: .port)
        try container.encode(online, forKey: .online)
        try container.encode(maxOnline, forKey: .maxOnline)
    }
}

public enum IOSNetworkError: Error {
    case invalidURL
    case requestFailed
    case invalidResponse
}

public final class IOSNetworkClient {
    private let session: URLSession
    private let primaryAPI = URL(string: "https://api.blackrussia.online/client/")
    private let backupAPI = URL(string: "https://api-backup111.blackrussia.online/client/")

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetchServers(completion: @escaping (Result<[IOSServerEntry], Error>) -> Void) {
        fetchJSON(path: "servers.json", completion: completion)
    }

    public func fetchAppConfig(completion: @escaping (Result<[String: Any], Error>) -> Void) {
        fetchObject(path: "app-config.json", completion: completion)
    }

    private func fetchServersData(
        url: URL,
        completion: @escaping (Result<[IOSServerEntry], Error>) -> Void
    ) {
        session.dataTask(with: url) { data, response, error in
            if let error {
                completion(.failure(error))
                return
            }
            guard let http = response as? HTTPURLResponse,
                  (200...299).contains(http.statusCode),
                  let data else {
                completion(.failure(IOSNetworkError.invalidResponse))
                return
            }

            do {
                let servers = try JSONDecoder().decode([IOSServerEntry].self, from: data)
                completion(.success(servers))
            } catch {
                completion(.failure(error))
            }
        }.resume()
    }

    private func fetchJSON<T: Decodable>(
        path: String,
        completion: @escaping (Result<T, Error>) -> Void
    ) {
        fetchDecodable(url: primaryAPI?.appendingPathComponent(path),
                        backup: backupAPI?.appendingPathComponent(path),
                        completion: completion)
    }

    private func fetchObject(
        path: String,
        completion: @escaping (Result<[String: Any], Error>) -> Void
    ) {
        fetchObjectURL(primaryAPI?.appendingPathComponent(path),
                       backup: backupAPI?.appendingPathComponent(path),
                       completion: completion)
    }

    private func fetchDecodable<T: Decodable>(
        url: URL?,
        backup: URL?,
        completion: @escaping (Result<T, Error>) -> Void
    ) {
        guard let url else {
            completion(.failure(IOSNetworkError.invalidURL))
            return
        }
        session.dataTask(with: url) { data, response, error in
            if let data,
               let http = response as? HTTPURLResponse,
               (200...299).contains(http.statusCode),
               let decoded = try? JSONDecoder().decode(T.self, from: data) {
                completion(.success(decoded))
                return
            }
            if let backup {
                self.fetchDecodable(url: backup, backup: nil, completion: completion)
            } else {
                completion(.failure(error ?? IOSNetworkError.requestFailed))
            }
        }.resume()
    }

    private func fetchObjectURL(
        _ url: URL?,
        backup: URL?,
        completion: @escaping (Result<[String: Any], Error>) -> Void
    ) {
        guard let url else {
            completion(.failure(IOSNetworkError.invalidURL))
            return
        }
        session.dataTask(with: url) { data, response, error in
            if let data,
               let http = response as? HTTPURLResponse,
               (200...299).contains(http.statusCode),
               let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                completion(.success(object))
                return
            }
            if let backup {
                self.fetchObjectURL(backup, backup: nil, completion: completion)
            } else {
                completion(.failure(error ?? IOSNetworkError.requestFailed))
            }
        }.resume()
    }
}
