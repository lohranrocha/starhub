import CryptoKit
import Foundation

/// `CLAUDE.md` e `AGENTS.md`, gerados de `hub/contexto.md` (docs/arquitetura.md, seção 5.4).
public enum ContextFiles {
    public static let names = ["CLAUDE.md", "AGENTS.md"]

    public static func generate(from context: String) -> [String: String] {
        let text = context.replacingOccurrences(of: "\r\n", with: "\n")
        let body = "\n> Leia também: `hub/backlog.md` (tarefas) e `hub/decisoes.md` (decisões).\n\n" + text
        let hash = SHA256.hash(data: Data(body.utf8)).map { String(format: "%02x", $0) }.joined()
        let header = "<!-- Gerado a partir de hub/contexto.md. Não edite à mão: o gerador do StarHub "
            + "sobrescreve este arquivo. sha256:\(hash) -->\n"
        return Dictionary(uniqueKeysWithValues: names.map { ($0, header + body) })
    }
}
