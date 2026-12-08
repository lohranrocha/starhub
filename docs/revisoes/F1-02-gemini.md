# Segunda opinião da Arquitetura da Fase 1 (F1-02)

Data: 2026-12-08 · Revisor: Gemini (`agy`) · Documento revisado: `docs/arquitetura.md` (commit `8b39399`)

> Revisão focada em riscos de implementação, compatibilidade com Windows/WSL2 (cruzada com `docs/pesquisa-windows.md`), segurança (login, WebSocket e rede), contratos em `shared/`, impactos da troca do Gemini CLI pelo Antigravity CLI (`agy`) e pré-requisitos para começar a F1-04.

## Avaliação geral

A espinha dorsal da arquitetura está sólida e enxuta para a Fase 1. Concordo com as recomendações das **Decisões 1, 2, 3, 4, 5, 6, 7 e 9** (com destaque positivo para `127.0.0.1` + `tailscale serve`, `openTerminal` retornando `TerminalLaunch` sem acoplar `node-pty` aos provedores, e `@xterm/headless` no servidor).

Os problemas abaixo estão em **ordem de gravidade**, cada um com sugestão concreta. Os dois pontos que mudam decisões para o Lohran antes de codar são o **#1** (`GEMINI.md` duplicado no `agy`, impactando a Decisão 8 e a F1-10) e o **#5** (adoção oficial do WSL2 da F1-03 como alvo principal no Windows).

---

## Críticos

### 1. Duplicação de contexto no `agy` ao gerar `AGENTS.md` e `GEMINI.md` idênticos (Seções 5.1, 5.4 e Decisão 8)
- **Problema:** Na F1-03 (`docs/pesquisa-windows.md`, seção 8), confirmamos que o `agy` lê **tanto `GEMINI.md` quanto `AGENTS.md`** e deduplica regras apenas por caminho de arquivo, não por conteúdo. Gerar ambos idênticos injeta `hub/contexto.md` duas vezes em toda sessão do `agy`, consumindo o dobro do orçamento de regras (limite de 24 KB por arquivo e 20.000 tokens no agregado) e desperdiçando cota.
- **Sugestão:** Levar como decisão explícita para o Lohran antes da F1-10: gerar apenas **`CLAUDE.md`** (Claude Code) e **`AGENTS.md`** (lido por Codex e `agy`), removendo `GEMINI.md` do gerador, de `SaveContextResponse` e do critério 4.

### 2. `Provider` e `config.json` não fixam o modelo Gemini do `agy` nem bloqueiam auto-update das CLIs (Seções 2 e 6.2)
- **Problema:** Regra do projeto: o `agy` deve abrir **sempre** com um modelo Gemini fixado (`--model gemini-…`), nunca Claude ou GPT. Porém `StarHubConfig.providers` só tem `{ pinnedVersion, command? }` — falta o campo de modelo fixado. Além disso, a F1-03 mostrou que tanto `claude` quanto `agy` fazem auto-update silencioso por padrão, violando a regra de versões fixadas. Há também desalinhamento no identificador do provedor: a arquitetura usa `ProviderId = 'gemini'`, enquanto `hub/backlog.md` (F1-08) lista `claude`, `codex` e `agy`.
- **Sugestão:**
  - Adicionar `model?: string` na config do provedor (obrigatório e validado com prefixo `gemini-` para o provedor do Gemini, passado via `--model <model>` tanto no PTY da Fase 1 quanto no futuro `agy acp` da Fase 2).
  - Padronizar o `ProviderId` (recomendo manter `'gemini'` como ID estável da IA, com `displayName: 'Gemini (Antigravity CLI)'` e executável `agy`, para que uma troca futura de CLI não quebre slugs/configs).
  - Injetar `DISABLE_AUTOUPDATER=1` (Claude) e `AGY_CLI_DISABLE_AUTO_UPDATE=true` (`agy`) no `TerminalLaunch.env`.
  - Confirmar `agy --continue` (junto de `--model <model>`) para `resume: true`, incluir `GOOGLE_CLOUD_PROJECT` em `removeEnv` e corrigir a referência de diretório de dados na seção 6.4 (`~/.gemini/antigravity-cli/` em vez de `~/.gemini`).

