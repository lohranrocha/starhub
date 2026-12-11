# Akale Hub

App nativo de macOS, de uso pessoal, que reúne Claude Code, Codex e Antigravity CLI (`agy`, modelos Gemini) em torno de projetos, usando só as CLIs oficiais e o login das assinaturas. Sem API, sem custo por token.

## Desenvolvimento

Requer macOS 26 ou mais novo e Xcode.

```bash
swift test                      # testes, inclusive o ciclo completo do app com CLIs falsas
swift test -c release -Xswiftc -enable-testing   # os mesmos, compilados como o app
STARHUB_REAL=1 swift test --filter clisDeVerdade   # abre as CLIs instaladas, sem enviar nada
STARHUB_SNAPSHOTS=/pasta swift test --filter imagensDasTelas   # imagens das telas
scripts/empacotar.sh            # gera o instalador em dist/
scripts/montar-app.sh --abrir   # monta "build/Akale Hub.app" e abre
```

Antes do primeiro build, aponte o sistema para o Xcode (uma vez): `sudo xcode-select -s /Applications/Xcode.app`.

**Assinatura:** em Acesso às Chaves, menu Assistente de Certificado, "Criar um Certificado", com o nome `StarHub Local`, tipo "Raiz autoassinada" e uso "Assinatura de código". Sem ele o script usa assinatura avulsa, e o macOS volta a pedir permissões a cada compilação.

## Onde está cada coisa

- `hub/contexto.md`: objetivo, regras e status. Fonte única do projeto.
- `hub/backlog.md`: tarefas da fase.
- `hub/decisoes.md`: diário de decisões.
- `docs/arquitetura.md`: como o app é construído.
- `docs/prototipo-marco-1.md`: visual aprovado.
- `docs/padroes.md`: padrões de código e segurança.
- `CLAUDE.md` e `AGENTS.md`: gerados a partir de `hub/contexto.md`. Não edite à mão.
