import Foundation

struct APIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

extension Notification.Name {
    static let loggedOut = Notification.Name("loggedOut")
}

extension Data {
    mutating func append(_ text: String) {
        append(Data(text.utf8))
    }
}

enum API {
    static var token: String? {
        get { UserDefaults.standard.string(forKey: "token") }
        set { UserDefaults.standard.set(newValue, forKey: "token") }
    }

    static var base: URL? {
        var address = Config.baseURL.trimmingCharacters(in: .whitespaces)
        while address.hasSuffix("/") { address.removeLast() }
        return URL(string: address)
    }

    static func url(_ path: String?) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        if path.hasPrefix("http") || path.hasPrefix("file:") { return URL(string: path) }
        guard let base else { return nil }
        return URL(string: path, relativeTo: base)?.absoluteURL
    }

    static func request<T: Decodable>(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> T {
        guard let url = url("/api" + path) else { throw APIError(message: "The server address in Config.swift is not valid.") }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 20
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        return try await send(request)
    }

    static func send<T: Decodable>(_ original: URLRequest) async throws -> T {
        var request = original
        if let token {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw APIError(message: "Can't reach the notIKEA server at \(Config.baseURL). Make sure it is running and your phone is on the same Wi-Fi.")
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        if status == 401, token != nil {
            token = nil
            await MainActor.run {
                NotificationCenter.default.post(name: .loggedOut, object: nil)
            }
        }
        guard (200..<300).contains(status) else {
            let message = (try? JSONDecoder().decode([String: String].self, from: data))?["error"] ?? "Something went wrong (\(status))."
            throw APIError(message: message)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    static func createListing(fields: [String: String], photo: Data?, model: URL?) async throws -> Listing {
        guard let url = url("/api/listings") else { throw APIError(message: "The server address in Config.swift is not valid.") }
        let boundary = "notikea-\(UUID().uuidString)"
        var all = fields
        if let model, !model.isFileURL {
            all["modelRef"] = model.absoluteString
        }
        var body = Data()
        for (key, value) in all {
            body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(key)\"\r\n\r\n\(value)\r\n")
        }
        if let photo {
            body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"photo\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n")
            body.append(photo)
            body.append("\r\n")
        }
        if let model, model.isFileURL {
            body.append("--\(boundary)\r\nContent-Disposition: form-data; name=\"model\"; filename=\"model.usdz\"\r\nContent-Type: model/vnd.usdz+zip\r\n\r\n")
            body.append(try Data(contentsOf: model))
            body.append("\r\n")
        }
        body.append("--\(boundary)--\r\n")
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 300
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        return try await send(request)
    }

    static func downloadModel(_ path: String) async throws -> URL {
        guard let remote = url(path) else { throw APIError(message: "This 3D model is missing.") }
        if remote.isFileURL { return remote }
        let (temp, response) = try await URLSession.shared.download(from: remote)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw APIError(message: "Could not load the 3D model.") }
        let local = FileManager.default.temporaryDirectory.appendingPathComponent(remote.lastPathComponent)
        try? FileManager.default.removeItem(at: local)
        try FileManager.default.moveItem(at: temp, to: local)
        return local
    }
}
