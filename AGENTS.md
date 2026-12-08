<!-- Gerado a partir de hub/contexto.md. Não edite à mão: o gerador do StarHub sobrescreve este arquivo. -->

> Leia também: `hub/backlog.md` (tarefas), `hub/decisoes.md` (decisões) e `docs/padroes.md` (padrões de código).

# StarHub

## Objetivo
Reunir Claude Code, Codex e Gemini CLI num app pessoal com os projetos no centro, usando só as CLIs oficiais e o login das assinaturas.

## Para quem e por quê
Para o Lohran, uso pessoal, um único usuário, sem planos de virar produto. Hoje o contexto de cada projeto fica espalhado nos chats de três empresas e é preciso repetir tudo a cada troca de IA. O StarHub guarda contexto, decisões e backlog em arquivos do próprio projeto e abre qualquer uma das três IAs na pasta certa, do Mac ou do celular.

## Pronto da primeira versão (Fase 1: Esqueleto do Hub)
- [ ] Criar um projeto pela interface gera a pasta, o repositório git e os arquivos `hub/`
- [ ] Abrir Claude Code, Codex e Gemini CLI na pasta de um projeto, pelo terminal embutido
- [ ] Começar uma sessão no Mac e continuar no celular, pelo Tailscale, sem perder nada
- [ ] Editar `contexto.md` atualiza os três arquivos de contexto das CLIs
- [ ] O botão Salvar sessão faz commit e push no GitHub privado
- [ ] O servidor sobe no Windows (nativo ou WSL), num teste rápido
- [ ] Restaurar um projeto do GitHub numa pasta limpa e abrir no Hub funciona

## Regras e restrições
- **Sem API:** só as CLIs oficiais (`claude`, `codex`, `gemini`) com o login das assinaturas. Nunca chaves de API nem SDKs pagos por token.
- **Uma IA por vez:** nada vai para mais de uma IA por padrão. Só segunda opinião, nos casos previstos.
- **Segredos fora do repositório:** senhas, tokens e logins das CLIs nunca são commitados nem vão para backup. `.env` local, sempre no `.gitignore`.
- **Nada exposto na internet:** o servidor escuta só na rede local e no Tailscale, sempre com login. Sem portas públicas, túneis abertos ou CORS liberado.
- **Arquivos são a fonte da verdade:** o que importa fica em Markdown no repositório. O SQLite é só índice e precisa poder ser reconstruído.
- **TypeScript strict de ponta a ponta:** Node LTS, Fastify com WebSocket, React com Vite, xterm.js com node-pty, SQLite, simple-git. Alternativas podem ser propostas, desde que tudo continue em TypeScript.
- **Mac e Windows desde o início:** desenvolvimento no Mac, servidor definitivo no Windows (nativo ou WSL). Sem caminhos fixos; pasta raiz configurável (padrão `~/StarHub`), nunca dentro de iCloud, OneDrive ou Google Drive.
- **Versões fixadas:** CLIs e adaptadores nas versões testadas; atualização só de propósito.
- **Só o escopo da fase atual:** nada de chat via ACP, gerente, roteamento automático, painel de cotas ou backup na nuvem sem pedido explícito.
- **Git:** commits pequenos, em português, no imperativo. Nunca force push nem reescrever histórico.
- `CLAUDE.md`, `AGENTS.md` e `GEMINI.md` são gerados a partir deste arquivo. Não edite à mão.
- Padrões completos de código: `docs/padroes.md`. Especificação: `docs/visao-e-especificacao-fase-1.md`.

## Roteamento
Tabela editável. O gerente só decide quando nenhuma regra se aplica.

| Tipo de tarefa | IA |
| --- | --- |
| Arquitetura, especificação, escrita, revisão de design | Claude |
| Implementação de código, testes, refatoração | Codex |
| Pesquisa, documentos longos, comparação de fontes | Gemini |
| Revisão e segunda opinião | Uma IA diferente da que executou |

Segunda opinião: decisão difícil de desfazer; segurança, dados pessoais ou dinheiro; insegurança ou mais de um caminho razoável; duas ou três tentativas falhas; discordância de um pedido do Lohran. No máximo duas rodadas; o gerente resume e o Lohran decide.

## Status atual
Fase 1: Esqueleto do Hub. Repositório no GitHub privado (F1-01 feita); nenhum código ainda. Em andamento: F1-02 (arquitetura, Claude) e F1-03 (pesquisa do Windows, Gemini), com briefings em `docs/briefings/`.

## Forma de trabalhar
Misto. As IAs consultam o Lohran antes de decisões difíceis de desfazer (arquitetura, banco, formato dos arquivos `hub/`, interface dos provedores, segurança e exposição de rede) e decidem o rotineiro sozinhas, entregando para revisão depois. Ao terminar uma tarefa, a IA resume o que mudou em até 5 linhas e aponta as decisões tomadas no caminho.
