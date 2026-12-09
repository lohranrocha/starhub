# Backlog do StarHub

Status possíveis: `a fazer`, `em andamento`, `bloqueada`, `revisão`, `feita`.

## Fase 1: Esqueleto do Hub

A Fase 1 está dividida em dois marcos. O objetivo é usar o Hub o quanto antes para programar outros sistemas.

### Marco 1: usável no Mac

Pronto quando, no navegador do Mac: criar um projeto gera pasta, git e `hub/`; as três CLIs abrem pelo terminal embutido; editar `contexto.md` atualiza `CLAUDE.md` e `AGENTS.md`; Salvar sessão faz commit e push.

| ID | Tarefa | IA | Motivo | Aceite | Status |
| --- | --- | --- | --- | --- | --- |
| F1-00 | Montar o maestro: o Claude Code toca o backlog e chama Gemini e Codex pelas CLIs em modo não interativo (`docs/maestro.md`, frase "toca o backlog") | Gerente + você | automação do processo; você testa | ao ouvir "toca o backlog", o Claude Code executa a F1-03 pelo Gemini sem você colar nada, commita, faz push e para no ponto certo | revisão |
| F1-01 | Criar o repositório privado `starhub` no GitHub e fazer o primeiro push | Você | precisa da sua conta | `main` no GitHub com os commits iniciais | feita |
| F1-02 | Definir a arquitetura da Fase 1: módulos, interface dos provedores, contratos WebSocket, formato dos arquivos `hub/` e interface mínima do Marco 1 (versão 2, depois da crítica do Gemini) | Claude | arquitetura; difícil de desfazer, pede segunda opinião do Gemini (era Codex) | `docs/arquitetura.md` aprovado por você, com a crítica do Gemini resumida em `decisoes.md` | feita |
| F1-03 | Pesquisar o Windows: node-pty e ferramentas de compilação; Claude Code, Codex e Gemini CLI no Windows nativo e no WSL; versões a fixar | Gemini | pesquisa; também alimenta a arquitetura e é o primeiro teste do maestro | `docs/pesquisa-windows.md` com recomendação (nativo ou WSL), passos de instalação e versões | feita |
| F1-18 | Protótipo das telas do Marco 1 no Paper, via MCP, a partir da seção 8 de `docs/arquitetura.md`: componentes, todas as telas e o fluxo completo. Sempre 3 direções visuais; cada ajuste mostra o antes e o depois | Gemini | design pelo `agy` com o MCP do Paper, por decisão sua (a tabela indicaria Claude); se o Paper não funcionar no `agy`, volta para o Claude | uma direção escolhida por você, com componentes e telas no Paper; resumo e decisões em `docs/` | a fazer (briefing em `docs/briefings/F1-18.md`) |
| F1-04 | Montar o monorepo: workspaces `server/`, `web/`, `shared/`; TypeScript strict; lint, typecheck e Vitest; scripts `dev` e `build` | Claude | implementação (era Codex) | `npm run dev` sobe servidor e interface no Mac; lint e typecheck sem erros | a fazer |
| F1-05 | Configuração do Hub: `rootDir` (padrão `~/StarHub`), configurações em `~/StarHub/config`, aviso se a pasta estiver em iCloud, OneDrive ou Google Drive | Claude | implementação (era Codex) | testes Vitest cobrem caminhos de Mac e Windows e a detecção de pasta sincronizada | a fazer |
| F1-06 | Login por senha única (hash, cookie httpOnly, limite de tentativas); no Marco 1 o servidor escuta só em localhost | Claude | implementação (era Codex); segurança, pede segunda opinião do Gemini | sem login, rotas e WebSocket respondem 401; revisão do Gemini registrada em `decisoes.md` | a fazer |
| F1-07 | Projetos: criar, listar e abrir. Criar gera pasta, `git init` e `hub/` com modelos. Índice SQLite reconstruído varrendo `rootDir/projetos` | Claude | implementação (era Codex) | criar pela API gera pasta, repositório e os três arquivos `hub/`; apagar o SQLite e reiniciar reconstrói a lista | a fazer |
| F1-08 | Detecção das CLIs: provedores `claude`, `codex` e `gemini` (que abre o Antigravity CLI, `agy`) com `detect()` que retorna versão ou instrução de instalação; o provedor `agy` abre sempre com um modelo Gemini fixado | Claude | implementação (era Codex) | a interface mostra o status das três; com uma CLI ausente, mostra como instalar | a fazer |
| F1-09 | Terminal embutido: `openTerminal(projectDir)` com node-pty e xterm.js por WebSocket; sessão vive no servidor, buffer recente ao reconectar, encerrar só por ação explícita | Claude | implementação (era Codex) | as três CLIs abrem na pasta de um projeto; fechar a aba e reabrir retoma no mesmo ponto | a fazer |
| F1-10 | Gerador de contexto: salvar `hub/contexto.md` gera `CLAUDE.md` e `AGENTS.md` (mesmo conteúdo, sem `GEMINI.md`) com cabeçalho de arquivo gerado | Claude | implementação (era Codex) | teste Vitest passa; editar `contexto.md` pela interface atualiza os dois arquivos | a fazer |
| F1-11 | Salvar sessão: botão faz commit e push com simple-git, usando as credenciais git do sistema; nunca force push | Claude | implementação (era Codex) | o commit aparece no GitHub privado do projeto; o Hub não guarda nenhum token | a fazer |
| F1-17 | Interface mínima no computador: login, projetos, projeto com escolha da IA e terminal, editor de contexto, botão Salvar sessão (telas descritas em `docs/arquitetura.md`) | Claude | implementação (era Codex) | o fluxo completo do Marco 1 funciona pelo navegador do Mac | a fazer |

