# Protótipo Visual — Marco 1 (F1-18)

Documento de fechamento da tarefa **F1-18**. Registra a identidade visual aprovada pelo Lohran, o sistema de tokens, a estrutura das telas e as decisões tomadas durante a prototipagem no **Starpoint** (projeto `StarHub — Marco 1`). Serve de referência direta para a implementação da interface na **F1-17** e para a atualização da seção 8 de `docs/arquitetura.md` pelo gerente.

> **Atualização de 2026-12-10:** o destaque deixou de ser violeta e passou ao laranja do logo (`#FFB000`); avisos em `#FDE68A`. Os valores atuais estão em `Sources/StarHubUI/Theme.swift`.

## 1. Direção visual aprovada: Clean & Premium (macOS)

- **Escopo:** navegador do Mac (Marco 1). Layout de celular/PWA fica para F1-12 e F1-13.
- **Referência estética:** aplicativo nativo moderno de macOS (inspirado no Monocode Native / Linear / Raycast) — superfícies escuras aveludadas, divisórias hairline quase invisíveis, hierarquia silenciosa e foco total no terminal e nos arquivos Markdown.
- **Implementação:** CSS simples com custom properties (`--ui-*`), fontes nativas do sistema e SVGs inline. Nenhuma biblioteca de componentes externa.

### Paleta e tokens CSS

| Token | Valor | Uso |
| --- | --- | --- |
| `--ui-bg` | `#0E0F12` | Fundo principal do workspace, terminais xterm.js e editor de Markdown |
| `--ui-chrome` | `#131418` | Barra superior unificada, sidebar esquerda, painel direito e trilho das colunas do Quadro |
| `--ui-surface` | `#191B22` | Cartões do Quadro, itens de lista, cards de status de CLI |
| `--ui-elevated` | `#22252E` | Aba ativa, item ativo de segmented control, botões secundários |
| `--ui-border` | `rgba(255, 255, 255, 0.07)` | Divisórias hairline entre painéis, listas e cartões |
| `--ui-border-strong` | `rgba(255, 255, 255, 0.13)` | Bordas de botões secundários, modais e popovers |
| `--ui-text` | `#ECEEF2` | Texto principal |
| `--ui-muted` | `#8E94A5` | Texto secundário, abas inativas e descrições |
| `--ui-subtle` | `#5E6475` | Metadados, placeholders, números de linha e rótulos discretos |
| `--ui-accent` | `#8B7CF6` | Acento principal (violeta estelar): foco, ação primária (`#8676F5 → #6D5CE6`), contagem de alterados (`#6D5BD0`) |
| `--ui-accent-soft` | `rgba(139, 124, 246, 0.16)` | Estado ativo de controles de barra (`Dividir`, `+ Nova sessão` aberto) |
| `--ui-success` | `#34D399` | Sessão rodando, conectado, sincronizado, commit criado |
| `--ui-warn` | `#FBBF24` | Alterações pendentes, pasta sincronizada (`synced_root`), versão diferente, `429` |
| `--ui-danger` | `#F87171` | Encerrar sessão, CLI ausente, erro de validação ou falha de push |
| `--ui-claude` | `#E07A5F` | Emblema e etiqueta do Claude Code (`#E8896B → #C75D3C`) |
| `--ui-codex` | `#60A5FA` | Emblema e etiqueta do Codex (`#6EB2FF → #3B82F6`) |
| `--ui-gemini` | `#34D399` | Emblema e etiqueta do Gemini / Antigravity CLI (`#34D399 → #059669`) |

### Tipografia (fontes nativas do sistema)

- **Interface (`--font-sans`):** `-apple-system, BlinkMacSystemFont, 'SF Pro Text', 'Segoe UI', system-ui, sans-serif`.
  - Sempre em **Sentence case** (nunca caixa-alta em fonte mono para títulos ou botões de UI).
  - Títulos de tela/modal: `17–24px`, peso `600`, `letter-spacing: -0.02em`.
  - Corpo, abas, botões e cartões: `12–13.5px`, pesos `500`–`600`.
  - Rótulos secundários e selos: `10.5–11.5px`, peso `500`–`550`.
- **Código e dados (`--font-mono`):** `Menlo, ui-monospace, 'SF Mono', Consolas, monospace`.
  - Reservada exclusivamente para terminal xterm.js (`12–12.5px`, `line-height: 1.72`), editor de `hub/contexto.md` (com números de linha sutis), nomes de branch, slugs, caminhos, versões de CLI, hashes e comandos de instalação.

### Espaçamentos, raios e geometria

- **Barra superior unificada:** `46px` de altura (reúne marca, abas de sessão em pílulas arredondadas e controles da janela, eliminando barra dupla).
- **Sidebar esquerda (Projetos & Sessões):** `232px` fixos; rodapé discreto `CLIs no Mac` separado por hairline.
- **Painel direito (Memória & Git):** `332px` fixos, **recolhível** pelo botão na topbar (quando recolhido, um botão compacto `Salvar sessão` sobe para a topbar).
- **Raios:** `4–6px` para emblemas e controles compactos; `7–8px` para abas, botões, inputs e cartões do Quadro; `10–12px` para colunas e popovers; `14px` para modais.

## 2. Estrutura do workspace do Projeto (`/p/:slug`)

Evolução aprovada sobre a especificação inicial da seção 8 (sem cartões grandes por IA; sem chat em balões):

