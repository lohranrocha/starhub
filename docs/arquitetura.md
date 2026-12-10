# Arquitetura da Fase 1

> **Desatualizada desde 2026-12-10.** Descreve o app web. O StarHub passou a ser um app nativo em Swift; a nova versão é a F1-19. Seguem valendo os arquivos `hub/` (seção 5) e as regras sobre as CLIs.

Documento de decisão da tarefa F1-02. Define o que as tarefas F1-04 a F1-13 vão implementar. Os tipos aparecem só esboçados; o código de verdade nasce em `shared/` na F1-04.

**Estado:** versão 2, aprovada pelo Lohran em 2026-12-08, depois da segunda opinião do Gemini (`docs/revisoes/F1-02-gemini.md`, com a resposta do Claude no fim). As recomendações da seção 7 valem como decididas.

**Glossário curto**

- **Sessão de terminal:** um processo de CLI (`claude`, `codex` ou `agy`) rodando num PTY no servidor.
- **Gemini:** a IA. A CLI que a abre é o Antigravity CLI (`agy`), sempre com um modelo Gemini fixado. O identificador do provedor é `gemini`; o executável, `agy`.
- **Salvar sessão:** o botão que faz commit e push do projeto. Não tem relação com a sessão de terminal; o nome fica porque já está na especificação.
- **Sessão de login:** o cookie que prova que quem chama a API digitou a senha.
- **Projeto:** uma pasta em `<rootDir>/projetos/<slug>` com repositório git e `hub/`.

## Visão geral

```
 Celular / Mac (PWA)                          PC (Windows ou Mac)
 ┌───────────────────┐   HTTPS + WSS     ┌─────────────────────────────────────────────┐
 │ React + xterm.js  │ ── só no tailnet ─▶ tailscale serve (HTTPS, nome *.ts.net)      │
 └───────────────────┘                   │        │ http://127.0.0.1:4310             │
                                         │        ▼                                    │
                                         │  Servidor Fastify (um processo Node)        │
                                         │   ├─ REST /api/*   ├─ WS /ws/terminal/:id   │
                                         │   ├─ PWA estática  └─ node-pty ─▶ CLIs      │
                                         │        │                                    │
                                         │        ▼                                    │
                                         │  <rootDir>/projetos/<slug>  (git + hub/)    │
                                         │  <rootDir>/config  ·  <rootDir>/cache       │
                                         └─────────────────────────────────────────────┘
                                                          │ git push (credenciais do sistema)
                                                          ▼
                                                   GitHub privado
```

