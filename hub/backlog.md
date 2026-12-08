# Backlog do StarHub

Status possíveis: `a fazer`, `em andamento`, `bloqueada`, `revisão`, `feita`.

## Fase 1: Esqueleto do Hub

| ID | Tarefa | IA | Motivo | Aceite | Status |
| --- | --- | --- | --- | --- | --- |
| F1-01 | Criar o repositório privado `starhub` no GitHub e fazer o primeiro push | Você | precisa da sua conta | `main` no GitHub com os commits iniciais | feita |
| F1-02 | Definir a arquitetura da Fase 1: módulos do servidor, interface dos provedores de CLI, contratos WebSocket em `shared/`, formato dos arquivos `hub/` | Claude | arquitetura; difícil de desfazer, pede segunda opinião do Gemini (era Codex: sem cota até 10/12) | `docs/arquitetura.md` aprovado por você, com a crítica do Gemini registrada em `decisoes.md` | em andamento |
| F1-03 | Pesquisar o Windows: node-pty e ferramentas de compilação; Claude Code, Codex e Gemini CLI no Windows nativo e no WSL; versões a fixar | Gemini | pesquisa e comparação de fontes | `docs/pesquisa-windows.md` com recomendação (nativo ou WSL), passos de instalação e versões | em andamento |
| F1-04 | Montar o monorepo: workspaces `server/`, `web/`, `shared/`; TypeScript strict; lint, typecheck e Vitest; scripts `dev` e `build` | Claude | implementação (era Codex: sem cota até 10/12) | `npm run dev` sobe servidor e interface no Mac; lint e typecheck sem erros | a fazer |
| F1-05 | Configuração do Hub: `rootDir` (padrão `~/StarHub`), configurações em `~/StarHub/config`, aviso se a pasta estiver em iCloud, OneDrive ou Google Drive | Claude | implementação (era Codex: sem cota até 10/12) | testes Vitest cobrem caminhos de Mac e Windows e a detecção de pasta sincronizada | a fazer |
| F1-06 | Login por senha única (hash, cookie httpOnly, limite de tentativas); servidor escuta só em localhost e na interface do Tailscale | Codex | implementação; segurança, pede segunda opinião do Claude | sem login, rotas e WebSocket respondem 401; revisão do Claude registrada em `decisoes.md` | a fazer |
| F1-07 | Projetos: criar, listar e abrir. Criar gera pasta, `git init` e `hub/` com modelos. Índice SQLite reconstruído varrendo `rootDir/projetos` | Codex | implementação | criar pela API gera pasta, repositório e os três arquivos `hub/`; apagar o SQLite e reiniciar reconstrói a lista | a fazer |
| F1-08 | Detecção das CLIs: provedores `claude`, `codex` e `gemini` com `detect()` que retorna versão ou instrução de instalação | Codex | implementação | a interface mostra o status das três; com uma CLI ausente, mostra como instalar | a fazer |
| F1-09 | Terminal embutido: `openTerminal(projectDir)` com node-pty e xterm.js por WebSocket; sessão vive no servidor, buffer recente ao reconectar, encerrar só por ação explícita | Codex | implementação | as três CLIs abrem na pasta de um projeto; fechar a aba e abrir em outro aparelho retoma no mesmo ponto | a fazer |
| F1-10 | Gerador de contexto: salvar `hub/contexto.md` gera `CLAUDE.md`, `AGENTS.md` e `GEMINI.md` com cabeçalho de arquivo gerado | Codex | implementação | teste Vitest passa; editar `contexto.md` pela interface atualiza os três arquivos | a fazer |
| F1-11 | Salvar sessão: botão faz commit e push com simple-git, usando as credenciais git do sistema; nunca force push | Codex | implementação | o commit aparece no GitHub privado do projeto; o Hub não guarda nenhum token | a fazer |
| F1-12 | Especificar as telas da PWA: login, lista de projetos, projeto (escolha da IA e terminal), editor de contexto; pensadas primeiro para o celular | Claude | especificação e design | `docs/telas-fase-1.md` aprovado por você | a fazer |
| F1-13 | Implementar a PWA: telas da F1-12, manifest, service worker, layout para celular | Codex | implementação | instalável no celular; terminal usável na tela pequena | a fazer |
| F1-14 | README: instalação no Mac e no Windows (node-pty, CLIs com versões fixadas), Tailscale, primeiro login e restauração no Mac como plano B | Claude | escrita | seguindo o README do zero, o servidor sobe | a fazer |
| F1-15 | Teste no Windows: subir o servidor (nativo ou WSL, conforme F1-03) e abrir uma CLI | Você + Codex | precisa da sua máquina Windows; Codex corrige o que quebrar | servidor sobe e abre ao menos uma CLI no Windows; resultado em `decisoes.md` | a fazer |
| F1-16 | Aceite da Fase 1: conferir os 7 critérios de `contexto.md`, incluindo Mac para celular pelo Tailscale e restauração do GitHub numa pasta limpa | Você + gerente | fechamento de fase | todos os critérios marcados em `contexto.md` | a fazer |

**Sequência sugerida**

1. F1-01 (feita).
2. Até quinta (10/12), sem Codex:
   - Claude: F1-02, depois F1-12 enquanto o Gemini revisa, depois F1-04 e F1-05 quando a arquitetura for aprovada.
   - Gemini: F1-03, depois a segunda opinião da F1-02.
3. A partir de quinta, Codex: F1-06 a F1-11, nessa ordem.
4. F1-13, F1-14 e F1-15.
5. F1-16 fecha a fase.

**Cotas**
- 2026-12-08: o Codex esgotou o limite semanal (volta em 10/12). Mudaram de IA: segunda opinião da F1-02 (Codex → Gemini), F1-04 e F1-05 (Codex → Claude).
- Se a cota do Claude apertar, F1-04 e F1-05 esperam o Codex na quinta: são dois dias, não vale forçar.
- O Codex segue com 6 tarefas. Se apertar de novo, o Claude pode assumir F1-08 e F1-10.

## Fases 2 a 4
Serão detalhadas quando a Fase 1 passar no aceite. Já previstos para depois: chat estruturado via ACP; gerente de projeto, roteamento e segunda opinião dentro do Hub; painel de cotas; backup automático das configurações na nuvem.