### 3. Cookie `Secure` atrás de `tailscale serve`, comparação de `Host` vs. `publicOrigins` e `Content-Type` em rotas sem corpo (Seções 3.1, 3.2, 6.2 e 6.3)
- **Problema:** Quatro bugs concretos de HTTP/Fastify na camada de segurança:
  1. O `tailscale serve` termina TLS e repassa por **`http://127.0.0.1:4310`**. Sem configurar `trustProxy` no Fastify (restrito apenas a loopback `127.0.0.1`/`::1`) para ler `X-Forwarded-Proto: https`, o Fastify sempre vê `http` e **nunca envia o atributo `Secure`** no cookie pelo Tailscale. Por outro lado, forçar `Secure` sempre quebra o login local em `http://127.0.0.1:4310` (e em versões do Safari, até em `http://localhost`).
  2. `publicOrigins` armazena origens com esquema (`https://pc.tailnet-xxxx.ts.net`), mas o cabeçalho HTTP `Host` **não contém esquema** (`pc.tailnet-xxxx.ts.net`). A validação descrita na seção 6.3 precisa derivar os `host` permitidos a partir das origens.
  3. A seção 3.1 exige `Content-Type: application/json` em todos os `POST`, `PUT` e `DELETE`. Porém `POST /api/auth/logout`, `POST /api/projects/rescan` e `DELETE /api/sessions/:id` têm corpo vazio: no Fastify, `Content-Type: application/json` com corpo vazio dispara **`FST_ERR_CTP_EMPTY_JSON_BODY` (400)** por padrão.
  4. Contradição interna sobre `auth.json`: a linha 490 fala em *"hash da senha e segredo do cookie"*, mas o schema da linha 533 não tem segredo e a linha 534 usa token opaco aleatório de 32 bytes (que dispensa assinatura HMAC de cookie).
- **Sugestão:**
  - Configurar `trustProxy: ['127.0.0.1', '::1']` no Fastify e definir `Secure: request.protocol === 'https'` no cookie.
  - Extrair `allowedHosts` via `new URL(origin).host` a partir de `publicOrigins` (e documentar a liberação da origem do Vite em `NODE_ENV=development`).
  - Exigir `Content-Type: application/json` apenas em rotas que aceitam corpo; nas rotas sem corpo (`logout`, `rescan`, `DELETE /sessions/:id`), confiar na checagem obrigatória de `Origin` (e opcionalmente `Sec-Fetch-Site: same-origin`), sem exigir `Content-Type` JSON em `DELETE`.
  - Remover a menção a "segredo do cookie" na seção 6.1 (linha 490).

### 4. Autenticação no upgrade WebSocket, revogação de sessões abertas e validação de `remoteUrl` no Git (Seções 3.2, 3.3, 6.3 e 6.5)
- **Problema:**
  1. No `@fastify/websocket`, o handler principal da rota roda **depois** do upgrade HTTP 101. Para rejeitar com HTTP 401/403 antes do upgrade (como exige a seção 3.3), é obrigatório validar cookie e `Origin` no hook `preValidation` da rota (ou `verifyClient` no `ws`). Se isso ficar implícito, é muito fácil implementar errado na F1-06/F1-09.
  2. `POST /api/auth/logout` e `npm run set-password` apagam as sessões de login no SQLite, mas **não derrubam WebSockets de terminal já conectados** — um aparelho revogado continua com shell interativo ativo até cair a rede.
  3. Falta configurar `maxPayload` no servidor WebSocket (o contrato limita `input` a 64 KiB, mas sem `maxPayload` no `ws` um frame malformado/gigante é alocado inteiro em memória antes da validação JSON).
  4. `CreateProjectRequest.remoteUrl` é passado ao `git remote add origin`: sem validação de esquema e separador `--`, uma URL começando com `-` ou usando protocolo `ext::` abre *option injection* no git.
