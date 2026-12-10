<!-- Gerado a partir de hub/contexto.md. Não edite à mão: o gerador do StarHub sobrescreve este arquivo. -->

> Leia também: `hub/backlog.md` (tarefas), `hub/decisoes.md` (decisões) e `docs/padroes.md` (padrões de código).

# StarHub

## Objetivo
Reunir Claude Code, Codex e Antigravity CLI (`agy`, modelos Gemini) num app pessoal e nativo para macOS, com os projetos no centro, usando só as CLIs oficiais e o login das assinaturas.

## Para quem e por quê
Para o Lohran, uso pessoal, um único usuário, sem planos de virar produto. Hoje o contexto de cada projeto fica espalhado nos chats de três empresas e é preciso repetir tudo a cada troca de IA. O StarHub guarda contexto, decisões e backlog em arquivos do próprio projeto e abre qualquer uma das três IAs na pasta certa. A primeira versão é só para Mac e precisa ter acabamento premium; celular e Windows vêm depois. A prioridade é ter o Hub em uso o quanto antes para programar outros sistemas.

## Pronto da primeira versão (Fase 1: app para Mac)
- [x] 1. Criar um projeto pelo app gera a pasta, o repositório git e os arquivos `hub/`
- [x] 2. Abrir Claude Code, Codex e Antigravity CLI na pasta de um projeto, pelo terminal embutido
- [x] 3. Editar `contexto.md` atualiza os arquivos de contexto das CLIs (`CLAUDE.md` e `AGENTS.md`)
- [x] 4. O botão Salvar sessão faz commit e push no GitHub privado
- [x] 5. Restaurar um projeto do GitHub numa pasta limpa e abrir no app funciona

## Regras e restrições
- **Sem API:** só as CLIs oficiais (`claude`, `codex`, `agy`) com o login das assinaturas. Nunca chaves de API nem SDKs pagos por token. O Gemini CLI (`gemini`) não é usado.
- **Gemini pelo `agy`:** sempre com um modelo Gemini fixado, nunca os modelos Claude ou GPT que o `agy` também oferece.
- **Uma IA por vez:** nada vai para mais de uma IA por padrão. Só segunda opinião, nos casos previstos.
- **Segredos fora do repositório:** senhas, tokens e logins das CLIs nunca são commitados nem vão para backup. `.env` local, sempre no `.gitignore`.
- **Nada exposto na internet:** o app não abre porta de rede. Acesso de outros aparelhos é assunto de fase futura, e passa pelo Lohran.
- **Arquivos são a fonte da verdade:** o que importa fica em Markdown no repositório. Qualquer índice precisa poder ser reconstruído.
- **App nativo em Swift:** SwiftUI (AppKit onde for preciso), sem Electron nem interface web. Leve e com acabamento de app de Mac.
- **Mac primeiro:** a pasta raiz é configurável (padrão `~/StarHub`), nunca dentro de iCloud, OneDrive ou Google Drive. Port para Windows e celular só depois da primeira versão.
- **Versões fixadas:** CLIs e dependências nas versões testadas; atualização só de propósito.
- **Só o escopo da fase atual:** nada de chat via ACP, painel de cotas ou backup na nuvem sem pedido explícito.
- **Git:** commits pequenos, em português, no imperativo. Nunca force push nem reescrever histórico.
- `CLAUDE.md` (Claude Code) e `AGENTS.md` (Codex e `agy`) são gerados a partir deste arquivo. Não edite à mão. Não existe `GEMINI.md`.
- Padrões completos de código: `docs/padroes.md`. Especificação: `docs/visao-e-especificacao-fase-1.md`.

## Roteamento
Tabela editável. O gerente só decide quando nenhuma regra se aplica.

| Tipo de tarefa | IA |
| --- | --- |
| Arquitetura, especificação, escrita, revisão de design | Claude |
| Implementação de código, testes, refatoração | Claude (Codex revisa o código) |
| Pesquisa, documentos longos, comparação de fontes | Gemini (pelo `agy`) |
| Revisão e segunda opinião | Uma IA diferente da que executou |

Segunda opinião: decisão difícil de desfazer; segurança, dados pessoais ou dinheiro; insegurança ou mais de um caminho razoável; duas ou três tentativas falhas; discordância de um pedido do Lohran. No máximo duas rodadas (uma na Fase 1); o gerente resume e o Lohran decide.

## Status atual
Fase 1: app nativo para Mac. Em 10/12 o Lohran trocou a aplicação web por um app em Swift, só para Mac na primeira versão. Continuam valendo o formato `hub/` e o protótipo das telas (`docs/prototipo-marco-1.md`). O monorepo TypeScript (F1-04) foi removido e o projeto Swift criado (F1-20). Arquitetura nova (F1-19) aprovada (`docs/arquitetura.md`). Configuração pronta (F1-05). Projetos prontos e testados pelo Lohran (F1-07); git e GitHub configurados no Mac todo. Detecção das CLIs pronta (F1-08). Terminal (F1-09) e editor de contexto (F1-10) prontos, cobertos por teste de integração. Limite de uso das IAs pedido para o fim da fase (F1-21). Salvar sessão e criação do repositório testados pelo Lohran (F1-11). Telas do protótipo aprovadas, com Markdown formatado no painel (F1-17). Limites de uso no rodapé (F1-21). Código revisado pelo Codex e corrigido. Corrigido um erro que trocava o limite de uma IA pelo de outra. Os 5 critérios passam; falta o Lohran dar o aceite da fase (F1-16) conferindo o ⌘Q. Testes de cada funcionalidade feitos (F1-23, `docs/testes.md`). Há um marco futuro de integrações e extensões ao estilo do VS Code, fora da Fase 1. Xcode instalado e certificado local `StarHub Local` criado.

## Forma de trabalhar
Misto. As IAs consultam o Lohran antes de decisões difíceis de desfazer (arquitetura, banco, formato dos arquivos `hub/`, interface dos provedores, segurança e exposição de rede) e decidem o rotineiro sozinhas, entregando para revisão depois. Ao terminar uma tarefa, a IA resume o que mudou em até 5 linhas e aponta as decisões tomadas no caminho.

**Automação:** no Claude Code, a frase "toca o backlog" faz o Claude atuar como gerente e maestro, conforme `docs/maestro.md`. Ele executa as próprias tarefas, chama Gemini (pelo `agy`) e Codex pelas CLIs em modo não interativo, commita, faz push e só para quando precisa do Lohran.
