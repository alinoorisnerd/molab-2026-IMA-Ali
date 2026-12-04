import Foundation

struct APIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

private struct ErrorBody: Decodable {
    let error: String
}

enum API {
    static var isDemo: Bool {
        UserDefaults.standard.bool(forKey: "demoMode")
    }

    static var baseURL: String {
        let saved = (UserDefaults.standard.string(forKey: "serverURL") ?? "").trimmingCharacters(in: .whitespaces)
        let address = saved.isEmpty ? "http://localhost:3000" : saved
        return address.hasSuffix("/") ? String(address.dropLast()) : address
    }

    static func url(_ path: String?) -> URL? {
        guard let path else { return nil }
        if path.hasPrefix("file:") || path.hasPrefix("http") {
            return URL(string: path)
        }
        return URL(string: baseURL + path)
    }

    static func makeRequest(_ path: String, method: String) throws -> URLRequest {
        guard let url = URL(string: baseURL + "/api" + path) else {
            throw APIError(message: "The server address is not valid.")
        }
        var request = URLRequest(url: url)
        request.httpMethod = method
        if let token = UserDefaults.standard.string(forKey: "token"), !token.isEmpty {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        return request
    }

    static func request<T: Decodable>(_ path: String, method: String = "GET", body: [String: Any]? = nil) async throws -> T {
        if isDemo {
            try await Task.sleep(for: .milliseconds(250))
            let data = try await MainActor.run { try DemoStore.shared.handle(path, method: method, body: body) }
            return try JSONDecoder().decode(T.self, from: data)
        }
        var request = try makeRequest(path, method: method)
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }
        let (data, response) = try await URLSession.shared.data(for: request)
        return try decode(data, response)
    }

    static func decode<T: Decodable>(_ data: Data, _ response: URLResponse) throws -> T {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 500
        if status >= 400 {
            let message = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error ?? "Something went wrong."
            throw APIError(message: message)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    static func createListing(fields: [String: String], photo: Data?, model: URL?) async throws -> Listing {
        if isDemo {
            try await Task.sleep(for: .milliseconds(400))
            return try await MainActor.run { try DemoStore.shared.addListing(fields: fields, photo: photo, model: model) }
        }
        var request = try makeRequest("/listings", method: "POST")
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        var body = Data()
        for (key, value) in fields {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"\(key)\"\r\n\r\n\(value)\r\n".utf8))
        }
        if let photo {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"photo\"; filename=\"photo.jpg\"\r\nContent-Type: image/jpeg\r\n\r\n".utf8))
            body.append(photo)
            body.append(Data("\r\n".utf8))
        }
        if let model, model.isFileURL, let file = try? Data(contentsOf: model) {
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"model\"; filename=\"model.usdz\"\r\nContent-Type: model/vnd.usdz+zip\r\n\r\n".utf8))
            body.append(file)
            body.append(Data("\r\n".utf8))
        }
        body.append(Data("--\(boundary)--\r\n".utf8))
        let (data, response) = try await URLSession.shared.upload(for: request, from: body)
        return try decode(data, response)
    }

    static func downloadModel(_ remote: URL) async throws -> URL {
        if remote.isFileURL {
            return remote
        }
        let (temporary, _) = try await URLSession.shared.download(from: remote)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".usdz")
        try FileManager.default.moveItem(at: temporary, to: file)
        return file
    }
}
