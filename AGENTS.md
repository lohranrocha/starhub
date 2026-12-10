<!-- Gerado a partir de hub/contexto.md. Não edite à mão: o gerador do StarHub sobrescreve este arquivo. -->

> Leia também: `hub/backlog.md` (tarefas), `hub/decisoes.md` (decisões) e `docs/padroes.md` (padrões de código).

# StarHub

## Objetivo
Reunir Claude Code, Codex e Antigravity CLI (`agy`, modelos Gemini) num app pessoal com os projetos no centro, usando só as CLIs oficiais e o login das assinaturas.

## Para quem e por quê
Para o Lohran, uso pessoal, um único usuário, sem planos de virar produto. Hoje o contexto de cada projeto fica espalhado nos chats de três empresas e é preciso repetir tudo a cada troca de IA. O StarHub guarda contexto, decisões e backlog em arquivos do próprio projeto e abre qualquer uma das três IAs na pasta certa, do Mac ou do celular. A prioridade é ter o Hub em uso o quanto antes para programar outros sistemas.

## Pronto da primeira versão (Fase 1: Esqueleto do Hub)
Marco 1 (usável no Mac) cobre os critérios 1, 2, 4 e 5. O Marco 2 cobre o resto.
- [ ] 1. Criar um projeto pela interface gera a pasta, o repositório git e os arquivos `hub/`
- [ ] 2. Abrir Claude Code, Codex e Antigravity CLI na pasta de um projeto, pelo terminal embutido
- [ ] 3. Começar uma sessão no Mac e continuar no celular, pelo Tailscale, sem perder nada
- [ ] 4. Editar `contexto.md` atualiza os arquivos de contexto das CLIs (`CLAUDE.md` e `AGENTS.md`)
- [ ] 5. O botão Salvar sessão faz commit e push no GitHub privado
- [ ] 6. O servidor sobe no Windows (nativo ou WSL), num teste rápido
- [ ] 7. Restaurar um projeto do GitHub numa pasta limpa e abrir no Hub funciona

## Regras e restrições
- **Sem API:** só as CLIs oficiais (`claude`, `codex`, `agy`) com o login das assinaturas. Nunca chaves de API nem SDKs pagos por token. O Gemini CLI (`gemini`) não é usado.
- **Gemini pelo `agy`:** sempre com um modelo Gemini fixado, nunca os modelos Claude ou GPT que o `agy` também oferece.
- **Uma IA por vez:** nada vai para mais de uma IA por padrão. Só segunda opinião, nos casos previstos.
- **Segredos fora do repositório:** senhas, tokens e logins das CLIs nunca são commitados nem vão para backup. `.env` local, sempre no `.gitignore`.
- **Nada exposto na internet:** o servidor escuta só em `127.0.0.1`; o acesso de outros aparelhos é pelo `tailscale serve`, sempre com login. Sem portas públicas, túneis abertos ou CORS liberado.
- **Arquivos são a fonte da verdade:** o que importa fica em Markdown no repositório. O SQLite é só índice e precisa poder ser reconstruído.
- **TypeScript strict de ponta a ponta:** Node LTS, Fastify com WebSocket, React com Vite, xterm.js com node-pty, SQLite, simple-git. Alternativas podem ser propostas, desde que tudo continue em TypeScript.
- **Mac e Windows desde o início:** desenvolvimento no Mac, servidor definitivo no Windows (nativo ou WSL). Sem caminhos fixos; pasta raiz configurável (padrão `~/StarHub`), nunca dentro de iCloud, OneDrive ou Google Drive.
- **Versões fixadas:** CLIs e adaptadores nas versões testadas; atualização só de propósito.
- **Só o escopo da fase atual:** nada de chat via ACP, painel de cotas ou backup na nuvem sem pedido explícito.
- **Git:** commits pequenos, em português, no imperativo. Nunca force push nem reescrever histórico.
- `CLAUDE.md` (Claude Code) e `AGENTS.md` (Codex e `agy`) são gerados a partir deste arquivo. Não edite à mão. Não existe `GEMINI.md`.
- Padrões completos de código: `docs/padroes.md`. Especificação: `docs/visao-e-especificacao-fase-1.md`.

## Roteamento
Tabela editável. O gerente só decide quando nenhuma regra se aplica.

| Tipo de tarefa | IA |
| --- | --- |
| Arquitetura, especificação, escrita, revisão de design | Claude |
| Implementação de código, testes, refatoração | Claude (Codex sem cota; volta em 10/12 como revisor de código) |
| Pesquisa, documentos longos, comparação de fontes | Gemini (pelo `agy`) |
| Revisão e segunda opinião | Uma IA diferente da que executou |

Segunda opinião: decisão difícil de desfazer; segurança, dados pessoais ou dinheiro; insegurança ou mais de um caminho razoável; duas ou três tentativas falhas; discordância de um pedido do Lohran. No máximo duas rodadas (uma no Marco 1); o gerente resume e o Lohran decide.

## Status atual
Fase 1: Esqueleto do Hub, Marco 1 (usável no Mac). Repositório no GitHub (F1-01 feita); monorepo montado (F1-04): `npm run dev` sobe servidor e interface. Maestro (F1-00) funcionando, em revisão. Pesquisa do Windows feita (F1-03): recomenda WSL2. Arquitetura (F1-02) aprovada. Protótipo das telas aprovado (F1-18, `docs/prototipo-marco-1.md`). Próxima: F1-05, configuração do Hub. O Gemini agora entra pelo Antigravity CLI (`agy`), no lugar do Gemini CLI. Codex sem cota até 10/12: todas as tarefas de implementação estão com o Claude.

## Forma de trabalhar
Misto. As IAs consultam o Lohran antes de decisões difíceis de desfazer (arquitetura, banco, formato dos arquivos `hub/`, interface dos provedores, segurança e exposição de rede) e decidem o rotineiro sozinhas, entregando para revisão depois. Ao terminar uma tarefa, a IA resume o que mudou em até 5 linhas e aponta as decisões tomadas no caminho.

**Automação:** no Claude Code, a frase "toca o backlog" faz o Claude atuar como gerente e maestro, conforme `docs/maestro.md`. Ele executa as próprias tarefas, chama Gemini (pelo `agy`) e Codex pelas CLIs em modo não interativo, commita, faz push e só para quando precisa do Lohran.
