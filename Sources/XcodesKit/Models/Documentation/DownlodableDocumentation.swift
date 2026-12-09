import Foundation

public struct DownloadableDocumentationIndex: Decodable, Sendable {
    public let otherDownloadables: [OtherDownloadable]?
    public let xcodeToOtherDownloadablesMappings: [XcodeToOtherDownloadablesMapping]?

    public var documentation: [DownloadableDocumentation] {
        let documentationAssetType = "developerDocumentation"
        let mappings = (xcodeToOtherDownloadablesMappings ?? []).filter { $0.assetType == documentationAssetType }

        return (otherDownloadables ?? [])
            .filter { $0.assetType == documentationAssetType }
            .map { downloadable in
                let xcodeVersions = mappings
                    .filter { $0.assetBuildUpdate == downloadable.assetBuildUpdate }
                    .compactMap(\.xcodeVersion)
                return DownloadableDocumentation(
                    identifier: downloadable.identifier,
                    name: downloadable.name,
                    build: downloadable.assetBuildUpdate,
                    fileSize: downloadable.fileSizeBytes,
                    xcodeVersions: xcodeVersions
                )
            }
            .sorted { $0.build.compare($1.build, options: .numeric) == .orderedDescending }
    }
}

public extension DownloadableDocumentationIndex {
    struct OtherDownloadable: Decodable, Sendable {
        public let assetType: String
        public let identifier: String
        public let name: String
        public let assetBuildUpdate: String
        public let fileSizeBytes: Int?
    }

    struct XcodeToOtherDownloadablesMapping: Decodable, Sendable {
        public let assetType: String
        public let assetBuildUpdate: String
        public let xcodeVersion: String?
    }
}

public struct DownloadableDocumentation: Hashable, Sendable {
    public let identifier: String
    public let name: String
    public let build: String
    public let fileSize: Int?
    public let xcodeVersions: [String]
}

public struct DocumentationAsset: Codable, Hashable, Sendable {
    public let build: String
    public let osVersion: String
    public let xcodeVersion: String?
    public let downloadSize: Int
    public let unarchivedSize: Int?
    public let baseURL: URL
    public let relativePath: String

    public var downloadURL: URL {
        baseURL.appendingPathComponent(relativePath)
    }

    public enum CodingKeys: String, CodingKey {
        case build = "Build"
        case osVersion = "OSVersion"
        case xcodeVersion = "XcodeVersion"
        case downloadSize = "_DownloadSize"
        case unarchivedSize = "_UnarchivedSize"
        case baseURL = "__BaseURL"
        case relativePath = "__RelativePath"
    }
}
