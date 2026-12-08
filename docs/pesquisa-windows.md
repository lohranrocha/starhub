# Pesquisa de Compatibilidade com o Windows (F1-03)

Data da pesquisa: 2026-12-08 · Autor: Gemini (`agy`)

> Este documento responde ao briefing `docs/briefings/F1-03.md` para orientar a execução do servidor do StarHub no Windows (nativo vs. WSL2), fixação de versões, geração de contexto (F1-10) e preparação da Fase 2 (ACP). Todas as verificações foram feitas em **2026-12-08** priorizando documentação oficial, repositórios no GitHub e registros npm.

---

## Recomendação: WSL2 (Ubuntu)

**Recomendo rodar o servidor do StarHub e as três CLIs dentro do WSL2 (Ubuntu), com o `rootDir` (`~/StarHub`) no disco nativo do Linux (`ext4.vhdx`), e publicar o acesso remoto pelo `tailscale serve` rodando no Windows (ou dentro do próprio WSL2 com `systemd`).** O WSL2 oferece paridade quase total com o ambiente POSIX do Mac de desenvolvimento — eliminando wrappers `.cmd` (CVE-2024-27980), divergências de ConPTY, atrito entre PowerShell e Git Bash, e a necessidade de instalar Visual Studio Build Tools para compilar `node-pty` e `better-sqlite3` no Windows nativo. Além disso, o sandbox de execução de comandos do Claude Code só existe no macOS, Linux e WSL2 (no Windows nativo ele roda sem isolamento), e tanto Codex quanto Antigravity CLI funcionam oficialmente em Linux/WSL2 com desempenho nativo quando os repositórios ficam em `/home/<usuario>` em vez de `/mnt/c`.

---

## Resumo comparativo por CLI