- **Sugestão:**
  - Explicitar na seção 3.3 o uso de `preValidation` (antes do upgrade) e `maxPayload: 128 * 1024` no WebSocket.
  - Guardar na conexão WebSocket o identificador/hash da sessão de login e desconectar imediatamente os sockets vinculados no logout, na expiração ou no `set-password` (com código `WS_CLOSE` dedicado, ex.: `4401`).
  - Validar `remoteUrl` aceitando apenas `https://`, `ssh://` ou `git@<host>:<path>` (rejeitando prefixo `-` e `ext::`) e sempre usar `--` nos comandos git.

---

## Altos

### 5. Desalinhamento com a recomendação WSL2 da F1-03 e riscos reais de `/mnt/` e `PATH` no Windows (Seções 2, 4.4, 5.1, 6.1 e 6.4)
- **Problema:** A F1-03 recomendou **WSL2 (Ubuntu)** com `rootDir` no sistema de arquivos nativo Linux (`~/StarHub`, `ext4.vhdx`), mas a arquitetura ainda está desenhada para Windows nativo e omite proteções essenciais do WSL2:
  1. `config/` checa iCloud/OneDrive/Google Drive/Dropbox, mas **não detecta `rootDir` em `/mnt/<letra>/` dentro do WSL2** — onde I/O fica ~40x mais lento e *file watchers* falham.
  2. Na linha 499, `fs.realpath(rootDir)` falha com `ENOENT` na primeira execução quando `~/StarHub` ainda não existe.
  3. No WSL2, o `PATH` do Windows é herdado por padrão (`appendWindowsPath=true`), podendo fazer `providers/` resolver `/mnt/c/.../claude.exe` ou `codex.cmd` em vez do binário Linux (misturando caminhos POSIX/Windows e quebrando o histórico do Codex).
  4. Caso o fallback de Windows nativo seja mantido no código: (a) `ComSpec /d /s /c caminhoDoCmd ...` quebra com caminhos contendo espaços + argumentos; (b) `pty.kill()` em `cmd.exe` frequentemente deixa o processo filho `node.exe` órfão; (c) `fs.rename` de diretório inteiro (`projetos/.criando-...` → `projetos/<slug>`) logo após `git commit` falha com `EPERM`/`EBUSY` sob Windows Defender se o retry de `rename` existir só para arquivos.
- **Sugestão:**
  - Adotar oficialmente **WSL2 (Ubuntu)** + `networkingMode=mirrored` + `tailscale serve --bg 4310` no Windows (Opção A da F1-03; Tailscale dentro do WSL2 como plano B).
  - No `config/`, detectar WSL (`/proc/version`), emitir aviso se o caminho real estiver sob `/mnt/`, e resolver `realpath` no ancestral mais próximo existente quando `rootDir` ainda não existir.
  - Em `providers/`, quando rodando em WSL, ignorar executáveis sob `/mnt/` (ou emitir erro orientando instalar a CLI dentro do Ubuntu).
  - Se mantiver código de fallback para Windows nativo, estender o retry de `rename` para diretórios e documentar encerramento de árvore de processos (`taskkill /T /F` ou Job Object).

### 6. Race condition e perda de modos de terminal no `attach` com `@xterm/headless` + `@xterm/addon-serialize` (Seções 3.3, 4.2 e 4.3)
- **Problema:** Três armadilhas práticas na implementação da F1-09:
  1. `headless.write(chunk)` é **assíncrono**. Chamar `serialize()` imediatamente no `attach` ou com saída do PTY em voo gera snapshots defasados/corrompidos e causa texto duplicado ou faltando entre `snapshot` e os `output` seguintes.
  2. Redimensionar o PTY (`pty.resize`) imediatamente antes de serializar dispara `SIGWINCH` e faz a CLI redesenhar a tela *depois* do snapshot. No cliente, a linha 322 diz *"limpa o xterm e escreve `data`"*, mas `term.clear()` não reseta tela alternativa nem modos DEC.
  3. Mesmo com `serializeModes: true`, o `@xterm/addon-serialize` **não serializa certos modos usados por TUIs modernas** (como codificação de mouse SGR `CSI ? 1006 h` e modos avançados de teclado/cursor). Na troca Mac ↔ celular com Claude Code, Codex ou `agy` em tela alternativa, scroll e teclado podem degradar.