- Um único processo Node no PC roda as CLIs, guarda os projetos e serve a PWA já compilada. Interface e API ficam na mesma origem, então não existe CORS.
- O servidor escuta só em `127.0.0.1`. O acesso do Mac e do celular chega pelo `tailscale serve`, que publica a porta com HTTPS apenas dentro do tailnet. Ver [Decisão 1](#decisão-1-como-o-servidor-fica-acessível-pelo-tailscale).
- No desenvolvimento, o Vite roda na porta dele e repassa `/api` e `/ws` para o Fastify.
- No Windows, o servidor e as CLIs rodam no WSL2 (Ubuntu). Ver [Decisão 10](#decisão-10-windows-nativo-ou-wsl2).

## 1. Módulos do servidor

Estrutura em `server/src/`. Cada módulo exporta um serviço (regra de negócio, testável sem HTTP) e, quando precisa, um plugin Fastify com as rotas. As rotas só validam entrada, chamam o serviço e formatam a resposta.

| Módulo | Responsabilidade | Depende de | Tarefa |
| --- | --- | --- | --- |
| `main.ts` | Lê `--root` e `STARHUB_ROOT`, carrega a config, monta o app, escuta, trata `SIGINT`/`SIGTERM` (encerra os PTYs e avisa os clientes). | todos | F1-04 |
| `app.ts` | Cria o Fastify, registra plugins na ordem: segurança, autenticação, rotas, arquivos estáticos da PWA. | todos | F1-04 |
| `config/` | Resolve `rootDir` e as pastas derivadas, lê e valida `config.json`, cria pastas que faltam, detecta pasta sincronizada (iCloud, OneDrive, Google Drive, Dropbox) e, no WSL2, `rootDir` em `/mnt/`, e gera avisos. | nenhum | F1-05 |
| `security/` | Confere `Host` e `Origin` contra `publicOrigins`, cabeçalhos de segurança (CSP, `X-Frame-Options`), exige `Content-Type: application/json` nas rotas que recebem corpo. | `config/` | F1-06 |
| `auth/` | Hash da senha (scrypt), login e logout, sessões de login no SQLite, limite de tentativas, hook que responde 401 em tudo que não é público, comando de linha `set-password`. | `config/`, `index/` | F1-06 |
| `index/` | Abre o SQLite em `<rootDir>/cache/index.sqlite`, cria as tabelas, e reconstrói o índice de projetos varrendo `<rootDir>/projetos`. Nada aqui é fonte da verdade. | `config/` | F1-07 |
| `projects/` | Valida slug, cria projeto (pasta temporária, modelos `hub/`, `git init`, commit inicial, renomeia para o nome final), lista, detalha, lê e grava arquivos `hub/` com controle de versão por etag. Guarda os modelos em `projects/templates/`. | `config/`, `index/`, `context/`, `git/` | F1-07 |
| `providers/` | Um arquivo por IA (`claude.ts`, `codex.ts`, `gemini.ts`, que abre o `agy`), registro dos provedores, resolução do executável no `PATH` (com `PATHEXT` no Windows; no WSL2, ignora executáveis do Windows em `/mnt/`), cache do `detect()`. | `config/` | F1-08 |
| `terminal/` | Gerenciador de sessões de terminal: cria o PTY a partir do que o provedor devolve, mantém o estado da tela num xterm headless, controla qual cliente está conectado, rota WebSocket, encerramento. | `providers/`, `projects/` | F1-09 |
| `context/` | Gera `CLAUDE.md` e `AGENTS.md` a partir de `hub/contexto.md`, com cabeçalho e hash; detecta edição manual nos gerados. Função pura mais uma camada fina de escrita em disco. | nenhum | F1-10 |
| `git/` | Wrapper do simple-git: `init`, commit inicial, status resumido, Salvar sessão (add, commit, push). Ambiente sempre não interativo. | nenhum | F1-07, F1-11 |
| `fs/` (utilitário) | Escrita atômica (arquivo temporário e `rename`, com nova tentativa no Windows quando o arquivo ou a pasta está aberta), checagem de que um caminho fica dentro de `projetos/`. | nenhum | F1-05 |

**Regras que valem para todos os módulos**

- Caminhos só com `path.join`/`path.resolve` a partir de `rootDir`. Todo caminho que vem de fora (slug, nome de arquivo) passa pela checagem do `fs/` antes de tocar o disco.
- Processos só com `node-pty` ou `child_process.execFile`/`spawn` com argumentos em array. Nunca `shell: true` com texto montado.
- O log (pino, do Fastify) nunca registra senha, cookie, entrada ou saída de terminal.

**Estrutura de `shared/`**

```
shared/src/
  ids.ts          # ProviderId, ProjectSlug, SessionId
  api.ts          # tipos das rotas REST (corpo e resposta)
  terminal.ts     # mensagens WebSocket do terminal
  providers.ts    # ProviderStatus, InstallHint
  errors.ts       # ApiError e os códigos de erro
  constants.ts    # valores usados em tempo de execução (TERMINAL_PROTOCOL, WS_CLOSE, limites); não importa TypeBox
```

Cada tipo é declarado como schema TypeBox e o tipo TypeScript vem de `Static<typeof Schema>`. Assim o Fastify valida o REST com o mesmo schema, o servidor valida as mensagens WebSocket com o mesmo validador (Ajv) e a interface importa só os tipos (`import type`, que some na compilação). O que a interface usa em tempo de execução fica em `constants.ts`, que não importa TypeBox, para o TypeBox não entrar no pacote da PWA. Abaixo os tipos aparecem já como TypeScript, para leitura.

## 2. Interface `Provider`

Vive em `server/src/providers/types.ts`; os tipos que a interface também usa ficam em `shared/src/providers.ts`.

```ts
// shared/src/ids.ts
export type ProviderId = 'claude' | 'codex' | 'gemini'; // a IA, não a CLI: 'gemini' abre o agy
export type SessionId = string;                         // UUID v4

// shared/src/providers.ts
export interface InstallHint {
  /** Comando para o sistema atual, com a versão fixada. Ex.: "npm install -g @openai/codex@<versão>". */
  command: string;
  docsUrl: string;
  /** Observação curta, ex.: "depois rode `agy` uma vez para fazer login". */
  note?: string;
}

export type DetectResult =
  | {
      status: 'installed';     // só diz que --version respondeu; não confere o login da assinatura
      version: string;          // como a CLI informou em --version
      pinnedVersion: string;    // versão testada, vinda da config
      matchesPin: boolean;      // false gera aviso na interface, não bloqueia
      executable: string;       // caminho absoluto resolvido
    }
  | { status: 'missing'; pinnedVersion: string; install: InstallHint }
  | { status: 'error'; message: string; install: InstallHint }; // achou mas --version falhou ou estourou o tempo

export interface ProviderStatus {
  id: ProviderId;
  displayName: string;          // "Claude Code", "Codex", "Gemini (Antigravity CLI)"
  detection: DetectResult;
  configuredModel?: string;     // só no gemini: o modelo fixado no config.json
  checkedAt: string;            // ISO 8601
}
```

```ts
// server/src/providers/types.ts
export interface TerminalOptions {
  /** Retomar a última conversa da própria CLI nesta pasta (ex.: `claude --continue`). */
  resume: boolean;
}

/** O que o módulo terminal precisa para criar o PTY. O provedor não cria processo. */
export interface TerminalLaunch {
  file: string;                 // executável absoluto (no Windows, pode ser cmd.exe; ver abaixo)
  args: string[];
  cwd: string;                  // sempre o projectDir recebido
  /** Variáveis a acrescentar ou sobrescrever no ambiente herdado. */
  env: Record<string, string>;
  /** Variáveis que precisam sair do ambiente herdado antes de abrir a CLI. */
  removeEnv: string[];
}

export interface Provider {
  readonly id: ProviderId;
  readonly displayName: string;
  readonly capabilities: { terminal: true; acp: false };

  detect(): Promise<DetectResult>;

  /** Monta o comando para abrir a CLI interativa em projectDir. Falha se a CLI não estiver instalada. */
  openTerminal(projectDir: string, options: TerminalOptions): Promise<TerminalLaunch>;

  // Fase 2, reservado: openAcpSession(projectDir: string): Promise<AcpSession>
  // Entra como método opcional junto com capabilities.acp: boolean. Os provedores
  // da Fase 1 não mudam quando isso acontecer. Não declarar nada na Fase 1.
}
```

**Comportamento esperado**

- `detect()` roda `<cli> --version` com `execFile`, tempo limite de 10 s, e guarda o resultado em cache até o próximo `GET /api/providers?refresh=1` ou reinício. Os provedores usam a mesma função de resolução de executável.
- **Windows nativo (plano B, ver Decisão 10):** no WSL2 nada disto se aplica. No nativo, CLIs instaladas pelo npm viram `.cmd` (ex.: `codex.cmd`). O Node não executa `.cmd` sem shell desde a correção da CVE-2024-27980, e o node-pty também não. Quando a resolução encontra `.cmd` ou `.bat`, o `TerminalLaunch` vira `file: process.env.ComSpec`, `args: ['/d', '/s', '/c', caminhoDoCmd, ...argsDaCli]`. Os argumentos das CLIs são fixos no código, nunca vêm do usuário. Se a CLI tiver `.exe` (instaladores nativos do Claude Code e do `agy`), usa direto. Para encerrar, a árvore de processos inteira (`taskkill /T /F /PID`), senão o `node.exe` filho fica órfão.
- **Sem API, também no ambiente:** cada provedor lista em `removeEnv` as variáveis que fariam a CLI cobrar por token em vez de usar a assinatura (por exemplo `ANTHROPIC_API_KEY`, `ANTHROPIC_AUTH_TOKEN`, `OPENAI_API_KEY`, `CODEX_API_KEY`, `GEMINI_API_KEY`, `GOOGLE_API_KEY`, `GOOGLE_GENAI_USE_VERTEXAI`, `GOOGLE_CLOUD_PROJECT`). A lista exata por CLI é confirmada na F1-08. O terminal remove essas variáveis e registra um aviso (só o nome da variável) se alguma existia.
- `env` sempre inclui `TERM=xterm-256color` e `COLORTERM=truecolor`. Variáveis `STARHUB_*` do servidor nunca chegam às CLIs.
- **Versão fixada também no ambiente:** `env` desliga a atualização automática: `DISABLE_AUTOUPDATER=1` (Claude Code) e `AGY_CLI_DISABLE_AUTO_UPDATE=true` (`agy`). O Codex instalado pelo npm com versão exata não se atualiza sozinho. Na sessão em que esta arquitetura foi revisada, o `agy` se atualizou sozinho de 1.5.25 para 1.5.26.
- **Modelo do Gemini:** o provedor `gemini` sempre passa `--model <modelo>` com o valor de `providers.gemini.model`. O `config/` não deixa o servidor subir se esse valor faltar ou não começar com `gemini-`. O `agy` oferece modelos Claude e GPT; o StarHub nunca os usa por ele.
- `resume: true` acrescenta a opção de retomada da própria CLI (`claude --continue`, `codex resume --last`, `agy --continue`). Os argumentos exatos são confirmados na F1-08 com as versões fixadas, inclusive se o `agy --continue` retoma a conversa da pasta atual ou a última de qualquer pasta.

## 3. Contratos: API REST e WebSocket do terminal

### 3.1 Regras gerais

- Prefixo `/api`. Corpo e resposta em JSON. Datas em ISO 8601 (UTC).
- **Rotas públicas (sem login):** arquivos estáticos da PWA, `POST /api/auth/login`, `GET /api/health` (responde só `{ "ok": true }`). Todo o resto responde 401 sem sessão de login, inclusive o upgrade do WebSocket.
- Métodos que alteram estado (`POST`, `PUT`, `DELETE`) exigem `Origin` presente em `publicOrigins`. Rotas que recebem corpo exigem também `Content-Type: application/json`. Rotas sem corpo (`logout`, `rescan`, `DELETE /sessions/:id`) vão sem `Content-Type`, porque o Fastify responde 400 a JSON vazio; ficam protegidas pelo `Origin`.
- Atrás do `tailscale serve`, o TLS termina no Tailscale e a requisição chega por `http://127.0.0.1`. O Fastify usa `trustProxy: ['127.0.0.1', '::1']` para ler `X-Forwarded-Proto` e `X-Forwarded-Host`, e `request.protocol === 'https'` decide o `Secure` do cookie.
- Erro sempre neste formato:

```ts
// shared/src/errors.ts
export type ApiErrorCode =
  | 'unauthorized' | 'rate_limited' | 'bad_request' | 'forbidden_origin'
  | 'not_found' | 'project_exists' | 'invalid_slug'
  | 'conflict'              // etag diferente: o arquivo mudou desde a leitura
  | 'generated_edited'      // arquivos gerados foram editados à mão (ver 5.4)
  | 'git_identity_missing' | 'git_failed' | 'provider_missing' | 'session_limit'
  | 'internal';

export interface ApiError {
  error: { code: ApiErrorCode; message: string; details?: Record<string, unknown> };
}
```

### 3.2 Rotas

| Método e rota | Corpo | Resposta | Observações |
| --- | --- | --- | --- |
| `POST /api/auth/login` | `{ password }` | 204 e cookie | 401 senha errada; 429 com `details.retryAfterSeconds` |
| `POST /api/auth/logout` | | 204 | Apaga a sessão de login no servidor |
| `GET /api/auth/me` | | `{ authenticated: true }` | 401 se não estiver logado. A PWA usa para decidir se mostra a tela de login |
| `GET /api/health` | | `{ ok: true }` | Pública, sem nenhuma outra informação |
| `GET /api/system` | | `SystemInfo` | `rootDir`, sistema, WSL, versão do servidor e avisos tipados |
| `GET /api/providers` | `?refresh=1` opcional | `ProviderStatus[]` | |
| `GET /api/projects` | | `ProjectSummary[]` | Vem do índice SQLite |
| `POST /api/projects` | `CreateProjectRequest` | 201 `ProjectDetail` | 409 `project_exists`; 400 `invalid_slug`; 400 `bad_request` se `remoteUrl` não for `https://`, `ssh://` ou `git@host:caminho`; 412 `git_identity_missing` |
| `POST /api/projects/rescan` | | `ProjectSummary[]` | Reconstrói o índice de projetos: só a tabela `projects`, numa transação, nunca o arquivo inteiro (que também guarda as sessões de login). Também roda ao subir o servidor |
| `GET /api/projects/:slug` | | `ProjectDetail` | |
| `GET /api/projects/:slug/hub/:file` | | `HubFile` | `file` ∈ `contexto`, `backlog`, `decisoes`. 404 se o projeto não tem `hub/` |
| `PUT /api/projects/:slug/hub/contexto` | `SaveContextRequest` | `SaveContextResponse` | Grava e gera `CLAUDE.md` e `AGENTS.md`. 409 `conflict` ou `generated_edited` (ver 5.4). Na Fase 1 só o contexto é editável pela interface |
| `POST /api/projects/:slug/save` | `{ message?: string }` | `SaveResult` | Salvar sessão: commit e push. 409 `git_failed` com `details.reason` (`not_a_repo` ou `merge_in_progress`) antes de tentar |
| `GET /api/sessions` | | `TerminalSessionInfo[]` | Todas as sessões de terminal vivas ou encerradas ainda não descartadas |
| `POST /api/projects/:slug/sessions` | `OpenSessionRequest` | 201 ou 200 `TerminalSessionInfo` | 201 se criou; 200 se já existia uma rodando para o mesmo projeto e CLI |
| `DELETE /api/sessions/:id` | | 204 | Encerra a CLI (se rodando) e descarta a sessão. 404 se o id não existe (já descartada ou servidor reiniciado) |

```ts
// shared/src/api.ts
export type ProjectSlug = string; // ^[a-z0-9][a-z0-9-]{0,62}$, sem nomes reservados do Windows

export interface ProjectSummary {
  slug: ProjectSlug;
  name: string;            // primeiro título "# " de hub/contexto.md; se não houver, o slug
  hasHub: boolean;         // existem os três arquivos hub/ (contexto, backlog, decisoes)
  isGitRepo: boolean;
}

export interface ProjectDetail extends ProjectSummary {
  path: string;            // caminho absoluto, só para exibir
  git: {
    branch: string | null;
    hasRemote: boolean;
    dirtyFiles: number;
    ahead: number;         // commits ainda não enviados
  } | null;
  generatedInSync: boolean; // CLAUDE.md e AGENTS.md batem com o contexto atual
}

export interface CreateProjectRequest {
  name: string;            // nome de exibição, 1 a 100 caracteres; o slug sai dele se slug não vier
  slug?: ProjectSlug;
  remoteUrl?: string;      // opcional: "origin" do Salvar sessão; só https://, ssh:// ou git@host:caminho
}

export interface HubFile {
  file: 'contexto' | 'backlog' | 'decisoes';
  content: string;
  etag: string;            // sha256 do conteúdo em disco
}

export interface SaveContextRequest {
  content: string;
  baseEtag: string;        // etag lido antes de editar
  /** true sobrescreve gerados editados à mão, depois de o usuário confirmar. */
  overwriteEditedGenerated?: boolean;
}

export type GeneratedFile = 'CLAUDE.md' | 'AGENTS.md';

export interface SaveContextResponse {
  etag: string;
  generated: GeneratedFile[];
}

/** details do 409 generated_edited */
export interface GeneratedEditedDetails {
  files: Array<{ file: GeneratedFile; content: string }>;
}

export type PushErrorCode = 'no_remote' | 'auth' | 'rejected' | 'network' | 'timeout' | 'other';

export interface SaveResult {
  commit: { status: 'committed'; hash: string } | { status: 'nothing_to_commit' };
  push:
    | { status: 'pushed' }
    | { status: 'nothing_to_push' }
    | { status: 'failed'; error: PushErrorCode; message: string };
}

export interface OpenSessionRequest {
  provider: ProviderId;
  resume?: boolean;
  cols: number;            // 2..500
  rows: number;            // 1..200
}

export type SystemWarningCode =
  | 'synced_root'               // rootDir em iCloud, OneDrive, Google Drive ou Dropbox
  | 'wsl_mnt_root'              // rootDir em /mnt/ dentro do WSL2
  | 'provider_missing'
  | 'provider_version_mismatch'
  | 'no_password';              // auth.json ainda não existe

export interface SystemInfo {
  rootDir: string;
  platform: 'darwin' | 'linux' | 'win32';
  wsl: boolean;
  serverVersion: string;
  warnings: Array<{ code: SystemWarningCode; message: string }>;
}

export interface TerminalSessionInfo {
  id: SessionId;           // UUID
  projectSlug: ProjectSlug;
  provider: ProviderId;
  status: 'running' | 'exited';
  exitCode: number | null;
  createdAt: string;
  cols: number;
  rows: number;
  attached: boolean;       // existe um aparelho conectado agora
}
```

**Slug a partir do nome:** tira os acentos (NFD, sem diacríticos), passa para minúsculas, troca tudo que não é letra ou número por hífen, junta hífens repetidos, tira hífens das pontas e corta em 63 caracteres. Se sobrar vazio ou um nome reservado do Windows, responde 400 `invalid_slug` e a interface pede o slug.

**Salvar sessão:** commit e push aparecem separados na resposta. Se o push falhar, o commit fica local e o próximo Salvar sessão, mesmo sem nada novo para commitar, tenta o push de novo e responde com o resultado dele.

### 3.3 WebSocket do terminal

- Rota: `GET /ws/terminal/:sessionId`. Uma conexão por sessão de terminal aberta na tela.
- Autenticação e `Origin` são conferidos **antes** do upgrade. Falhou, a resposta é HTTP 401 ou 403 e o WebSocket não abre. Na prática, no hook `preValidation` da rota: no `@fastify/websocket`, o handler só roda depois do upgrade.
- O servidor WebSocket usa `maxPayload` de 128 KiB, para um quadro gigante não ser alocado inteiro antes da validação.
- Cada conexão guarda o hash da sessão de login que a abriu. Logout, expiração e `set-password` fecham na hora as conexões dessa sessão (ou de todas), com 4401.
- Mensagens em quadros de texto JSON. Saída e entrada do terminal vão como texto UTF-8 (o node-pty já entrega texto decodificado).
- Abrir e encerrar a sessão são REST (seção 3.2). O WebSocket cuida do fluxo: conectar, entrada, saída, redimensionar, reconectar com o estado da tela e avisar o fim.
- O servidor envia ping do protocolo a cada 30 s e derruba conexões sem pong. Isso só desconecta o aparelho; a CLI continua.

```ts
// shared/src/terminal.ts (TERMINAL_PROTOCOL vem de constants.ts)

/** Aparelho → servidor */
export type ClientMessage =
  | { type: 'attach'; protocol: typeof TERMINAL_PROTOCOL; cols: number; rows: number } // primeira mensagem, em até 5 s; mesmos limites do resize
  | { type: 'input'; data: string }                     // até 64 KiB por mensagem
  | { type: 'resize'; cols: number; rows: number };     // cols 2..500, rows 1..200

/** Servidor → aparelho */
export type ServerMessage =
  | { type: 'snapshot'; reason: 'attach' | 'resync'; session: TerminalSessionInfo; data: string }
  | { type: 'output'; data: string }
  | { type: 'exit'; exitCode: number | null; reason: 'process_exit' | 'killed' | 'server_shutdown' }
  | { type: 'detached'; reason: 'taken_over' }          // outro aparelho assumiu a sessão
  | { type: 'error'; code: TerminalErrorCode; message: string };

export type TerminalErrorCode = 'bad_message' | 'protocol_mismatch' | 'attach_timeout' | 'session_not_found';

// shared/src/constants.ts
export const TERMINAL_PROTOCOL = 1;

/** Códigos de fechamento do WebSocket usados pelo servidor */
export const WS_CLOSE = {
  normal: 1000,            // sessão encerrada, ou attach numa sessão já exited
  serverShutdown: 1001,
  badMessage: 4400,
  loginRevoked: 4401,      // logout, expiração ou set-password
  sessionNotFound: 4404,
  attachTimeout: 4408,
  takenOver: 4409,
  protocolMismatch: 4426,
} as const;

export const TERMINAL_LIMITS = { minCols: 2, maxCols: 500, minRows: 1, maxRows: 200, maxInputBytes: 64 * 1024 } as const;
```

**Como cada operação do briefing aparece no contrato**

| Operação | Como |
| --- | --- |
| Abrir | `POST /api/projects/:slug/sessions` devolve o `id`; a interface conecta em `/ws/terminal/:id` e manda `attach` |
| Entrada | `input` |
| Saída | `output`, agrupada pelo servidor em janelas de ~10 ms para não mandar um quadro por byte |
| Redimensionar | `resize` (só vale para o aparelho conectado) |
| Reconectar com buffer | Nova conexão e `attach`; a primeira resposta é `snapshot` com a tela serializada |
| Encerrar | `DELETE /api/sessions/:id`; o aparelho conectado recebe `exit` com `reason: 'killed'` e o servidor fecha a conexão |

**Fluxo de reconexão (interface)**: conexão caiu sem `exit` nem `detached` → tenta de novo com espera crescente (1 s, 2 s, 4 s, até 30 s) e manda `attach` com o tamanho atual. Ao receber `snapshot`, faz `term.reset()` (não `clear()`, que não desfaz a tela alternativa nem os modos) e escreve `data`. Ao receber `detached`, para de tentar e mostra "Sessão aberta em outro aparelho" com um botão para assumir de volta. Fechada com 4404, volta para a tela do projeto. Fechada com 4401, vai para o login.

**Sessão já encerrada:** `attach` numa sessão `exited` recebe `snapshot` com a última tela, depois `exit`, e a conexão fecha com 1000.

**Aparelho lento (backpressure):** a CLI nunca é pausada por causa do celular. Se o `bufferedAmount` da conexão passar de 1 MiB, o servidor para de mandar `output` para ela; quando cair abaixo de 256 KiB, manda um `snapshot` com `reason: 'resync'` e volta ao fluxo normal. Isso é possível porque o estado da tela mora no servidor (ver 4.2).

## 4. Ciclo de vida da sessão de terminal

### 4.1 Estados

```
          POST /sessions                       CLI sai sozinha (/exit, erro)
 (nada) ─────────────────▶ running ───────────────────────────────▶ exited
                              │                                        │
                              │ DELETE /sessions/:id                   │ DELETE /sessions/:id
                              ▼                                        ▼   ou novo POST para o mesmo projeto e CLI
                         (encerrada e descartada) ◀────────────────────┘
```

Independente do estado, a sessão pode estar com um aparelho conectado ou com nenhum.

### 4.2 Criação

1. `POST /api/projects/:slug/sessions` com `provider`, `resume`, `cols`, `rows`.
2. Se já existe sessão `running` para o mesmo projeto e a mesma CLI, devolve essa (200). Uma sessão por projeto e CLI na Fase 1: é o que torna "abrir o projeto no celular e cair no mesmo ponto" simples. A checagem e a reserva do par (projeto, CLI) acontecem de forma síncrona, num `Map` de criações em andamento, antes de qualquer `await`: dois cliques ou dois aparelhos ao mesmo tempo recebem a mesma sessão.
3. Se existe uma `exited` para o par, ela é descartada antes de criar a nova.
4. Confere o limite `terminal.maxSessions` (padrão 6) e se a CLI está instalada.
5. Chama `provider.openTerminal(projectDir, { resume })`, aplica `env`/`removeEnv` sobre o ambiente do servidor e cria o PTY com `node-pty` (no Windows, ConPTY).
6. Cria um terminal **headless** (`@xterm/headless`) com o mesmo tamanho e a mesma rolagem configurada (`terminal.scrollbackLines`, padrão 5000). Toda saída do PTY vai para ele e, em paralelo, para o aparelho conectado.
7. Devolve `TerminalSessionInfo` (201).

### 4.3 Conexão, troca de aparelho e reconexão

- `attach` com tamanho → o servidor (1) passa a enfileirar a saída para esse aparelho; (2) redimensiona headless e PTY; (3) espera o headless processar o que já recebeu (`headless.write('', callback)`, porque a escrita é assíncrona); (4) serializa a tela com `@xterm/addon-serialize` e `serializeModes: true` (rolagem, cores, cursor e tela alternativa) e manda `snapshot`; (5) despeja a fila e segue só com `output`. Sem o passo 3, o snapshot sai defasado e o aparelho vê texto duplicado ou faltando.
- O serialize não guarda alguns modos usados pelas interfaces de texto (ex.: mouse SGR, `CSI ? 1006 h`). A F1-09 testa a reconexão em tela alternativa nas três CLIs; se alguma depender desses modos, o headless os registra com `parser.registerCsiHandler` e os reenvia junto do snapshot.
- **Um aparelho por vez.** Se outro aparelho manda `attach`, o anterior recebe `detached` (`taken_over`) e é desconectado com 4409. O tamanho do PTY passa a ser o do aparelho novo. É o caso "comecei no Mac, continuo no celular".
- Fechar a aba, bloquear o celular ou perder a rede só desconecta o aparelho. A CLI continua rodando e a saída continua indo para o headless.

### 4.4 Encerramento explícito

- `DELETE /api/sessions/:id`: no Mac e no Linux (inclusive WSL2) manda `SIGHUP` ao grupo de processos (`-pid`; o node-pty cria a CLI como líder de sessão), espera 3 s e então `SIGKILL` no grupo, para não sobrar filho órfão; no Windows nativo, `taskkill /T /F` na árvore. Responde 204 depois que o processo saiu ou depois do tempo limite.
- O aparelho conectado recebe `exit` (`killed`). A sessão some da lista.
- Se a CLI sair sozinha, a sessão vira `exited` e fica visível (com a última tela) até o usuário descartar ou abrir de novo a mesma CLI no projeto. Nada é removido sem ação do usuário.
- O servidor nunca encerra sessão por inatividade.

### 4.5 Se o servidor reiniciar

- Os PTYs são filhos do processo do servidor e morrem com ele. Em desligamento normal (`SIGINT`, `SIGTERM`, Ctrl+C no Windows), o servidor manda `exit` com `server_shutdown` a todos os aparelhos, encerra as CLIs e fecha.
- As sessões de terminal vivem só na memória. Depois do reinício a lista começa vazia.
- O que não se perde: os arquivos do projeto e o histórico de conversa que cada CLI guarda sozinha. Na tela do projeto, cada CLI tem "Abrir" e "Continuar última conversa" (`resume: true`), que usa a retomada da própria CLI.
- A interface, ao reconectar e receber 4404, explica que a sessão terminou com o reinício e oferece "Continuar última conversa".
- Manter as CLIs vivas através de um reinício exigiria um processo separado só para os PTYs. Fica fora da Fase 1 (ver [Decisão 5](#decisão-5-o-que-acontece-com-as-sessões-quando-o-servidor-reinicia)); o gerenciador de sessões fica atrás de uma interface própria para permitir isso depois.

## 5. Arquivos `hub/` dos projetos gerenciados

### 5.1 Estrutura de um projeto novo

```
<rootDir>/projetos/<slug>/
  hub/
    contexto.md      # fonte única: objetivo, regras, roteamento, status
    backlog.md       # tarefas com a IA recomendada
    decisoes.md      # diário de decisões e resumos de sessão
  CLAUDE.md          # gerado
  AGENTS.md          # gerado
  .gitignore         # .env, .env.*, !.env.example, node_modules/, .DS_Store, Thumbs.db
  .gitattributes     # * text=auto eol=lf
```

**Regras do formato**

- Markdown puro, sem front matter e sem metadados escondidos (a única exceção é o cabeçalho dos gerados). Quem lê é gente e as CLIs; o Hub interpreta o mínimo.
- Na Fase 1 o Hub interpreta só uma coisa: o primeiro título `# ` de `contexto.md` é o nome de exibição do projeto. O resto é texto livre com convenções de títulos, que as fases seguintes poderão ler.
- O identificador do projeto é o nome da pasta (slug): minúsculas, números e hífen, até 63 caracteres, começando com letra ou número, sem nomes reservados do Windows (`con`, `prn`, `aux`, `nul`, `com1`…`com9`, `lpt1`…`lpt9`). Só minúsculas evita dois projetos que diferem só em maiúsculas, que no Mac e no Windows seriam a mesma pasta.
- Fim de linha gravado sempre como `\n`; leitura aceita `\r\n`. Codificação UTF-8 sem BOM.
- Os modelos ficam em `server/src/projects/templates/` como arquivos `.md`. Na criação, `{{nome}}` vira o nome de exibição e `{{data}}` a data local em `AAAA-MM-DD`.

**Criação, passo a passo:** valida slug → confere identidade git (`user.name` e `user.email`) → cria `projetos/.criando-<slug>-<aleatório>/` → grava modelos e gerados → `git init -b main` → commit `Cria projeto <nome>` → configura `origin` se veio `remoteUrl` → renomeia a pasta para `projetos/<slug>`. Se qualquer passo falhar, a pasta temporária é apagada e nada aparece na lista. A varredura ignora pastas que começam com ponto.

### 5.2 Modelo de `hub/contexto.md`

```markdown
# {{nome}}

## Objetivo
_Em uma ou duas frases, o que este projeto quer alcançar._

## Para quem e por quê
_Quem usa, que problema resolve hoje._

## Pronto da primeira versão
- [ ] _Critério que dá para conferir de fora_

## Regras e restrições
- **Segredos fora do repositório:** senhas, tokens e logins nunca são commitados. `.env` local, sempre no `.gitignore`.
- **Git:** commits pequenos, em português, no imperativo. Nunca force push nem reescrever histórico.
- `CLAUDE.md` e `AGENTS.md` são gerados a partir deste arquivo. Não edite à mão.

## Roteamento
| Tipo de tarefa | IA |
| --- | --- |
| Arquitetura, especificação, escrita, revisão de design | Claude |
| Implementação de código, testes, refatoração | Codex |
| Pesquisa, documentos longos, comparação de fontes | Gemini |
| Revisão e segunda opinião | Uma IA diferente da que executou |

## Status atual
Projeto criado em {{data}}. Nada feito ainda.

## Forma de trabalhar
Ao terminar uma tarefa, a IA resume o que mudou em até 5 linhas e aponta as decisões tomadas no caminho. Decisões difíceis de desfazer são consultadas antes.
```

### 5.3 Modelos de `hub/backlog.md` e `hub/decisoes.md`

```markdown
# Backlog de {{nome}}

Status possíveis: `a fazer`, `em andamento`, `bloqueada`, `revisão`, `feita`.

## Fase 1

| ID | Tarefa | IA | Motivo | Aceite | Status |
| --- | --- | --- | --- | --- | --- |
| F1-01 | _Primeira tarefa_ | _Claude, Codex, Gemini ou Você_ | _por que essa IA_ | _como saber que acabou_ | a fazer |
```

```markdown
# Diário de decisões de {{nome}}

Entradas novas sempre no topo. Dois tipos de entrada:

- Decisão: `## AAAA-MM-DD · <título>`, com Contexto, Opções, Decisão e Quem opinou.
- Resumo de sessão: `## AAAA-MM-DD · Sessão (<IA>) · <título>`, com O que mudou, Decisões e Próximos passos.

## {{data}} · Projeto criado no StarHub
- Contexto: projeto novo.
- Decisão: estrutura `hub/` padrão do StarHub.
- Quem opinou: Lohran.
```

As colunas do backlog e o formato das entradas do diário são os mesmos já usados neste repositório, para que o próprio StarHub siga o padrão que impõe.

### 5.4 Arquivos gerados (`CLAUDE.md` e `AGENTS.md`)

Os dois têm o mesmo conteúdo. O `CLAUDE.md` é lido pelo Claude Code; o `AGENTS.md`, pelo Codex e pelo `agy`. Não há `GEMINI.md`: o `agy` lê `GEMINI.md` e `AGENTS.md` e deduplica por caminho, não por conteúdo, então o contexto entraria duas vezes (decidido em 2026-12-08).

```markdown
<!-- Gerado a partir de hub/contexto.md. Não edite à mão: o gerador do StarHub sobrescreve este arquivo. sha256:<hash do corpo> -->

> Leia também: `hub/backlog.md` (tarefas) e `hub/decisoes.md` (decisões).

<conteúdo de hub/contexto.md>
```

- O hash no cabeçalho é o sha256 do corpo: tudo depois do primeiro `\n`, com `\r\n` trocado por `\n` antes do cálculo (evita falso alarme com edição no Windows ou `core.autocrlf`). Antes de sobrescrever, o gerador recalcula: se o corpo não bate com o hash, alguém editou o arquivo à mão. Isso acontece de verdade: as CLIs têm comandos que acrescentam "memórias" em arquivos de instrução.
- O `PUT` do contexto confere os gerados **antes** de gravar qualquer coisa. Se algum foi editado à mão e `overwriteEditedGenerated` não veio `true`, nada muda em disco e a resposta é 409 `generated_edited` com `GeneratedEditedDetails` (nome e conteúdo atual de cada um). O `baseEtag` continua válido: a interface mostra o conteúdo e o usuário escolhe copiar o trecho para o `contexto.md` ou reenviar com `overwriteEditedGenerated: true`.
- Gerado ausente ou sem cabeçalho: é recriado sem perguntar se não existia; se existia sem cabeçalho, conta como editado.
- O gerador é uma função pura `generateContextFiles(contexto: string): Record<NomeGerado, string>` coberta por Vitest (F1-10). A escrita é atômica.
- `contexto.md` também usa etag: se uma CLI no terminal alterou o arquivo depois que a interface o leu, o `PUT` responde 409 `conflict` em vez de sobrescrever.

## 6. Configuração

### 6.1 Pastas

```
<rootDir>/                padrão: ~/StarHub (no WSL2, /home/<você>/StarHub; nunca em /mnt/c)
  projetos/<slug>/        projetos gerenciados (cada um com seu git)
  config/
    config.json           configuração do Hub; pode ir para backup numa fase futura
    auth.json             hash da senha; NUNCA vai para backup
  cache/
    index.sqlite          índice (projetos e sessões de login); pode ser apagado
  logs/
    server.log            rotacionado; sem senha, cookie ou conteúdo de terminal
```

- **Onde se define o `rootDir`:** opção `--root <pasta>`, depois a variável `STARHUB_ROOT` (pode estar no `.env` do repositório do StarHub), depois o padrão `path.join(os.homedir(), 'StarHub')`. O `rootDir` não fica dentro do `config.json`, porque o `config.json` mora dentro dele.
- No desenvolvimento, o `.env` aponta para uma raiz separada (ex.: `~/StarHub-dev`), para não mexer nos projetos reais.
- **Pasta sincronizada:** ao subir, o `config/` compara o caminho real do `rootDir` (`fs.realpath` do ancestral mais próximo que existe, porque na primeira execução a pasta ainda não existe) com: `~/Library/Mobile Documents` e `~/Library/CloudStorage/*` no Mac; `~/Desktop` e `~/Documents` no Mac (podem estar no iCloud); variáveis `OneDrive`, `OneDriveConsumer`, `OneDriveCommercial` e nomes `OneDrive`, `Google Drive`, `iCloudDrive`, `Dropbox` no Windows. Se bater, registra no log e a interface mostra um aviso fixo. Conforme a especificação, avisa e não bloqueia.
- **WSL2:** o `config/` detecta o WSL (`/proc/version` contém `microsoft`) e avisa (`wsl_mnt_root`) se o caminho real estiver em `/mnt/`: lá o disco é o do Windows, cerca de 40 vezes mais lento, e a observação de arquivos falha.
- No Mac/Linux, `auth.json` é criado com permissão `0600` e `config/` com `0700`. No Windows, herdam a permissão da pasta do usuário.

### 6.2 `config.json`

```ts
export interface StarHubConfig {
  version: 1;
  server: {
    port: number;               // padrão 4310
    hosts: string[];            // padrão ['127.0.0.1']; ver Decisão 1
    /** Origens aceitas em Host/Origin. Ex.: 'https://pc.tailnet-xxxx.ts.net', 'http://localhost:4310'. */
    publicOrigins: string[];
  };
  terminal: {
    scrollbackLines: number;    // padrão 5000
    maxSessions: number;        // padrão 6
  };
  providers: Record<ProviderId, {
    pinnedVersion: string;      // diferente da instalada gera aviso
    command?: string;           // caminho do executável, se não estiver no PATH
    model?: string;             // obrigatório no gemini e precisa começar com "gemini-"
  }>;
  auth: {
    sessionDays: number;        // padrão 30, renovado a cada uso
  };
}
```

Se `config.json` não existir, o servidor cria um com os padrões. Se estiver inválido, o servidor não sobe e diz qual campo está errado.

**Versões fixadas iniciais** (as testadas no Mac em 2026-12-08): Claude Code `2.1.332`, Codex `0.174.0`, `agy` `1.5.26` com o modelo `gemini-4-neon-high`. Node 24 LTS. node-pty `1.1.0`, com versão exata no `package.json`. A F1-03 achou versões mais novas do Claude Code; a atualização é feita de propósito, nunca sozinha.

### 6.3 Senha e login

- A senha é definida **só pela linha de comando**, no PC: `npm run set-password` pergunta a senha duas vezes sem ecoar e grava em `auth.json`. Sem `auth.json`, o servidor sobe mas recusa todo login e avisa no log como criar. Não existe tela de "primeiro acesso", para que quem chegar primeiro pela rede não defina a senha.
- Hash com `crypto.scrypt` do próprio Node (N=2^17, r=8, p=1, sal aleatório de 16 bytes, parâmetros gravados junto). Comparação com `timingSafeEqual`.
- `auth.json`: `{ "version": 1, "password": { "algo": "scrypt", "N": …, "r": …, "p": …, "salt": "<base64>", "hash": "<base64>" } }`.
- Sessão de login: token aleatório de 32 bytes no cookie `starhub_session` (`HttpOnly`, `SameSite=Lax`, `Path=/`, `Secure` quando `request.protocol` é `https`, ver 3.1). `Lax` e não `Strict` porque, no iPhone, abrir o link do StarHub vindo de outro app não mandaria o cookie; a proteção contra requisição forjada fica no `Origin`, exigido em toda rota que altera estado e no WebSocket. No SQLite fica só o SHA-256 do token, com criação e expiração. Apagar o SQLite desloga todos os aparelhos, e só isso.
- Trocar a senha (`npm run set-password` de novo) apaga todas as sessões de login e fecha os WebSockets abertos (4401).
- **Limite de tentativas global**, não por IP: com o `tailscale serve`, todas as conexões chegam de `127.0.0.1`, e por ser um usuário só não faz falta separar. Depois de 5 erros seguidos, espera de 1 s, 2 s, 4 s… até 15 min entre tentativas, em memória. Acerto zera.
- **Proteções extras:** `Host` precisa bater com o `host` de alguma origem de `publicOrigins` (`new URL(origem).host`; bloqueia DNS rebinding contra o `127.0.0.1`). Em desenvolvimento, a origem do Vite (`http://localhost:5173`) entra na lista automaticamente; `Origin` também, em métodos que alteram estado e no upgrade do WebSocket; CSP `default-src 'self'` com `connect-src` liberando só as origens `wss://` de `publicOrigins`.

### 6.4 Rede

- Padrão: escuta só em `127.0.0.1:4310`. Nada escuta na rede local nem em `0.0.0.0`.
- Acesso remoto: `tailscale serve --bg 4310` no PC, uma vez. O endereço fica `https://<máquina>.<tailnet>.ts.net`, que vai para `publicOrigins`. Pré-requisito: MagicDNS e HTTPS Certificates ligados no painel do Tailscale. O `tailscale funnel` (que expõe na internet) nunca é usado; o README da F1-14 vai dizer isso.
- Se o Lohran preferir não usar o `tailscale serve`, `hosts` aceita o IP do Tailscale (`100.x.y.z`), com as limitações descritas na [Decisão 1](#decisão-1-como-o-servidor-fica-acessível-pelo-tailscale). O servidor recusa subir se `hosts` tiver `0.0.0.0`, `::` ou um IP fora de loopback, da faixa do Tailscale (`100.64.0.0/10`, `fd7a:115c:a1e0::/48`) ou de rede privada.
- **WSL2 (caminho recomendado no Windows, Decisão 10):** o servidor roda no WSL2 em `127.0.0.1:4310`; o Tailscale e o `tailscale serve` rodam no Windows. Com `networkingMode=mirrored` no `%UserProfile%\.wslconfig`, `127.0.0.1` é o mesmo nos dois lados. Plano B: Tailscale dentro do WSL2 (com `systemd`), que vira um segundo aparelho no tailnet. A confirmar na F1-15.
- O servidor precisa rodar com o usuário do Lohran, não como serviço do sistema: os logins das CLIs ficam na pasta do usuário (`~/.claude`, `~/.codex`, `~/.gemini/antigravity-cli` e o chaveiro do sistema, no caso do `agy`). Como iniciar automaticamente no Windows fica para a F1-14.

### 6.5 Git no Salvar sessão

- Sempre com `GIT_TERMINAL_PROMPT=0`. Para SSH, `GIT_SSH_COMMAND="ssh -o BatchMode=yes"` só se o ambiente não tiver `GIT_SSH_COMMAND` e o repositório não tiver `core.sshCommand` (no WSL2 é comum apontar para o `ssh.exe` do Windows). Assim, se faltar credencial, o push falha com mensagem em vez de travar esperando senha. Tempo limite de 60 s.
- Credenciais: as do sistema (Git Credential Manager no Windows, Keychain no Mac, ou chave SSH). O Hub não guarda nem lê token.
- Sequência: `git add -A` → commit com a mensagem recebida ou `Salva sessão de AAAA-MM-DD HH:mm` → `git push` (com `-u origin <branch>` se a branch ainda não tem upstream). Nunca `--force`. O `.gitignore` do modelo garante que `.env` não entra.
- Argumento vindo de fora (como `remoteUrl`) é validado antes e vai depois de `--` no comando git, para não virar opção (`-...`, `ext::`).

### 6.6 Convenções do monorepo (base da F1-04)

- **Node 24 LTS** (`engines` e `.nvmrc`). **npm workspaces**: `shared`, `server`, `web`, com o pacote `@starhub/shared`.
- **ESM em tudo** (`"type": "module"`), TypeScript `strict`. `shared/` tem build próprio (`tsc -b`, com project references); `server/` e `web/` importam `@starhub/shared`.
- **Qualidade:** ESLint (flat config, `typescript-eslint`), Prettier, `tsc -b` como typecheck, Vitest no `server/` e no `shared/`.
- **Dependências nativas com versão exata:** `node-pty` `1.1.0` e `better-sqlite3`, sem `^`.
- **`npm run dev`:** sobe o Fastify com `tsx watch` e o Vite juntos; o Vite repassa `/api` e `/ws` para `127.0.0.1:4310`. A origem do Vite só é aceita em desenvolvimento.
- **`npm run build`:** compila `shared`, `server` e `web`. Em produção o Fastify serve `web/dist` com `@fastify/static`, com o caminho resolvido a partir do próprio pacote (`import.meta.url`), nunca da pasta atual.
- **Importações da interface:** tipos com `import type`; valores só de `constants.ts`.

## 7. Decisões difíceis de desfazer

Cada uma pede o aval do Lohran. A recomendação está marcada.

### Decisão 1: como o servidor fica acessível pelo Tailscale

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. Servidor só em `127.0.0.1` e `tailscale serve` na frente** (recomendada) | O servidor nunca escuta numa interface de rede. HTTPS com certificado válido sem configurar nada, que é o que permite instalar a PWA e usar service worker no celular. Cookie `Secure`. Funciona igual no Mac, no Windows e com WSL | Depende de um comando do Tailscale rodando. Todas as conexões aparecem como `127.0.0.1` (limite de tentativas precisa ser global; já está assim) |
| B. Servidor escuta no IP do Tailscale, por HTTP | Sem peça extra | No celular, `http://100.x.y.z` não é "contexto seguro": a PWA não instala e o service worker não roda, o que derruba a F1-13. O servidor precisa descobrir o IP do Tailscale e falha ao subir se o Tailscale ainda não estiver conectado |
| C. IP do Tailscale com HTTPS via `tailscale cert` | HTTPS sem processo intermediário | Certificado renovado à mão a cada 90 dias, HTTPS configurado no Fastify, mesma descoberta de IP da opção B |

**Recomendação: A.** Muda o texto da F1-06 de "escuta só em localhost e na interface do Tailscale" para "escuta só em localhost; o acesso pelo Tailscale é via `tailscale serve`". A rede local deixa de ter acesso direto: o Mac também entra pelo Tailscale.

### Decisão 2: login

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. Senha única, hash scrypt do Node, sessão no servidor em cookie `HttpOnly`, senha definida só pela linha de comando** (recomendada) | Nenhuma dependência nativa a mais (o argon2 exigiria compilação no Windows). Dá para deslogar tudo. Ninguém define a senha pela rede | Precisa de uma tabela de sessões de login |
| B. Cookie assinado sem estado (JWT ou similar) | Sem tabela | Não dá para revogar um aparelho perdido sem trocar o segredo |
| C. Confiar na identidade do Tailscale (cabeçalhos `Tailscale-User-Login` do `tailscale serve`) | Sem senha | Contraria a regra "sempre com login"; quem tiver acesso ao tailnet entra |

**Recomendação: A.** Esta decisão também passa pela segunda opinião do Gemini prevista na F1-06.

### Decisão 3: interface `Provider`

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. `openTerminal` devolve a receita do processo (`TerminalLaunch`); quem cria o PTY é o módulo `terminal/`** (recomendada) | node-pty e a lógica do Windows (`.cmd`, ConPTY) num lugar só. Provedor testável sem PTY. Provedor novo não toca em processo | O nome "open" promete mais do que faz |
| B. `openTerminal` cria e devolve o PTY | Nome literal | Cada provedor repete a criação do PTY e o tratamento do Windows |

**Recomendação: A**, mantendo o nome `openTerminal` já usado em `docs/padroes.md` e acrescentando o parâmetro `options` (`resume`). O ACP da Fase 2 entra como método opcional `openAcpSession` mais `capabilities.acp`, sem mudar os provedores da Fase 1.

### Decisão 4: estado da tela para reconectar

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. Terminal headless no servidor (`@xterm/headless` + `@xterm/addon-serialize`)** (recomendada) | Ao reconectar, o aparelho recebe a tela exata, inclusive das interfaces de tela cheia das CLIs. Permite o resync quando o celular fica lento. Mesmos autores do xterm.js, JavaScript puro, sem compilação | Um pouco de CPU e memória por sessão (poucos MB) |
| B. Buffer circular com os últimos bytes de saída | Simples | Se o corte do buffer perder o comando que abre a tela alternativa ou cair no meio de uma sequência de escape, a tela chega quebrada. As três CLIs redesenham a tela o tempo todo, então isso é comum |

**Recomendação: A.**

### Decisão 5: o que acontece com as sessões quando o servidor reinicia

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. As CLIs morrem com o servidor; a retomada usa a opção "continuar" de cada CLI** (recomendada) | Simples, igual no Mac e no Windows. Nenhum processo órfão | Uma resposta em andamento é perdida no reinício |
| B. Processo separado só para os PTYs, que sobrevive ao reinício do servidor | Reinício do servidor não afeta a CLI | Dois processos, comunicação entre eles, mais coisa para quebrar no Windows |
| C. tmux | Maduro | Não existe no Windows nativo |

**Recomendação: A** na Fase 1. O gerenciador de sessões fica atrás de uma interface, para que B possa entrar depois sem mudar o contrato WebSocket.

### Decisão 6: um aparelho por vez em cada sessão de terminal

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. Quem conecta por último assume; o anterior é avisado** (recomendada) | Um tamanho de terminal só, sem briga entre tela do Mac e do celular. É exatamente o fluxo "troquei de aparelho" | Não dá para assistir no Mac enquanto digita no celular |
| B. Vários aparelhos ao mesmo tempo, espelhados | Assistir de dois lugares | O PTY tem um tamanho só: um dos dois vê a tela errada. Entradas dos dois se misturam |

**Recomendação: A.** Junto com ela: uma sessão de terminal por projeto e CLI na Fase 1.

### Decisão 7: formato e identidade dos projetos e dos arquivos `hub/`

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. Markdown puro com títulos combinados; nome do projeto = primeiro `# ` do contexto; identificador = nome da pasta** (recomendada) | Lê e edita em qualquer lugar, inclusive no GitHub pelo celular. Restaurar do GitHub é só clonar na pasta `projetos/`. Já é o formato deste repositório | Fases seguintes vão precisar interpretar Markdown com alguma tolerância |
| B. Front matter YAML com metadados (id, versão do formato, IA padrão) | Fácil de interpretar | Ruído para quem lê; as CLIs recebem metadados inúteis; mais um formato para manter |
| C. Arquivo `hub/projeto.json` com os metadados | Separa dado de texto | Um arquivo que não é Markdown na fonte da verdade; duas fontes para o nome |

**Recomendação: A.** Restaurar um projeto do GitHub na Fase 1: `git clone` dentro de `<rootDir>/projetos/` e `POST /api/projects/rescan` (ou reiniciar). Projetos clonados sem `hub/` aparecem com `hasHub: false`.

### Decisão 8: arquivos gerados com hash e proteção contra edição manual

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. Hash do corpo no cabeçalho; gerado editado à mão não é sobrescrito sem confirmação** (recomendada) | Não perde as "memórias" que as CLIs gravam nesses arquivos. Sem estado fora do arquivo | O cabeçalho deste repositório muda (ganha o hash) quando o gerador real rodar aqui |
| B. Sempre sobrescrever | Simples, segue a regra ao pé da letra | Apaga em silêncio o que a CLI ou o Lohran escreveram |
| C. Gerar a partir de `contexto.md` mais um trecho livre por CLI | Cada CLI pode ter instruções próprias | Mais formato para manter; não é pedido da Fase 1 |

**Recomendação: A.** Os gerados são só `CLAUDE.md` e `AGENTS.md`, com o mesmo conteúdo (decidido pelo Lohran em 2026-12-08).

### Decisão 9: pastas e onde fica cada coisa

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. `config/` (config.json e auth.json), `cache/` (SQLite), `logs/`, todos dentro do `rootDir`; `rootDir` por `--root`/`STARHUB_ROOT`/padrão** (recomendada) | Tudo do Hub numa pasta só; backup futuro copia `config/` menos `auth.json`; apagar `cache/` é seguro | `rootDir` não pode ser mudado pela interface (precisa reiniciar com outra opção) |
| B. Configurações na pasta padrão do sistema (`~/Library/Application Support`, `%APPDATA%`) | Padrão de cada sistema | Contraria a decisão já registrada de `~/StarHub/config`; caminhos diferentes por sistema |

**Recomendação: A**, que segue o que já está decidido em `hub/decisoes.md` e só acrescenta `cache/` e `logs/`.

### Decisão 10: Windows nativo ou WSL2

| Opção | Prós | Contras |
| --- | --- | --- |
| **A. Servidor e CLIs no WSL2 (Ubuntu), `rootDir` no disco do Linux, Tailscale no Windows** (recomendada pela F1-03) | Comporta-se como o Mac, onde o código é escrito. node-pty e better-sqlite3 compilam com `build-essential`, sem Visual Studio. Sem `.cmd` nem ConPTY. O Claude Code roda com sandbox | O WSL2 pode desligar sem uso: precisa de tarefa agendada no login do Windows (F1-14). Arquivos dos projetos ficam em `\\wsl$`. O login das CLIs pelo navegador dá mais trabalho na primeira vez |
| B. Windows nativo | Um ambiente só, arquivos no Explorer | Visual Studio Build Tools para compilar; `.cmd` e ConPTY; Claude Code sem sandbox; diferenças que só aparecem no PC |

**Recomendação: A.** O código continua portável para os dois (`docs/padroes.md`): o tratamento de `.cmd`, `PATHEXT` e `taskkill` fica, e o nativo é o plano B se o teste da F1-15 falhar.

## 8. Interface mínima do Marco 1

Só para o navegador do Mac; o layout de celular fica para a F1-12 e a F1-13. Base da F1-17. Rotas: `/login`, `/` (projetos) e `/p/:slug` (projeto, com a aba na URL). CSS simples, fonte do sistema, sem biblioteca de componentes.

O visual, os tokens e o layout seguem `docs/prototipo-marco-1.md` (F1-18, aprovado).

| Tela | O que tem | Chama |
| --- | --- | --- |
| Login | Campo de senha e Entrar. Com limite de tentativas, mostra quanto falta esperar | `GET /api/auth/me` ao abrir; `POST /api/auth/login` |
| Projetos | Lista dos projetos, com aviso para os sem `hub/` ou sem git. Novo projeto: nome, slug sugerido e editável, URL do GitHub opcional. Status das três IAs, com como instalar a que falta. Avisos do sistema fixos no topo | `GET /api/projects`, `POST /api/projects`, `GET /api/providers`, `GET /api/system` |
| Projeto | Três colunas: projetos e sessões abertas; centro com a aba fixa Quadro (só leitura, 5 colunas de `hub/backlog.md`, filtros por marco e IA, detalhe do cartão) e uma aba por sessão, com Nova sessão (abrir nova ou continuar última; desligado se a CLI falta) e Dividir (2 terminais); painel recolhível com Contexto, Backlog e Decisões (as duas últimas só leitura), resumo do git e Salvar sessão | `GET /api/projects`, `GET /api/projects/:slug`, `GET /api/providers`, `GET /api/sessions`, `POST /api/projects/:slug/sessions`, `GET .../hub/:file` |
| Terminal | xterm.js ocupando a aba, com a IA e o estado no topo. Encerrar, com confirmação. Avisos de sessão aberta em outro aparelho (com Assumir), de sessão encerrada e de reconexão | WebSocket `/ws/terminal/:id`; `DELETE /api/sessions/:id` |
| Editor de contexto | Editor de texto monoespaçado e Salvar. Em 409 `conflict`, oferece recarregar. Em 409 `generated_edited`, mostra o conteúdo dos gerados editados e as duas saídas (copiar para o contexto ou sobrescrever) | `GET` e `PUT /api/projects/:slug/hub/contexto` |
| Salvar sessão | Mensagem opcional e confirmar. Mostra o commit e o push separados, com a mensagem de erro se o push falhar | `POST /api/projects/:slug/save` |

## Decisões rotineiras tomadas no caminho

Fáceis de trocar depois; ficam registradas para revisão.

- **TypeBox** para schemas em `shared/` (integra com o Fastify; zod seria a alternativa).
- **better-sqlite3** como driver, como está em `docs/padroes.md`. No WSL2 compila com `build-essential` (F1-03), então o `node:sqlite` fica só como alternativa.
- **`ProviderId` é a IA, não a CLI:** `gemini` continua como identificador, com executável `agy`. Trocar de CLI no futuro não muda configuração nem URL.
- **`DELETE /api/sessions/:id`:** 204 se a sessão existia, 404 se não.
- **Porta padrão 4310.**
- **Mensagens WebSocket em JSON texto**, sem binário.
- **Commit inicial** automático na criação do projeto e `git init -b main` (exige git 2.28 ou mais novo).
- **Sessões de login no SQLite**: apagar o índice desloga, o que é aceitável para um índice.
- **Só `contexto.md` é editável pela interface** na Fase 1; backlog e decisões são lidos.

## Resolvido com a F1-03 (`docs/pesquisa-windows.md`)

- Windows nativo ou WSL: WSL2, na [Decisão 10](#decisão-10-windows-nativo-ou-wsl2).
- Versões fixadas: em 6.2.
- Forma de instalação: no WSL2, binários Linux (instalador do Claude Code, npm com versão exata para o Codex, instalador do `agy`). `.cmd` e `.exe` só no plano B nativo.
- Retomada do Gemini: `agy --continue`, a confirmar na F1-08.

## Ainda em aberto

- Como fixar a versão do Claude Code e do `agy` pelos instaladores nativos (F1-08 e F1-14).
- Onde o `agy` guarda o login no WSL2 sem ambiente gráfico (F1-15).
- Como manter o WSL2 ligado e o servidor subindo sozinho no Windows (F1-14).
