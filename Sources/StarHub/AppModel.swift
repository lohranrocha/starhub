import Foundation
import Observation
import StarHubCore

@MainActor @Observable
final class AppModel {
    private(set) var root: RootLocation
    private(set) var config = HubConfig()
    private(set) var warnings: [String] = []

    private let home = FileManager.default.homeDirectoryForCurrentUser

    init() {
        root = Self.resolveRoot(home: home)
        reload()
    }

    /// `nil` volta para a pasta padrão.
    func chooseRoot(_ url: URL?) {
        UserDefaults.standard.set(url?.path(percentEncoded: false), forKey: RootLocation.preferencesKey)
        root = Self.resolveRoot(home: home)
        reload()
    }

    private static func resolveRoot(home: URL) -> RootLocation {
        RootLocation.resolve(
            environment: ProcessInfo.processInfo.environment,
            preference: UserDefaults.standard.string(forKey: RootLocation.preferencesKey),
            home: home
        )
    }

    private func reload() {
        warnings = []
        if let service = SyncedFolder.service(containing: root.url, home: home) {
            warnings.append("A pasta do StarHub está em \(service). Escolha outra nos Ajustes (⌘,): quem sincroniza é o GitHub.")
        }
        do {
            config = try HubConfig.load(root: root.url)
        } catch {
            config = HubConfig()
            warnings.append("\(error.message) O app está usando os valores padrão e não alterou o arquivo.")
        }
    }
}
