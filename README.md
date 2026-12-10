# StarHub

App pessoal que reúne Claude Code, Codex e Gemini CLI em torno de projetos, usando só as CLIs oficiais e o login das assinaturas. Sem API, sem custo por token.

**Status:** Fase 1 (Esqueleto do Hub), ainda sem código. A instalação será documentada aqui na tarefa F1-14.

## Onde está cada coisa

- `hub/contexto.md`: objetivo, regras e status. Fonte única do projeto.
- `hub/backlog.md`: tarefas da fase, com a IA recomendada para cada uma.
- `hub/decisoes.md`: diário de decisões.
- `docs/visao-e-especificacao-fase-1.md`: visão e especificação da Fase 1.
- `docs/padroes.md`: padrões de código, segurança e portabilidade.
- `CLAUDE.md`, `AGENTS.md`, `GEMINI.md`: gerados a partir de `hub/contexto.md`. Não edite à mão.

## Desenvolvimento

Requer Node 24 (`.nvmrc`).

```bash
npm install
npm run dev        # servidor em 127.0.0.1:4310 e interface em http://localhost:5173
npm run lint && npm run typecheck && npm test
npm run build && npm start   # produção: tudo em http://127.0.0.1:4310
```
