import Foundation

/// How copied files are kept: one file URL per line in `rawData`, and one
/// name per line in `textContent`. A single file looks as it always has.
enum CopiedFiles {
    static func encode(_ urls: [URL]) -> (rawData: Data, names: String) {
        (Data(urls.map(\.absoluteString).joined(separator: "\n").utf8),
         urls.map(\.lastPathComponent).joined(separator: "\n"))
    }

    static func decode(_ rawData: Data) -> [URL] {
        String(decoding: rawData, as: UTF8.self)
            .split(separator: "\n")
            .compactMap { URL(string: String($0)) }
    }
}