| CLI | Windows nativo | WSL2 (Ubuntu) | Instalação recomendada (WSL2 / Nativo) | Login por assinatura | Limitações conhecidas | Versão estável (para fixar) | Fontes oficiais |
| --- | --- | --- | --- | --- | --- | --- | --- |
| **Claude Code** (`claude`) | Suporte oficial (Windows 10 1809+ / PowerShell, CMD ou Git Bash). | Suporte oficial (WSL2 obrigatório; **WSL1 não suportado**). | **WSL2:** `curl -fsSL https://claude.ai/install.sh \| bash`<br>**Nativo:** `irm https://claude.ai/install.ps1 \| iex` ou `winget install Anthropic.ClaudeCode`<br>*(npm marcado como obsoleto)* | Sim (Pro, Max, Team, Enterprise) via OAuth no navegador; fallback copiando a URL (`c`) ou `claude setup-token`. | **Nativo:** comandos rodam **sem sandbox**; prefere Git Bash (`bash.exe`), caindo para PowerShell com atrito em scripts Unix.<br>**WSL2:** exige `bubblewrap` e `socat` para sandbox; projeto em `/mnt/c` fica ~40x mais lento e quebra *file watchers*.<br>**Ambos:** instalador nativo atualiza sozinho por padrão (desligar com `DISABLE_AUTOUPDATER=1`). | `2.1.337` (publicada em 2026-12-04; conferir binário instalado com `claude --version`) | [Docs Setup](https://code.claude.com/docs/en/setup) · [GitHub](https://github.com/anthropics/claude-code) · [npm](https://www.npmjs.com/package/@anthropic-ai/claude-code) *(verificado em 2026-12-08)* |
| **OpenAI Codex CLI** (`codex`) | Suporte oficial (PowerShell + sandbox nativo Windows AppContainer). | Suporte oficial (WSL2 obrigatório; **WSL1 removido desde v0.115** por causa do `bubblewrap`). | **WSL2:** `npm install -g @openai/codex@0.174.0` (melhor para fixar) ou `curl -fsSL https://chatgpt.com/codex/install.sh \| sh`<br>**Nativo:** `irm https://chatgpt.com/codex/install.ps1 \| iex` ou `npm install -g @openai/codex@0.174.0` | Sim (ChatGPT Plus, Pro, Team, Enterprise, Edu) via OAuth no navegador (`codex` ou `codex login`); suporta `codex login --device-auth` se o callback falhar. | **Nativo vs. WSL2:** não misturar o mesmo projeto entre os dois ambientes (erros de desserialização de caminhos e perda de histórico de conversas).<br>**WSL2:** manter repositórios em `~/` (não em `/mnt/c`); se usar NVM no WSL2, apps Windows podem não achar o binário no `PATH` sem symlink. | `0.174.0` (publicada em 2026-12-04) | [Docs Codex](https://developers.openai.com/codex) · [Releases](https://github.com/openai/codex/releases) · [npm](https://www.npmjs.com/package/@openai/codex) *(verificado em 2026-12-08)* |
| **Antigravity CLI** (`agy`, modelos Gemini) | Suporte oficial (Windows 10+ 64-bit, x64 e ARM64; binário Go independente). | Suporte oficial (binário Linux nativo dentro do WSL2). | **WSL2:** `curl -fsSL https://antigravity.google/cli/install.sh \| bash` (ou release exata do GitHub / `mise`)<br>**Nativo:** `irm https://antigravity.google/cli/install.ps1 \| iex` ou `winget install -e --id Google.AntigravityCLI` | Sim (conta Google / assinatura) via OAuth no navegador e keyring do sistema. *(Em ambientes totalmente sem navegador, exige fallback; nunca usar `GEMINI_API_KEY` no StarHub.)* | **Ambos:** atualiza em segundo plano por padrão (desligar com `AGY_CLI_DISABLE_AUTO_UPDATE=true`); lê **tanto `GEMINI.md` quanto `AGENTS.md`** (duplica contexto se ambos existirem).<br>**Windows:** correções recentes (2026) resolveram timeouts de OAuth atrás de proxy do sistema e layout RTL; limitações específicas do sandbox nativo no Windows não estão totalmente detalhadas na doc pública. | `1.5.25` (GitHub Releases; `mise` rastreia `1.5.26`; conferir com `agy --version`) | [Docs Antigravity](https://antigravity.google/docs) · [CLI Ref](https://antigravity.google/docs/cli/reference.md) · [Releases](https://github.com/google-antigravity/antigravity-cli/releases) *(verificado em 2026-12-08)* |

---

## Respostas detalhadas às perguntas do briefing

### 1. `node-pty` no Windows (e comparação com WSL2)

- **ConPTY:** o `node-pty` moderno utiliza exclusivamente a API nativa **ConPTY** do Windows (Windows 10 versão 1809 / build 18309 ou superior). O suporte legado ao `winpty` foi removido ([microsoft/node-pty](https://github.com/microsoft/node-pty), verificado em 2026-12-08).
- **Binários prontos (*prebuilds*):**
  - A última versão estável publicada no npm é **`1.1.0`** (lançada em **2025-12-22**; [npmjs.com/package/node-pty](https://www.npmjs.com/package/node-pty), verificado em 2026-12-08).
  - O `microsoft/node-pty` começou a empacotar `prebuilds` na transição `1.1.0`/`1.2.0-beta` (`node scripts/prebuild.js` checa binários pré-compilados para `win32-x64` e `win32-arm64` e só cai para `node-gyp rebuild` se não houver match com a ABI do Node). Porém, na **`1.1.0`** estável, instalações em versões recentes do Node (22, 24 ou 26) no Windows frequentemente não encontram prebuild correspondente e caem na compilação local via `node-gyp`.
  - Os prebuilds mais abrangentes estão na linha **`1.2.0-beta`** ou em forks mantidos pela comunidade como `@homebridge/node-pty-prebuilt-multiarch` e `@lydell/node-pty` ([microsoft/node-pty](https://github.com/microsoft/node-pty/releases), verificado em 2026-12-08).
- **Requisitos de compilação no Windows nativo (quando cai em `node-gyp`):**
  - **Visual Studio 2022 Build Tools** (ou Visual Studio Community 2019/2022) com o workload **"Desktop development with C++"**, **Windows SDK** e, para evitar erro `MSB8040`, as **bibliotecas com mitigação Spectre (`v143`)**.
  - **Python 3** no `PATH`.
  - O antigo pacote npm `windows-build-tools` está obsoleto e **não** deve ser usado ([microsoft/node-pty](https://github.com/microsoft/node-pty), verificado em 2026-12-08).
- **Requisitos de compilação no WSL2 (Ubuntu):**
  - Basta `sudo apt update && sudo apt install -y build-essential python3 make` — compilação direta e previsível via `gcc`/`g++`, sem Visual Studio ([microsoft/node-pty](https://github.com/microsoft/node-pty), verificado em 2026-12-08). Isso também cobre o `better-sqlite3` usado pelo StarHub.
- **Versões de Node.js suportadas:**
  - O `package.json` do `node-pty` **não declara campo `engines`** ([microsoft/node-pty](https://github.com/microsoft/node-pty), verificado em 2026-12-08).
  - Em dezembro de 2026, as linhas LTS oficiais do Node.js são **Node 26** (*Active LTS*, desde outubro de 2026), **Node 24** (*Maintenance LTS*, desde 2026-10-20, EOL em 2028-04-30) e **Node 22** (*Maintenance LTS*, EOL em 2027-04-30) ([nodejs.org](https://nodejs.org/en/about/previous-releases), verificado em 2026-12-08).
  - **Recomendação de Node para o StarHub:** usar **Node 24 LTS** (ou **Node 22 LTS** se houver incompatibilidade de compilação nativa no Node 26/24; Node 24 tem quase 1,5 ano a mais de suporte que o 22 e é mais maduro para addons nativos que o recém-promovido Node 26). Os adaptadores ACP da Fase 2 exigem `Node >= 22`.

### 2. Cada CLI no Windows nativo

- **Claude Code (`claude`):** suporte oficial no Windows 10 1809+ via instalador PowerShell (`irm https://claude.ai/install.ps1 | iex`) ou `winget install Anthropic.ClaudeCode`. O pacote npm está marcado como obsoleto ([code.claude.com/docs/en/setup](https://code.claude.com/docs/en/setup), verificado em 2026-12-08). Login por assinatura abre o navegador padrão normalmente (com tecla `c` para copiar URL). **Limitações principais:** roda comandos **sem sandbox** no Windows nativo e precisa de **Git for Windows / Git Bash** (`CLAUDE_CODE_GIT_BASH_PATH`) para evitar fallback em PowerShell com atrito em comandos Unix.
- **Codex CLI (`codex`):** suporte oficial no Windows nativo via script PowerShell (`irm https://chatgpt.com/codex/install.ps1 | iex`) ou `npm install -g @openai/codex`, com sandbox nativo via Windows AppContainer ([developers.openai.com/codex](https://developers.openai.com/codex), verificado em 2026-12-08). Login com assinatura ChatGPT funciona via OAuth no navegador (`codex login` ou `codex --config preferred_auth_method='chatgpt'`). **Limitações principais:** executa comandos via PowerShell e permissões NTFS (o que diverge do Mac); alternar um mesmo projeto entre Windows nativo e WSL2 quebra mapeamento de caminhos e histórico de conversas ([openai/codex](https://github.com/openai/codex/releases), verificado em 2026-12-08).
- **Antigravity CLI (`agy`):** suporte oficial em Windows 10+ 64-bit (x64 e ARM64), distribuído como binário Go via PowerShell (`irm https://antigravity.google/cli/install.ps1 | iex`), CMD (`install.cmd`) ou `winget install -e --id Google.AntigravityCLI` ([antigravity.google/docs](https://antigravity.google/docs), verificado em 2026-12-08). Login via conta Google abre o navegador padrão e usa o keyring do sistema. **Limitações principais:** relatos/correções recentes envolveram OAuth atrás de proxy do sistema no Windows; detalhes finos de paridade do sandbox nativo no Windows em comparação ao Linux/macOS não estão totalmente explicitados na documentação pública ([antigravity.google/docs/sandbox.md](https://antigravity.google/docs/sandbox.md), verificado em 2026-12-08).

### 3. Cada CLI no WSL2 (instalação, login no navegador e desempenho de arquivos)

- **Instalação no WSL2 (Ubuntu):** todas as três CLIs têm instalação oficial de primeira classe no Linux/WSL2:
  - `claude`: `curl -fsSL https://claude.ai/install.sh | bash` + `sudo apt install -y bubblewrap socat` (para habilitar o sandbox).
  - `codex`: `npm install -g @openai/codex@0.174.0` (ou `curl -fsSL https://chatgpt.com/codex/install.sh | sh`).
  - `agy`: `curl -fsSL https://antigravity.google/cli/install.sh | bash` (ou binário da release exata no GitHub / `mise`).
  - **Requisito comum:** apenas **WSL2** (WSL1 não é suportado pelo Claude Code nem pelo Codex desde a v0.115).
- **Como o login OAuth abre o navegador a partir do WSL2:**
  - Por padrão, dentro do WSL2 não há navegador Linux instalado. Para abrir o navegador do Windows automaticamente, instala-se `wslu` (`sudo apt install -y wslu`) e exporta-se `export BROWSER=wslview` (com `[interop] enabled=true` no `/etc/wsl.conf`).
  - Quando a CLI inicia o fluxo OAuth com callback em `http://localhost:<porta>`, o `wslview` abre a URL no navegador do Windows e o redirecionamento de volta para `localhost` alcança o servidor temporário dentro do WSL2 graças ao encaminhamento de loopback do WSL2 ([learn.microsoft.com/en-us/windows/wsl/networking](https://learn.microsoft.com/en-us/windows/wsl/networking), verificado em 2026-12-08).
  - **Planos B se o `wslview` travar (ex.: erro de D-Bus) ou o callback falhar:**
    1. Rodar com `BROWSER=echo <cli>` (ou pressionar `c` no `claude`), copiar a URL e abrir manualmente no navegador do Windows.
    2. No **Claude Code**, usar o fallback de colar o código de autorização no terminal.
    3. No **Codex CLI**, usar `codex login --device-auth` (dispensa callback em `localhost`).
    4. No **Antigravity CLI (`agy`)**, fazer o primeiro login interativo no terminal do PC com `BROWSER=wslview` (ou colando a URL) e verificar no teste rápido (F1-15) se o armazenamento de credenciais no WSL2 exige `gnome-keyring`/fallback em arquivo.
- **Desempenho de arquivos: `/mnt/c` vs. disco nativo do WSL2 (`ext4.vhdx`):**
  - A documentação oficial da Microsoft recomenda expressamente armazenar projetos no sistema de arquivos nativo da distribuição Linux (`/home/<usuario>/...`, dentro do disco virtual `ext4.vhdx`) e **evitar `/mnt/c/...`** para desenvolvimento ([learn.microsoft.com/en-us/windows/wsl/filesystems](https://learn.microsoft.com/en-us/windows/wsl/filesystems), verificado em 2026-12-08).
  - Acessar `/mnt/c` atravessa o servidor de protocolo **9P** entre a VM Linux e o NTFS do Windows. Em operações de I/O intenso (`git status`, `npm install`, `node_modules`, leitura de código pelas IAs), o desempenho cai drasticamente — a documentação e relatos do Claude Code apontam I/O **~40 vezes mais lento** e **quebra de *file watchers*** (`inotify`) em `/mnt/c` ([code.claude.com/docs/en/setup](https://code.claude.com/docs/en/setup), verificado em 2026-12-08).
  - **Regra para o StarHub no WSL2:** `rootDir` sempre em `~/StarHub` (`/home/<usuario>/StarHub`), nunca em `/mnt/c/...`.

### 4. Tailscale com servidor no WSL2 vs. Windows nativo

O design já proposto em `docs/arquitetura.md` (servidor Node escutando só em `127.0.0.1:4310` + `tailscale serve --bg 4310` publicando HTTPS `https://<maquina>.<tailnet>.ts.net` apenas dentro do tailnet, **nunca** `tailscale funnel`) funciona nos dois caminhos, com duas opções limpas no WSL2 ([tailscale.com/kb/1242/tailscale-serve](https://tailscale.com/kb/1242/tailscale-serve); [learn.microsoft.com/en-us/windows/wsl/networking](https://learn.microsoft.com/en-us/windows/wsl/networking), verificado em 2026-12-08):

1. **Opção A (recomendada — Tailscale no Windows host + servidor no WSL2):**
   - O servidor do StarHub sobe no WSL2 escutando em `127.0.0.1:4310`.
   - No modo de rede padrão (NAT), o WSL2 faz encaminhamento automático de `localhost` para o Windows; porém, para eliminar peculiaridades de loopback/IPv6 e tornar `127.0.0.1` idêntico entre Windows e WSL2, recomenda-se ativar o **modo espelhado** no `%UserProfile%\.wslconfig` do Windows:
     ```ini
     [wsl2]
     networkingMode=mirrored
     ```
   - No PowerShell do Windows, roda-se uma vez: `tailscale serve --bg 4310` (apontando para `http://127.0.0.1:4310`).
   - **Vantagem:** o PC aparece como um único aparelho no tailnet, sem precisar de `systemd` ou segundo login do Tailscale no WSL2.
2. **Opção B (alternativa — Tailscale instalado dentro do WSL2):**
   - Habilita-se `systemd=true` no `/etc/wsl.conf`, instala-se o Tailscale nativo Linux (`curl -fsSL https://tailscale.com/install.sh | sh`) e executa-se `sudo tailscale serve --bg 4310` dentro do próprio Ubuntu.
   - **Vantagem:** elimina completamente a fronteira de rede Windows ↔ WSL2.
   - **Contrapartida:** a distro WSL2 vira um segundo nó separado no tailnet (com nome/IP próprio).

### 5. Versões atuais para fixar (referência de 2026-12-08)

| Componente | Versão sugerida para fixar | Data da release | Como impedir atualização automática |
| --- | --- | --- | --- |
| **Node.js (LTS)** | `24.x` (Maintenance LTS até 2028-04-30) | Maintenance desde 2026-10-20 | Fixar via `nvm` ou `mise` no WSL2 |
| **`node-pty`** | `1.1.0` (estável; testar se compila limpo no WSL2; alternativa `1.2.0-beta` só se necessário) | 2025-12-22 | Versão exata no `package.json` (`"1.1.0"`, sem `^`) |
| **Claude Code (`claude`)** | `2.1.337` | 2026-12-04 | `DISABLE_AUTOUPDATER=1` no shell e/ou `~/.claude/settings.json` |
| **Codex CLI (`codex`)** | `0.174.0` | 2026-12-04 | Instalar via `npm install -g @openai/codex@0.174.0` (não auto-atualiza) |
| **Antigravity CLI (`agy`)** | `1.5.25` (GitHub) / `1.5.26` (`mise`) | Dez/2026 *(data exata do tag não confirmada)* | `AGY_CLI_DISABLE_AUTO_UPDATE=true` no shell; instalar tag específica |
| *(Fase 2)* `@agentclientprotocol/claude-agent-acp` | `0.115.1` (referência atual) | Dez/2026 | Versão exata ao entrar na Fase 2 |
| *(Fase 2)* `@agentclientprotocol/codex-acp` | `2.13.0` (referência atual) | Dez/2026 | Versão exata ao entrar na Fase 2 |

> **Observação prática:** na F1-08/F1-15, registrar no `config.json` e no `README` as versões exatas retornadas por `<cli> --version` na máquina do Lohran após a instalação, mantendo a mesma versão no Mac e no WSL2.

### 6. Termos de uso: CLI de assinatura dentro de outra ferramenta

Verificação feita em **2026-12-08** distinguindo **Fase 1 (terminal embutido rodando o binário oficial sem modificações)** de **Fase 2 (ACP)**:

- **Google (Antigravity CLI — `agy`):**
  - **Mais permissiva e explícita.** Os Termos de Serviço atualizados em `antigravity.google` **permitem explicitamente**: rodar o binário oficial `agy` sem modificações dentro de gerenciadores de terminal, layouts customizados (`tmux`, UIs próprias), via **ACP (`agy acp`)**, em modo *headless* (`agy -p`) e como subagente/ferramenta chamada por outro agente ([antigravity.google/docs](https://antigravity.google/docs), verificado em 2026-12-08).
  - **Proibido:** extrair tokens OAuth para chamar endpoints diretamente fora do binário oficial, usar a assinatura como proxy bruto de inferência, ou compartilhar/revender cota entre usuários.
  - **Segurança da conta:** eventual suspensão por abuso fica isolada ao acesso Antigravity e não atinge a conta Google geral (Gmail, Drive, etc.), com formulário de apelação.
- **Anthropic (Claude Code — `claude`):**
  - A documentação oficial ([code.claude.com/docs/en/legal-and-compliance](https://code.claude.com/docs/en/legal-and-compliance), verificado em 2026-12-08) traça uma linha clara:
    - **Permitido (Fase 1):** executar o **binário oficial sem modificações** do Claude Code em ambiente/terminal embutido, desde que não se removam/restrinjam os métodos de autenticação nativos e o próprio usuário autentique com sua conta individual sem intermediação ou compartilhamento.
    - **Proibido:** softwares de terceiros coletarem/armazenarem tokens OAuth de `claude.ai`, oferecerem login `claude.ai` próprio, disfarçarem outro cliente como Claude Code ou rotearem um harness alternativo pela assinatura de consumidor (para produtos/wrappers próprios, a Anthropic exige chave de API).
    - **Ponto de atenção (Fase 2 — `claude-agent-acp`):** em junho de 2026, a Anthropic chegou a anunciar restrição para cortar o uso de assinaturas Pro/Max em clientes de terceiros / Agent SDK e recuou parcialmente em meados de junho de 2026, mantendo o funcionamento sob os limites normais da assinatura. Ainda assim, é uma área sujeita a mudanças de política — ver seção de Riscos.
- **OpenAI (Codex CLI — `codex`):**
  - Os Termos de Uso ([openai.com/policies/terms-of-use](https://openai.com/policies/terms-of-use/), verificado em 2026-12-08) permitem o uso da CLI oficial `codex` com login da assinatura ChatGPT do próprio titular.
  - **Proibido:** extração automatizada abusiva, engenharia reversa/extração de tokens de sessão para alimentar clientes não oficiais, compartilhamento de conta ou revenda de acesso.
  - **Não encontrado:** não há cláusula explícita tratando de "terminal web pessoal embutido" nos termos públicos da OpenAI; abrir o binário oficial `codex` num PTY pessoal para o próprio titular é funcionalmente equivalente a abri-lo no terminal do VS Code ou via SSH/tmux.

**Conclusão sobre termos de uso:** na **Fase 1**, o StarHub está alinhado às regras das três empresas porque **não toca em tokens OAuth, não modifica binários, é uso individual do titular das assinaturas e apenas abre as três CLIs oficiais num terminal embutido** (e remove explicitamente variáveis `*_API_KEY` do ambiente).

### 7. Nota curta sobre a Fase 2: ACP no Windows

- **Mudança de nomes dos pacotes:** os adaptadores mantidos originalmente em `@zed-industries/*` migraram para a organização oficial **`@agentclientprotocol`**:
  - **`@agentclientprotocol/claude-agent-acp`** (v`0.115.1` em dez/2026; [GitHub](https://github.com/agentclientprotocol/claude-agent-acp) · [npm](https://www.npmjs.com/package/@agentclientprotocol/claude-agent-acp)).
  - **`@agentclientprotocol/codex-acp`** (v`2.13.0` em dez/2026; [GitHub](https://github.com/agentclientprotocol/codex-acp) · [npm](https://www.npmjs.com/package/@agentclientprotocol/codex-acp)).
  - **`agy acp`** (nativo no próprio binário `agy`, falando JSON-RPC sobre `stdin`/`stdout`; [antigravity.google/docs/cli/reference.md](https://antigravity.google/docs/cli/reference.md)).
- **Compatibilidade Windows vs. WSL2:** os três funcionam tanto no Windows nativo (há binários Windows x64/arm64 e suporte npm; ambos os adaptadores exigem **Node >= 22**, e `codex-acp` no Windows nativo pode exigir Visual C++ Redistributable) quanto no **WSL2** — onde rodar tudo no mesmo ambiente Linux evita vazamento de `PATH` entre Node do Windows (`/mnt/c/Program Files/nodejs`) e Node do Linux.
- **Alerta importante para a Fase 2:** no `claude-agent-acp`, garanta que `ANTHROPIC_API_KEY` **não** esteja definida (caso contrário cobra por API em vez da assinatura) e revalide a política da Anthropic antes de iniciar a Fase 2, dado o histórico de vaivém em junho de 2026.

### 8. Contexto do `agy` (para o gerador da F1-10)

- **Quais arquivos de instrução do projeto o `agy` lê automaticamente** ([antigravity.google/docs/rules.md](https://antigravity.google/docs/rules.md) e documentação interna do sistema de customizações do `agy`, verificado em 2026-12-08):
  1. **`GEMINI.md`** (na raiz do repositório e subdiretórios, subindo do diretório de trabalho até a raiz `.git`);
  2. **`AGENTS.md`** (na mesma busca hierárquica);
  3. **`.agents/rules/*.md`** (e aliases `.agent/`, `_agents/`, `_agent/`) e `.agents/rules.json`;
  4. Regras globais da máquina em **`~/.gemini/config/`**.
- **Comportamento crítico descoberto (contradição com a visão atual):**
  - A deduplicação de regras do `agy` ocorre **por caminho de arquivo resolvido, não por conteúdo**.
  - Logo, quando um projeto contém **`AGENTS.md` e `GEMINI.md` com o mesmo conteúdo** (como especificado em `docs/visao-e-especificacao-fase-1.md` e `docs/arquitetura.md`), o `agy` **injeta ambos integralmente no prompt**, duplicando o texto e consumindo o dobro do orçamento de regras (limite de **24 KB / 24.000 bytes por arquivo** e **20.000 tokens no agregado**; acima disso, regras são rebaixadas para ponteiros de arquivo).
- **Recomendação para a F1-10 (decisão para o Lohran aprovar antes de codar):**
  - **Opção 1 (mais limpa):** gerar apenas **`CLAUDE.md`** (para Claude Code) e **`AGENTS.md`** (lido tanto pelo Codex quanto pelo `agy`), eliminando a geração de `GEMINI.md`.
  - **Opção 2 (se quiser manter os 3 arquivos por legibilidade):** gerar `CLAUDE.md` e `AGENTS.md` completos a partir de `hub/contexto.md`, e deixar `GEMINI.md` ausente (ou como um stub mínimo que não repita `hub/contexto.md`, embora mesmo um stub ainda seria injetado junto com `AGENTS.md` — portanto a Opção 1 é superior).

---

## Passos de instalação do caminho recomendado (WSL2 + Ubuntu)

### Parte 1 — No Windows (PowerShell como Administrador, uma única vez)

1. Instalar o WSL2 com Ubuntu (se ainda não estiver instalado):
   ```powershell
   wsl --install -d Ubuntu
   ```
   *(Reinicie o PC se solicitado e crie seu usuário Linux ao abrir o Ubuntu pela primeira vez.)*
2. Configurar rede espelhada para o loopback entre Windows e WSL2 funcionar sem atrito com o Tailscale — criar/editar `%UserProfile%\.wslconfig`:
   ```ini
   [wsl2]
   networkingMode=mirrored
   ```
   Depois aplicar com:
   ```powershell
   wsl --shutdown
   ```
3. Instalar o [Tailscale para Windows](https://tailscale.com/download/windows), fazer login na sua conta e conferir que o PC aparece no tailnet.

### Parte 2 — Dentro do WSL2 (terminal do Ubuntu)

4. Instalar dependências de compilação (`node-pty` e `better-sqlite3`), sandbox do Claude Code, Git e utilitário para abrir o navegador do Windows:
   ```bash
   sudo apt update
   sudo apt install -y build-essential python3 make git curl bubblewrap socat wslu
   ```
5. Configurar abertura do navegador Windows, desabilitar auto-updates das CLIs e criar a pasta raiz fora do Windows (`/mnt/c` nunca):
   ```bash
   cat <<'EOF' >> ~/.bashrc
   export BROWSER=wslview
   export DISABLE_AUTOUPDATER=1
   export AGY_CLI_DISABLE_AUTO_UPDATE=true
   EOF
   source ~/.bashrc
   mkdir -p ~/StarHub
   ```
6. Instalar o **Node.js 24 LTS** dentro do Linux (via `nvm`, para não misturar com o Node do Windows):
   ```bash
   curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.3/install.sh | bash
   source ~/.bashrc
   nvm install 24
   nvm alias default 24
   node -v
   ```
7. Instalar as três CLIs oficiais:
   - **Claude Code:**
     ```bash
     curl -fsSL https://claude.ai/install.sh | bash
     claude --version
     claude doctor
     ```
   - **Codex CLI (versão fixada):**
     ```bash
     npm install -g @openai/codex@0.174.0
     codex --version
     codex doctor
     ```
   - **Antigravity CLI (`agy`):**
     ```bash
     curl -fsSL https://antigravity.google/cli/install.sh | bash
     agy --version
     ```
     *(Se precisar fixar uma versão específica diferente da última, baixar a release correspondente em `https://github.com/google-antigravity/antigravity-cli/releases` ou gerenciar com `mise`.)*
8. Fazer login interativo uma vez em cada CLI (usando suas assinaturas; se o navegador não abrir automaticamente, usar `BROWSER=echo` ou `codex login --device-auth`):
   ```bash
   claude
   codex login
   agy
   ```
9. Configurar identidade e credenciais do Git no Ubuntu (chave SSH ou credential helper apontando para o Git Credential Manager do Windows) para o botão "Salvar sessão" funcionar sem pedir senha.

### Parte 3 — Publicar o servidor só no Tailscale (PowerShell no Windows)

10. Com o servidor do StarHub rodando no WSL2 em `127.0.0.1:4310`, testar no navegador do próprio Windows em `http://127.0.0.1:4310/api/health`.
11. Publicar com HTTPS apenas dentro do tailnet (**nunca** usar `tailscale funnel`):
    ```powershell
    tailscale serve --bg 4310
    ```
12. Copiar a URL `https://<maquina>.<tailnet>.ts.net` exibida pelo comando para `publicOrigins` em `~/StarHub/config/config.json` e acessar pelo Mac e pelo celular. *(Se a Opção A falhar no teste da F1-15, alternar para a Opção B: habilitar `systemd=true` em `/etc/wsl.conf` e rodar o Tailscale diretamente dentro do Ubuntu.)*

---

## Riscos e o que ficou sem resposta

### Riscos principais

| Risco | Gravidade | Mitigação |
| --- | --- | --- |
| **Duplicação de contexto no `agy`** se `AGENTS.md` e `GEMINI.md` forem gerados com conteúdo idêntico | Alta (afeta F1-10 e cota de tokens) | Ajustar F1-10 para gerar apenas `CLAUDE.md` e `AGENTS.md` (decisão pendente com o Lohran). |
| **Mudança de política da Anthropic para ACP na Fase 2** (`claude-agent-acp` com assinatura Pro/Max) | Alta (para Fase 2) | Fase 1 (binário oficial em terminal embutido) segue segura; reavaliar política antes de iniciar a Fase 2 e manter terminal embutido como plano B definitivo. |
| **Auto-update silencioso** do `claude` e do `agy` quebrando versões fixadas | Média | Exportar `DISABLE_AUTOUPDATER=1` e `AGY_CLI_DISABLE_AUTO_UPDATE=true` no ambiente do servidor e do shell, e checar versões no `detect()`. |
| **WSL2 suspender ou desligar sem sessão aberta no Windows** | Média | Na F1-14/F1-15, configurar tarefa agendada no login do usuário Windows para iniciar o servidor dentro do WSL2 e manter a VM ativa enquanto o PC estiver ligado. |
| **Vazamento de `PATH` do Windows para o WSL2** (`/mnt/c/.../nodejs` ou `claude.exe` no lugar do binário Linux) | Média | Instalar Node e as três CLIs dentro do Linux e validar caminhos resolvidos no `detect()`. Se necessário, desativar `appendWindowsPath` no `/etc/wsl.conf` (lembrando que isso afeta chamar `wslview`/`explorer.exe` sem caminho completo). |

### O que ficou sem resposta oficial conclusiva (validar na F1-15)

1. **Matriz exata de *prebuilds* do `node-pty@1.1.0` por versão do Node (22/24/26):** o repositório `microsoft/node-pty` não publica tabela oficial de compatibilidade nem campo `engines` no `package.json`. No WSL2 isso é baixo risco porque `build-essential` compila em segundos, mas deve ser confirmado com `npm install` no teste real.
2. **Fixação de versão nos scripts nativos (`install.sh` / `install.ps1`) do `claude` e do `agy`:** não encontramos documentação oficial garantindo argumento de versão exata nos scripts `curl`/`irm` do `agy` (fixação exige baixar tag exata das releases do GitHub ou usar `mise`), e o `claude` depreciou o npm (que facilitava `@versão`). Validar na prática como fixar ambos na F1-08/F1-15.
3. **Armazenamento de credenciais (keyring) do `agy` dentro do WSL2 sem ambiente gráfico:** a documentação cita uso do keyring do sistema; não encontramos confirmação oficial de se o `agy` cai automaticamente para armazenamento em arquivo quando não há `gnome-keyring` ativo no WSL2. Testar no primeiro login da F1-15.
4. **Variável para desativar auto-update do `codex` quando instalado pelo script nativo (`install.sh`):** não encontramos confirmação oficial; por isso, para o `codex`, a instalação via `npm install -g @openai/codex@0.174.0` é a forma segura de manter a versão travada.
5. **Data exata da release `v1.5.25`/`1.5.26` do `agy`:** não foi possível confirmar o dia exato de publicação no GitHub Releases via busca pública (confirmado apenas o intervalo de dezembro de 2026).
6. **Cláusula explícita da OpenAI sobre terminal web embutido pessoal:** não existe seção dedicada nos termos públicos da OpenAI equivalente à do Google Antigravity; a conclusão se apoia nas regras gerais de uso da CLI oficial pelo próprio titular da conta.
