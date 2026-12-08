# Padrões do StarHub

O StarHub é um app pessoal (um único usuário) que reúne Claude Code, Codex e Antigravity CLI (`agy`, para os modelos Gemini) em torno de projetos. Ele roda as CLIs oficiais com o login das assinaturas do usuário. Documento de referência: `docs/visao-e-especificacao-fase-1.md`.

Antes de qualquer tarefa, confira em qual fase o projeto está (`hub/contexto.md`) e não implemente nada de fases futuras sem pedido explícito.

## Regras que nunca mudam

1. **Sem API.** Nunca use chaves de API nem SDKs pagos por token das IAs. A integração é sempre pelas CLIs oficiais (`claude`, `codex`, `agy`), com o login que o usuário já fez. O Gemini CLI (`gemini`) não é usado.
2. **Nada vai para mais de uma IA por padrão.** Enviar a mesma tarefa para várias IAs só acontece na segunda opinião, com os critérios do documento.
3. **Segredos fora do repositório.** Senhas, tokens e logins das CLIs nunca são commitados nem copiados para backups. Use `.env` local e mantenha `.env` no `.gitignore`.
4. **Nada exposto na internet.** O servidor escuta só em `127.0.0.1`; o acesso de outros aparelhos é pelo `tailscale serve`, sempre com login. Nunca adicione portas públicas, túneis abertos ou CORS liberado para qualquer origem.
5. **Os arquivos são a fonte da verdade.** Tudo o que importa de um projeto fica em Markdown dentro do repositório. O SQLite é só índice e precisa poder ser reconstruído a partir dos arquivos.

## Stack

- TypeScript em modo `strict` de ponta a ponta. Nada de `any` sem comentário justificando.
- **server/**: Node LTS, Fastify, WebSocket, node-pty (terminal), better-sqlite3 (índice), simple-git.
- **web/**: React + Vite, PWA instalável, layout que funciona na tela do celular.
- **shared/**: tipos usados pelo servidor e pela interface. Contratos de mensagens WebSocket ficam aqui.
- Novas dependências precisam de justificativa curta no PR ou no commit. Prefira poucas e mantidas.

## Estrutura do repositório

```
starhub/
  server/
  web/
  shared/
  docs/
  hub/
  CLAUDE.md
  AGENTS.md
```

## Portabilidade Mac e Windows

O desenvolvimento acontece no Mac; o servidor definitivo roda no Windows (nativo ou WSL).

- Nunca escreva caminhos fixos. Use `path.join`, `os.homedir()` e a configuração `rootDir` do StarHub (padrão: `~/StarHub`).
- Nunca assuma shell Unix. Para abrir processos, use `node-pty` ou `child_process.spawn` com argumentos em array, sem montar string de comando.
- Trate fim de linha (`\r\n` e `\n`) ao ler saídas e arquivos.
- Toda feature que mexe com processos ou arquivos precisa ser pensada para os dois sistemas; registre no PR se só foi testada em um.
- A pasta raiz nunca pode ficar dentro de iCloud, OneDrive ou Google Drive. O código deve avisar se detectar isso.

## Projetos gerenciados pelo StarHub

Cada projeto vive em `<rootDir>/projetos/<nome>` e é um repositório git com:

- `hub/contexto.md`: fonte única de regras, objetivo e status.
- `hub/backlog.md`: tarefas com a IA recomendada.
- `hub/decisoes.md`: diário de decisões e resumos de sessão.
- `CLAUDE.md` (Claude Code) e `AGENTS.md` (Codex e `agy`): **gerados** a partir de `hub/contexto.md`, com o mesmo conteúdo. Não gere `GEMINI.md`: o `agy` lê `GEMINI.md` e `AGENTS.md` e duplicaria o contexto. Nunca edite à mão; o gerador sobrescreve. Coloque um cabeçalho avisando isso nos arquivos gerados.

## Como integrar uma CLI

Cada CLI é um **provedor** com a mesma interface em `server/providers/`:

- `detect()`: verifica se a CLI está instalada e retorna versão ou instrução de instalação.
- `openTerminal(projectDir)`: abre a CLI interativa num PTY na pasta do projeto (Fase 1).
- `openAcpSession(projectDir)`: abre sessão ACP (Fase 2). O `agy` tem ACP nativo (`agy acp`); Claude Code e Codex usam os adaptadores ACP oficiais.
- Fixe as versões das CLIs e dos adaptadores que foram testadas, e documente no `README`. Atualizações são feitas de propósito, nunca automáticas.

Um provedor novo não pode exigir mudança na interface: se precisar, discuta antes.

O provedor do Gemini é o `agy`, sempre com um modelo Gemini fixado (`--model gemini-…`). O `agy` também oferece modelos Claude e GPT, mas eles nunca são usados por ele: Claude e GPT entram pelas próprias CLIs.

## Sessões e terminal

- A sessão vive no servidor, não no navegador. Fechar a aba ou trocar de aparelho não pode matar o processo.
- Ao reconectar, a interface recebe o buffer recente e continua a sessão do ponto em que estava.
- Encerrar uma sessão é sempre uma ação explícita do usuário.

## Git

- Commits pequenos, mensagem em português, no imperativo (`Adiciona detecção do Antigravity CLI`).
- O "Salvar sessão" dos projetos faz commit e push; nunca force push, nunca reescrever histórico.

## Qualidade

- Testes com Vitest para regras de negócio do servidor (geração dos arquivos de contexto, detecção de CLIs, caminhos).
- Lint e typecheck sem erros antes de considerar uma tarefa pronta.
- Toda tarefa termina conferindo os critérios de aceite da fase correspondente no documento.

## Quando parar e perguntar

- Mudança que afeta segurança, autenticação ou exposição de rede.
- Qualquer coisa que exija API paga ou sair das CLIs oficiais.
- Decisão difícil de desfazer (banco, formato dos arquivos `hub/`, interface dos provedores).
- Conflito entre um pedido e estas regras.
