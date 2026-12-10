import Foundation

/// Onde fica a pasta raiz do StarHub (docs/arquitetura.md, seção 2).
public struct RootLocation: Equatable, Sendable {
    public enum Source: Equatable, Sendable {
        case environment, preferences, standard
    }

    public static let environmentKey = "STARHUB_ROOT"
    public static let preferencesKey = "rootDir"

    public let url: URL
    public let source: Source

    /// `STARHUB_ROOT` vence a escolha dos Ajustes, que vence `~/StarHub`.
    public static func resolve(environment: [String: String], preference: String?, home: URL) -> RootLocation {
        if let url = absoluteURL(environment[environmentKey], home: home) {
            return RootLocation(url: url, source: .environment)
        }
        if let url = absoluteURL(preference, home: home) {
            return RootLocation(url: url, source: .preferences)
        }
        return RootLocation(url: home.appending(path: "StarHub", directoryHint: .isDirectory), source: .standard)
    }

    /// Aceita `~` e caminho absoluto; caminho relativo é ignorado.
    private static func absoluteURL(_ path: String?, home: URL) -> URL? {
        guard let path, !path.isEmpty else { return nil }
        if path == "~" { return home }
        if path.hasPrefix("~/") {
            return home.appending(path: String(path.dropFirst(2)), directoryHint: .isDirectory)
        }
        guard path.hasPrefix("/") else { return nil }
        return URL(filePath: path, directoryHint: .isDirectory)
    }
}