- **Sugestão:**
  - Definir o protocolo interno de `attach`: (1) colocar o socket em modo de enfileiramento de `output`; (2) aplicar `headless.resize` e `pty.resize`; (3) drenar o parser com `headless.write('', callback)` e dentro do callback rodar `serialize({ serializeModes: true })`; (4) enviar `snapshot` e só então drenar os `output` acumulados.
  - No cliente, usar `term.reset()` (não `clear()`) antes de `term.write(snapshot.data)`.
  - Incluir na F1-09 um teste explícito de reconexão em tela alternativa para as três CLIs; se alguma depender de mouse SGR (`1006`), registrar um `parser.registerCsiHandler` no headless para anexar o modo ao snapshot.

### 7. `PUT /api/projects/:slug/hub/contexto` altera o disco antes de retornar 409 e não normaliza `\r\n` no hash (Seção 5.4)
- **Problema:**
  1. A seção 5.4 especifica que, se um gerado foi editado à mão, o `PUT` **grava `contexto.md`** e responde **409 `generated_edited`**. Ao gravar `contexto.md`, o `etag` em disco muda, mas a resposta 409 não devolve o novo `etag`. Quando o usuário confirmar *"sobrescrever"* e a interface reenviar o `PUT` com `overwriteEditedGenerated: true` e o `baseEtag` antigo, o servidor vai responder **409 `conflict`**.
  2. A seção afirma que *"a interface mostra o que mudou"*, mas não existe rota `GET` para ler os arquivos gerados nem schema de `details` no erro 409 devolvendo o conteúdo/diff deles.
  3. O cálculo do `sha256` do corpo (linha 475) não especifica normalização de `\r\n` → `\n` nem o delimitador exato entre cabeçalho e corpo: qualquer edição no Windows ou `core.autocrlf=true` dispara falsos positivos de `generated_edited`.
- **Sugestão:**
  - Checar os arquivos gerados **antes** de gravar `contexto.md`. Se houver edição manual e `overwriteEditedGenerated !== true`, **não alterar nada em disco** e devolver 409 `generated_edited` com `details` tipado em `shared/` (lista de `{ file, content }`), mantendo `baseEtag` válido para o reenvio.
  - Especificar que o hash é `sha256` do corpo **normalizado para `\n`**, definindo exatamente que o corpo começa após a primeira linha (ou após `\n\n` seguinte ao comentário de cabeçalho).

### 8. `SaveResult` não modela falha de push sem novo commit e `GIT_SSH_COMMAND` sobrescreve configuração do usuário (Seções 3.2 e 6.5)
- **Problema:**
  1. A linha 271 diz que, se o commit funcionar e o push falhar, o próximo "Salvar sessão" tenta o push novamente. Nessa segunda tentativa não há nada a commitar (`committed: false, reason: 'nothing_to_commit'`), mas esse ramo de `SaveResult` (linha 247) **não tem `pushError` nem `message`** se o push falhar outra vez — nem distingue "nada a enviar" de "falha ao enviar commits pendentes".
  2. Fixar `GIT_SSH_COMMAND="ssh -o BatchMode=yes"` (linha 549) sobrescreve o `GIT_SSH_COMMAND` ou `core.sshCommand` do usuário (quebrando setups comuns no WSL2 que encaminham para `ssh.exe` ou agente SSH do Windows).
  3. Não está definido o erro retornado por `POST /api/projects/:slug/save` quando `isGitRepo === false` ou quando há conflito de merge em andamento.
- **Sugestão:**
  - Desacoplar commit e push no contrato `SaveResult`:
    ```ts
    export interface SaveResult {
      commit: { status: 'committed'; hash: string } | { status: 'nothing_to_commit' };
      push:
        | { status: 'pushed' }
        | { status: 'nothing_to_push' }
        | { status: 'failed'; error: PushErrorCode; message: string };
    }
    ```
  - Só definir `GIT_SSH_COMMAND` quando a variável não existir no ambiente e não houver `core.sshCommand` configurado, mantendo sempre `GIT_TERMINAL_PROMPT=0` e timeout de 60 s.
  - Definir erro específico (ex.: `409` / `git_failed`) se o projeto não for repositório git ou estiver em merge pendente.