### Marco 2: celular, Windows e restauração

| ID | Tarefa | IA | Motivo | Aceite | Status |
| --- | --- | --- | --- | --- | --- |
| F1-12 | Especificar as telas para o celular: estados, teclado virtual e barra de teclas extra no terminal (briefing em `docs/briefings/F1-12.md`) | Claude | especificação e design | `docs/telas-fase-1.md` aprovado por você | a fazer |
| F1-13 | Transformar a interface em PWA: manifest, service worker, layout para celular; acesso pelo Tailscale via `tailscale serve` (o servidor continua só em `127.0.0.1`) | Claude | implementação (era Codex); rede, pede segunda opinião do Gemini | instalável no celular; sessão começada no Mac continua no celular | a fazer |
| F1-14 | README: instalação no Mac e no Windows (node-pty, CLIs com versões fixadas), Tailscale, primeiro login e restauração no Mac como plano B | Claude | escrita | seguindo o README do zero, o servidor sobe | a fazer |
| F1-15 | Teste no Windows: subir o servidor (nativo ou WSL, conforme F1-03) e abrir uma CLI | Você + Claude | precisa da sua máquina Windows; Claude corrige o que quebrar | servidor sobe e abre ao menos uma CLI no Windows; resultado em `decisoes.md` | a fazer |
| F1-16 | Aceite da Fase 1: conferir os 7 critérios de `contexto.md`, incluindo a restauração do GitHub numa pasta limpa | Você + gerente | fechamento de fase | todos os critérios marcados em `contexto.md` | a fazer |

**Sequência sugerida**

1. F1-00 junto com F1-03: o primeiro "toca o backlog" executa a pesquisa pelo Gemini.
2. Segunda opinião da F1-02 pelo Gemini (a primeira versão já está em `docs/arquitetura.md`). O Claude responde, acrescenta a interface mínima e você aprova.
3. Claude: F1-18 (protótipo das telas, aprovado por você), depois F1-04 a F1-11 e F1-17, que segue o protótipo. A F1-06 (login) passa pela segunda opinião do Gemini. Fecha o Marco 1.
4. Logo depois do Marco 1: gerente e roteamento dentro do Hub (ver abaixo).
5. Marco 2: F1-12, F1-13, F1-14, F1-15 e F1-16.

**Cotas**
- 2026-12-08: o Codex esgotou o limite semanal (volta em 10/12). Por decisão do Lohran, todas as tarefas dele passaram para o Claude. As segundas opiniões que seriam do Claude vão para o Gemini.
- A partir de 10/12, o Codex volta como revisor de código (segunda opinião). Se a cota do Claude apertar, o Codex pode reassumir tarefas que ainda não começaram.
- O Claude agora concentra quase todo o Marco 1. Se a cota dele apertar, o maestro para e avisa antes de seguir.
- 2026-12-08: a primeira chamada da F1-03 parou. O Gemini CLI está autenticado por chave de API (`gemini-api-key`), não pelo login da assinatura, e recebeu 429 (cota do AI Studio) nas buscas. O maestro passou a chamar o Gemini pelo `agy` (login da assinatura); cota semanal do Gemini em 42%, renova em 12/12.

## Depois do Marco 1: gerente e roteamento no Hub

Prioridade logo após o Marco 1, antes do Marco 2 e do resto da Fase 2: levar o maestro para dentro do Hub, com a tabela de roteamento, os briefings, a segunda opinião e as paradas para decisão na interface. Será detalhado quando o Marco 1 fechar.

## Fases 2 a 4
Serão detalhadas quando a fase anterior passar no aceite. Já previstos para depois: chat estruturado via ACP; painel de cotas; backup automático das configurações na nuvem.
