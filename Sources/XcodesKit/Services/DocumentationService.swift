import Foundation
import JWTKit

public extension URL {
    static let mobileAssets = URL(string: "https://gdmf.apple.com/v2/assets")!
}

public struct DocumentationService: Sendable {
    public typealias LoadData = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    public static let assetType = "com.apple.MobileAsset.AppleDeveloperDocumentation"
    public static let assetAudience = "02d8e57e-dd1c-4090-aa50-b4ed2aef0062"

    private let loadData: LoadData

    public init(urlSession: URLSession = URLSession(configuration: .ephemeral)) {
        self.init(loadData: { try await urlSession.data(for: $0) })
    }

    public init(loadData: @escaping LoadData) {
        self.loadData = loadData
    }

    public func downloadableDocumentation() async throws -> [DownloadableDocumentation] {
        let (data, _) = try await loadData(URLRequest(url: .downloadableRuntimes))
        return try PropertyListDecoder().decode(DownloadableDocumentationIndex.self, from: data).documentation
    }

    public func assets(forBuild build: String) async throws -> [DocumentationAsset] {
        var request = URLRequest(url: .mobileAssets)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(AssetsRequest(requestedBuild: build))

        let (data, response) = try await loadData(request)
        let token = String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
        let tokenData = Data(token.utf8)
        let parser = DefaultJWTParser()

        if let response = response as? HTTPURLResponse, response.statusCode != 200 {
            let message = try? parser.parse(tokenData, as: AssetsErrorResponse.self).payload.message
            throw XcodesKitError("Failed to load documentation assets for \(build): \(message ?? "HTTP \(response.statusCode)")")
        }

        return try parser.parse(tokenData, as: AssetsResponse.self).payload.assets
    }
}

private struct AssetsRequest: Encodable {
    let clientVersion = 2
    let assetType = DocumentationService.assetType
    let assetAudience = DocumentationService.assetAudience
    let requestedBuild: String

    enum CodingKeys: String, CodingKey {
        case clientVersion = "ClientVersion"
        case assetType = "AssetType"
        case assetAudience = "AssetAudience"
        case requestedBuild = "RequestedBuild"
    }
}

private struct AssetsResponse: JWTPayload {
    let assets: [DocumentationAsset]

    enum CodingKeys: String, CodingKey {
        case assets = "Assets"
    }

    func verify(using algorithm: some JWTAlgorithm) async throws {}
}

private struct AssetsErrorResponse: JWTPayload {
    let message: String?

    enum CodingKeys: String, CodingKey {
        case message = "Message"
    }

    func verify(using algorithm: some JWTAlgorithm) async throws {}
}