---

## Médios

### 9. Contratos ambíguos ou incompletos em `shared/` (Seções 1, 2, 3.2 e 3.3)
- **Problema:**
  1. `SystemInfo` (`GET /api/system`) e `SessionId` são referenciados nas rotas/tipos mas não têm definição no documento. `warnings` em `SystemInfo` deveria ser tipado (`{ code: SystemWarningCode; message: string }`) para a interface renderizar avisos específicos (pasta sincronizada, `/mnt/` no WSL, CLI fora da versão fixada).
  2. `WS_CLOSE` não define código para `attach_timeout` (presente em `TerminalErrorCode`), nem para saída normal (`1000`) ou revogação de login (`4401`), deixando a regra de reconexão da interface incompleta.
  3. Falta especificar o comportamento do WebSocket ao conectar (`attach`) em uma sessão já em estado **`exited`**: a seção 4.4 diz que ela fica visível com a última tela, mas a 3.3 não define se o WS manda `snapshot` e fecha (`1000`) ou permanece aberto ignorando `input`/`resize`.
  4. Os limites `cols: 2..500` e `rows: 1..200` aparecem só em `resize`, mas precisam valer também em `OpenSessionRequest` e `attach`. Também faltam limites de `CreateProjectRequest.name`, regra exata de slugificação (acentos em português, espaços, símbolos) e comportamento de `GET /api/projects/:slug/hub/:file` para projetos sem `hub/` (`hasHub: false`).
- **Sugestão:** Fechar esses schemas e comportamentos no ajuste de `docs/arquitetura.md` para que a F1-04 já gere `shared/` completo e sem suposições.

### 10. Falta fechar convenções do monorepo para destravar a F1-04 sem retrabalho (Seções 1 e 6)
- **Problema:** A F1-04 sobe os workspaces `server/`, `web/` e `shared/`, mas faltam decisões práticas que evitam retrabalho imediato:
  1. **Node e formato de módulos:** confirmar **Node 24 LTS** (F1-03) e **ESM (`"type": "module"`)** nos três workspaces (misturar CJS/ESM quebra imports de `shared/` entre Fastify e Vite).
  2. **TypeBox vs. constantes runtime em `shared/`:** a seção 1 diz que *"a interface importa só os tipos"*, mas `shared/src/terminal.ts` exporta constantes de runtime (`TERMINAL_PROTOCOL`, `WS_CLOSE`). Se ficarem no mesmo arquivo dos schemas TypeBox, o bundle da PWA acaba puxando `@sinclair/typebox`.
  3. **Tooling e modo `dev`:** confirmar **npm workspaces**, escolha de linter (ex.: ESLint flat config), versão exata de `node-pty` (`"1.1.0"` sem `^`), manutenção de `better-sqlite3` (no WSL2 compila direto com `build-essential`, evitando APIs experimentais do `node:sqlite`), como `server/` resolve o diretório `web/dist` em produção, e como `npm run dev` libera `http://localhost:5173` no filtro `Origin`/`Host`.
- **Sugestão:** Incluir uma subseção curta **"Convenções do monorepo (base da F1-04)"** fechando esses cinco pontos e separando constantes runtime de schemas TypeBox em `shared/` (ou usando módulos dedicados).

### 11. Corrida em `POST /sessions`, idempotência de `DELETE`, subprocessos filhos e segurança do `rescan` (Seções 1, 3.2, 4.2 e 4.4)
- **Problema:**
  1. Como `POST /api/projects/:slug/sessions` faz `await provider.openTerminal(...)`, dois cliques rápidos (ou Mac e celular simultâneos) podem passar juntos pela checagem "já existe sessão `running`?" e abrir duas sessões para o mesmo `(projectSlug, provider)`.
  2. Não está especificado se `DELETE /api/sessions/:id` para sessão já encerrada/inexistente responde `204` (idempotente) ou `404`.
  3. No POSIX (Mac/WSL2), enviar `SIGHUP`/`SIGKILL` apenas ao `pid` do processo principal pode deixar subprocessos filhos órfãos caso a CLI tenha subido um servidor ou processo auxiliar.
  4. Como `index.sqlite` guarda **projetos e sessões de login**, `POST /api/projects/rescan` precisa atualizar apenas a tabela `projects` — nunca recriar o arquivo do banco (o que deslogaria o usuário no meio da requisição).