1. **Barra superior unificada:** marca `StarHub`, aba fixa **`Quadro`** (sem botão de fechar), separador vertical, abas dinâmicas de sessão (**Claude**, **Codex**, **Gemini**, máx. 1 por projeto e IA) com emblema e indicador de execução, botão **`+ Nova sessão`** (abre popover listando já abertas, prontas com *Abrir nova* / *Continuar última*, e ausentes com comando de instalação), resumo git (`3M ↑1`), botão **`Dividir`** (2 terminais lado a lado), toggle de **recolher painel direito** e `Sair`.
2. **Sidebar esquerda:** lista de projetos com as sessões abertas indentadas dentro de cada projeto (emblema + estado `rodando` ou `pronta`) e rodapé compacto `CLIs no Mac`.
3. **Centro:** alterna entre:
   - **Aba fixa `Quadro` (só leitura no Marco 1, sem arrastar):** montada a partir de `hub/backlog.md`, com 5 colunas (`A fazer`, `Em andamento`, `Em revisão`, `Bloqueada`, `Feita`), filtros rápidos por Marco e IA, cartões com ID, marco, título e etiqueta da IA, e modal de detalhe com **Motivo** e **Critério de aceite**.
   - **Abas de sessão (terminal xterm.js):** modo simples ou **Tela Dividida** (ex.: Claude implementando à esquerda + Codex revisando à direita), cada painel com cabeçalho fino (`Conectado` + `Encerrar` com confirmação) e banners de estados críticos (`4409` outro aparelho + `Assumir`, reconexão automática, e `4404` encerrada/reinício + `Continuar última conversa`).
4. **Painel direito (Memória compartilhada & Git):** sempre visível (recolhível), com segmented control `Contexto · Backlog · Decisões` (as duas últimas somente leitura), editor de `hub/contexto.md` com indicador `Sincronizado` e botão `Salvar` (tratando `409 conflict` e `409 generated_edited`), e rodapé fixo com branch, alterações, commits pendentes e botão primário **`Salvar sessão`**.

## 3. Lista de páginas e pranchetas no Starpoint

Projeto no Starpoint: **`StarHub — Marco 1`** (4 páginas, 17 pranchetas em `1440×900`):

- **`01 · Antes (Skin Instrumento)`** *(referência histórica preservada para comparação antes/depois)*
  1. `01 · Projeto — Tela Dividida`
  2. `02 · Projeto — Abas + Nova Sessão`
  3. `03 · Projeto — Aba Quadro`
  4. `04 · Projeto — Quadro (Cartão Aberto)`
- **`02 · Clean & Premium`** *(identidade visual aprovada — tela Projeto)*
  1. `01 · Tela Dividida (Clean & Premium)`
  2. `02 · Abas + Nova Sessão (Clean & Premium)`
  3. `03 · Aba Quadro (Clean & Premium)`
  4. `04 · Cartão Aberto (Clean & Premium)`
  5. `05 · Foco Total — Painel Recolhido (Clean & Premium)`
- **`03 · Componentes`** *(sistema de design)*
  1. `01 · Fundações — Cores, Tipografia, Botões e Campos`
  2. `02 · Padrões — Abas, Sessões, CLIs e Avisos`
- **`04 · Telas & Fluxo (Marco 1)`** *(fluxo completo + estados de erro e aviso)*
  1. `01 · Login (/login)` — senha, Entrar e estado de limite de tentativas (`429`)
  2. `02 · Projetos (/)` — aviso fixo `synced_root`, lista com avisos `Sem hub/` e `Sem git`, `Reescanear`, `+ Novo projeto` e status das 3 CLIs
  3. `03 · Novo Projeto (Modal)` — nome, slug sugerido/editável, URL opcional do GitHub e lista de arquivos criados
  4. `04 · Salvar Sessão (Commit & Push)` — confirmação com mensagem opcional e resultado separado (Commit OK + Push falhou com nova tentativa)
  5. `05 · Contexto — Conflitos 409` — banner `409 conflict` (recarregar) e modal `409 generated_edited` (copiar para `contexto.md` ou sobrescrever gerados)
  6. `06 · Terminal — Estados Críticos` — `4409` outro aparelho + `Assumir`, reconexão, confirmação de `Encerrar` e `4404` encerrada/reinício + `Continuar última conversa`

## 4. Decisões tomadas no caminho (para o gerente registrar)

1. **Starpoint substitui o Paper na prototipagem via MCP:** o plano gratuito do Paper atingiu o limite semanal durante a F1-18; a partir desta tarefa o protótipo vive no Starpoint (app próprio do Lohran via MCP).
2. **Modelo "Tabs are sessions" em 3 colunas no lugar de cartões grandes por IA:** inspirado no Monocode; projetos + sessões abertas na sidebar esquerda, terminais em abas/split no centro e memória compartilhada + `Salvar sessão` sempre visíveis no painel direito recolhível. Mantém o limite de 1 sessão por projeto e IA e sem chat em balões (ACP segue para a Fase 2).
3. **Aba fixa `Quadro` (só leitura) no centro:** lê `hub/backlog.md` e exibe 5 colunas com filtros rápidos por Marco/IA e modal de detalhe (Motivo e Aceite), sem arrastar no Marco 1. Pede ajuste na seção 8 de `docs/arquitetura.md` (e eventual leitura/parse leve de `hub/backlog.md` no `web/`).
4. **Identidade visual Clean & Premium (macOS):** troca da skin escura retrô/âmbar (`Menlo` caixa-alta) por superfícies obsidian aveludadas, hairlines sutis, `SF Pro` em *Sentence case* e acento violeta-estelar (`#8B7CF6`).
5. **Foco inicial 100% macOS no protótipo:** sem comprometer a portabilidade do servidor já decidida na F1-02/F1-03.
