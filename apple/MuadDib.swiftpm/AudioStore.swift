import Foundation
import CryptoKit

actor AudioStore {
    private let folder: URL
    private let hashes: [String:String]
    private let fetch: @Sendable (URL) async throws -> Data

    init(hashes: [String:String], folder: URL? = nil,
         fetch: (@Sendable (URL) async throws -> Data)? = nil) {
        self.hashes = hashes
        self.folder = folder ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("PracticeReferences", isDirectory: true)
        let session = URLSession(configuration: .ephemeral)
        self.fetch = fetch ?? { url in
            let (data, response) = try await session.data(for: URLRequest(url: url, timeoutInterval: 15))
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  response.url == url, data.count <= 1_048_576 else { throw URLError(.badServerResponse) }
            return data
        }
    }

    static func source(_ id: String) throws -> URL {
        let path: String
        if id.range(of: "^CCE_([1-9]|1[0-9]|20)$", options: .regularExpression) != nil {
            path = "dune-part-two/misc"
        } else if id.range(of: "^(MISC|SC[0-9]+)_[A-Z0-9]+_DUNE2_[0-9]+[A-Z]?$", options: .regularExpression) != nil {
            path = "dune-part-two/walla"
        } else if id.range(of: "^GROUP_ROYALTYADR_([1-9]|1[0-7])$", options: .regularExpression) != nil {
            path = "dune"
        } else if id.range(of: "^[A-Z][A-Z0-9]*_DUNE2?_[0-9]+[A-Z]?$", options: .regularExpression) != nil {
            path = id.contains("_DUNE2_") ? "dune-part-two" : "dune"
        } else { throw URLError(.badURL) }
        guard let url = URL(string: "https://dedalvs.com/work/\(path)/audio/\(id).mp3") else {
            throw URLError(.badURL)
        }
        return url
    }

    private func verified(_ data: Data, _ id: String) -> Bool {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() == hashes[id]
    }

    private func saved(_ id: String) -> Data? {
        guard hashes[id] != nil, (try? Self.source(id)) != nil,
              let data = try? Data(contentsOf: folder.appendingPathComponent(id + ".mp3")),
              verified(data,id) else { return nil }
        return data
    }

    func available() -> Set<String> { Set(hashes.keys.filter { saved($0) != nil }) }

    func load(_ id: String, save: Bool = false) async throws -> Data {
        guard hashes[id] != nil else { throw URLError(.badURL) }
        if let data = saved(id) { return data }
        let url = try Self.source(id)
        let data = try await fetch(url)
        try Task.checkCancellation()
        guard verified(data,id) else { throw URLError(.cannotDecodeContentData) }
        if save {
            var directory = folder
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try directory.setResourceValues(values)
            try data.write(to: directory.appendingPathComponent(id + ".mp3"), options: .atomic)
        }
        return data
    }

    func remove() throws {
        if FileManager.default.fileExists(atPath: folder.path) { try FileManager.default.removeItem(at: folder) }
    }
}