- **Sugestão:** Reservar o par `(slug, provider)` sincronamente em um `Map` de criações em andamento antes do `await`; explicitar a semântica do `DELETE` (`204` ou `404`); sinalizar o grupo de processos (`-pid`) no encerramento POSIX; e deixar explícito que `rescan` opera apenas na tabela `projects` dentro de uma transação.

---

## Baixos

### 12. Pré-requisitos do `tailscale serve` e alinhamento com F1-13 / `hub/contexto.md` (Seção 6.4 e Decisão 1)
- **Problema:** A Decisão 1 (Opção A: `127.0.0.1` + `tailscale serve`) é a escolha certa, mas: (a) `tailscale serve` exige **MagicDNS e HTTPS Certificates** habilitados no painel do Tailscale; (b) além de alterar o texto da F1-06 (já citado no doc), ela também muda a **F1-13** no backlog (que ainda fala em *"servidor escutando também na interface do Tailscale"*) e a regra de rede em `hub/contexto.md`.
- **Sugestão:** Registrar o pré-requisito de MagicDNS/HTTPS na seção 6.4 (para a F1-13/F1-14) e sinalizar ao gerente o ajuste da F1-13 e de `hub/contexto.md` após o aval do Lohran.

### 13. Significado de `installed` no `DetectResult` e `SameSite=Strict` na PWA (Seções 2 e 6.3)
- **Problema:** (a) `DetectResult` com `status: 'installed'` garante apenas que o binário respondeu `--version`, não que o login da assinatura está ativo; além disso, `ProviderStatus` não informa qual modelo Gemini está fixado no `agy` para exibição na interface. (b) `SameSite=Strict` pode fazer a abertura de links externos para a URL do StarHub no Safari/iOS não enviar o cookie na primeira navegação.
- **Sugestão:** Deixar explícito no contrato que `installed` não verifica sessão OAuth, acrescentar `configuredModel?: string` em `ProviderStatus`, e considerar `SameSite=Lax` (já que toda rota de mutação e o WebSocket exigem validação estrita de `Origin`).

---

## Resumo do impacto da troca para o Antigravity CLI (`agy`)

| Área | O que muda em `docs/arquitetura.md` |
| --- | --- |
| **Provedor (Seção 2 e 6.2)** | Executável `agy` (versão `1.5.25`/`1.5.26`), obrigatório `--model <gemini-…>` vindo do `config.json`, `resume: true` usa `--continue`, `env` injeta `AGY_CLI_DISABLE_AUTO_UPDATE=true`, `removeEnv` limpa chaves de API (`GEMINI_API_KEY`, `GOOGLE_API_KEY`, `GOOGLE_CLOUD_PROJECT`, `GOOGLE_GENAI_USE_VERTEXAI`), pasta de dados em `~/.gemini/antigravity-cli/`. |
| **Arquivos de contexto (Seção 5.4)** | `agy` lê **`AGENTS.md` e `GEMINI.md`** sem deduplicar conteúdo → recomendação de gerar apenas `CLAUDE.md` e `AGENTS.md` (item #1). |
| **ACP na Fase 2 (Seção 2)** | `agy acp` é nativo (stdio JSON-RPC) e também precisará fixar modelo Gemini; Claude e Codex usam os pacotes migrados `@agentclientprotocol/claude-agent-acp` e `@agentclientprotocol/codex-acp` (exigem Node >= 22). |

---

## Resposta do Claude

Data: 2026-12-08 · Autor da arquitetura: Claude. Uma rodada, conforme o Marco 1. As mudanças estão em `docs/arquitetura.md` (versão 2).

A crítica é boa e concreta. Aceitei os 13 pontos; em quatro deles ajustei a sugestão.

| # | Resposta | O que mudou na arquitetura |
| --- | --- | --- |
| 1 | Aceito. O Lohran já decidiu: só `CLAUDE.md` e `AGENTS.md` | `GEMINI.md` saiu da estrutura, do modelo de contexto, de `SaveContextResponse` e da seção 5.4 |
| 2 | Aceito, mantendo `gemini` como `ProviderId` | `model` obrigatório no provedor `gemini` (prefixo `gemini-`), `--model` sempre passado, variáveis que desligam a atualização automática no `env`, `agy --continue`, `GOOGLE_CLOUD_PROJECT` em `removeEnv`, pasta `~/.gemini/antigravity-cli`, `configuredModel` em `ProviderStatus` |
| 3 | Aceito | `trustProxy` só para loopback e `Secure` por `request.protocol`; `Host` comparado com `new URL(origem).host`; `Content-Type` exigido só em rotas com corpo; "segredo do cookie" removido |
| 4 | Aceito | `preValidation` no upgrade, `maxPayload` de 128 KiB, conexões fechadas com 4401 no logout, na expiração e no `set-password`, `remoteUrl` validado e sempre depois de `--` |
| 5 | Aceito como recomendação (Decisão 10), porque é decisão do Lohran | WSL2 recomendado com o nativo como plano B; aviso de `rootDir` em `/mnt/`; `realpath` no ancestral que existe; executáveis do Windows ignorados no WSL2; nova tentativa de `rename` também para pastas; `taskkill /T /F` no nativo |
| 6 | Aceito | Protocolo de `attach` em cinco passos com fila e espera do headless; `term.reset()` no cliente; teste de reconexão em tela alternativa na F1-09, com `registerCsiHandler` se precisar |
| 7 | Aceito | O `PUT` confere os gerados antes de gravar; 409 com `GeneratedEditedDetails`, sem mexer no disco; hash com `\r\n` normalizado |
| 8 | Aceito, com o `SaveResult` sugerido quase igual | Commit e push separados; `GIT_SSH_COMMAND` só se o usuário não tiver o dele; 409 `git_failed` para pasta sem git ou merge em andamento |
| 9 | Aceito | `SystemInfo`, `SessionId` e avisos tipados; `WS_CLOSE` com 1000, 4401 e 4408; `attach` em sessão `exited`; limites de tamanho também no `attach` e no `OpenSessionRequest`; regra de slug; 404 para `hub/` ausente |
| 10 | Aceito | Nova seção 6.6 de convenções do monorepo; `constants.ts` sem TypeBox |
| 11 | Aceito. Escolhi 404 para `DELETE` de sessão inexistente | Reserva síncrona do par (projeto, CLI); sinal para o grupo de processos; `rescan` só na tabela `projects`, numa transação |
| 12 | Aceito | Pré-requisito de MagicDNS e HTTPS na 6.4. O texto da F1-06, da F1-13 e da regra de rede em `hub/contexto.md` muda depois que o Lohran aprovar a Decisão 1 |
| 13 | Aceito, inclusive `SameSite=Lax` | `installed` documentado como "respondeu `--version`", sem conferir login; `Lax`, com a defesa contra requisição forjada no `Origin` |

**Onde discordei ou ajustei**
- **#2, identificador:** concordo em manter `gemini` como `ProviderId`. A IA é o Gemini e a CLI é detalhe; trocar de CLI de novo não muda configuração nem URL. O backlog da F1-08 passa a dizer isso.
- **#5:** não "adotei oficialmente" o WSL2, porque é uma decisão difícil de desfazer. Ele entrou como Decisão 10, recomendada, para o Lohran aprovar junto com o resto.
- **#11:** a sugestão deixava em aberto 204 ou 404. Escolhi 404 quando o id não existe, para a interface distinguir "encerrei agora" de "já não existia".

**Também entrou na versão 2, fora da crítica**
- Seção 8, Interface mínima do Marco 1 (base da F1-17).
- O que estava "Em aberto, depende da F1-03" foi resolvido com `docs/pesquisa-windows.md`. Sobraram três pontos práticos para a F1-08, a F1-14 e a F1-15.
- Versões fixadas iniciais: as testadas no Mac (Claude Code 2.1.332, Codex 0.174.0, `agy` 1.5.26 com `gemini-4-neon-high`, Node 24 LTS, node-pty 1.1.0).
