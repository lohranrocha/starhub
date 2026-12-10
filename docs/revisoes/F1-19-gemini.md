# F1-19 · Segunda opinião do Gemini

O Codex estava sem cota em 10/12. Uma rodada.

## Resposta do Claude

| # | Ponto | Decisão |
| --- | --- | --- |
| 1 | `git add -A` sem revisão; repetir push; outras operações pela metade | Aceito |
| 2 | Recursos no `.app`; certificado para assinar | Aceito |
| 3 | Desligamento, descendentes e encerramento em paralelo | Aceito |
| 4 | Leitura do ambiente do shell | Aceito em parte: o `env -0` funciona no macOS atual (testado), e `-ilc` vem primeiro porque o `PATH` costuma estar no `.zshrc` |
| 5 | Janela única, terminais escondidos, atalhos | Aceito; os avisos das CLIs ficam para testar na F1-09 |
| 6 | Isolamento no Swift 6 | Aceito |
| 7 | Conflito de escrita, observar a pasta, rename sem sobrescrever | Aceito |
| 8 | Pasta do processo, variáveis, pastas sincronizadas | Aceito |

## Crítica original

Crítica à versão 3 de [docs/arquitetura.md](../arquitetura.md), ordenada do problema mais grave ao menor:

### 1. `git add -A` cego (risco de vazar segredos) e retentativa de push quebrada em "Salvar sessão"
- **Onde:** [Seção 6](../arquitetura.md#L182-L188) e [Seção 5.1](../arquitetura.md#L86).
- **Motivo:**
  1. O `.gitignore` padrão cobre apenas `.env`, `.env.*`, `node_modules/`, `.DS_Store` e `Thumbs.db`. Rodar `git add -A` sem revisão nem filtro sobe automaticamente chaves (`*.pem`, `*.key`, `credentials.json`, `.npmrc`), artefatos grandes (`.build/`, binários >100 MB que quebram o push no GitHub) ou `.env` em repositórios restaurados sem esse padrão, violando a regra de segredos fora do repositório.
  2. A seção afirma que, se o push falhar, "o próximo Salvar sessão tenta de novo". Porém, com o commit já salvo e o working tree limpo, executar `git add -A` → `git commit` novamente falha com exit code 1 ("nothing to commit") e nunca chega ao `git push`.
  3. A checagem prévia só bloqueia "merge pela metade", mas ignora `rebase`, `cherry-pick`, `revert` em andamento e `HEAD` destacado (*detached HEAD*), nos quais `git push -u origin <branch>` falha ou se comporta mal.
- **Correção sugerida:** Inspecionar `git status --porcelain=v1 -z` (e verificar `MERGE_HEAD`, `REBASE_HEAD`, `CHERRY_PICK_HEAD`, `REVERT_HEAD` e *detached HEAD*) antes de agir; mostrar os arquivos que entram no commit e bloquear (ou exigir confirmação explícita para) padrões suspeitos de segredo e arquivos grandes; verificar se `hub/contexto.md` tem rascunho não salvo ou gerados dessincronizados; e, quando não houver mudanças no working tree mas houver commits locais pendentes, pular `add`/`commit` e executar apenas o `git push`.

### 2. Montagem manual do `.app` via SwiftPM quebra `Bundle.module` e assinatura ad-hoc quebra `UNUserNotificationCenter`
- **Onde:** [Seção 1](../arquitetura.md#L25-L32), [Seção 5.1](../arquitetura.md#L96) e [Seção 7](../arquitetura.md#L196).
- **Motivo:**
  1. Colocar templates em `Sources/StarHubCore/Templates/` faz o SwiftPM gerar um resource bundle (`StarHub_StarHubCore.bundle`) acessado por `Bundle.module`. Se `scripts/montar-app.sh` copiar apenas o executável para `Contents/MacOS/` (ou colocar o `.bundle` fora do caminho que `Bundle.module` procura no `.app`), o app dá `fatalError` na hora de criar um projeto.
  2. `UNUserNotificationCenter.current()` exige um `.app` válido com `CFBundleIdentifier` no `Info.plist`; se o app for executado via `swift run` durante o desenvolvimento sem guarda, lança exceção (`bundleProxyForCurrentProcess is nil`).
  3. "Assinatura local" sem especificar identidade normalmente leva a `codesign -s -` (ad-hoc). No macOS, apps ad-hoc são rastreados pelo CDHash do binário, que muda a cada recompilação — o TCC revoga silenciosamente a permissão de notificações (e eventuais acessos a pastas) a cada novo build.
- **Correção sugerida:** Definir no script a cópia explícita dos `*.bundle` gerados para `StarHub.app/Contents/Resources/` (com `Info.plist` completo e `CFBundleIdentifier` fixo) e um *smoke test* abrindo o `.app` montado; proteger o acesso a `UNUserNotificationCenter` verificando se o processo está rodando dentro de um `.app` bundle; e assinar com um certificado local autoassinado persistente criado uma vez no Acesso às Chaves (Keychain) em vez de `-s -`.

### 3. Encerramento de processos no desligamento do Mac, grupos de processos e limitações do SwiftTerm
- **Onde:** [Seção 4](../arquitetura.md#L68-L70).
- **Motivo:**
  1. Tratar o desligamento do Mac igual ao ⌘Q (pedindo confirmação modal em `applicationShouldTerminate(_:)`) trava o logout/shutdown até o macOS matar o app à força sem executar o `SIGHUP`. Além disso, retornar `.terminateLater` entra em `NSModalPanelRunLoopMode` (onde `Timer`/`Task` sem atenção ao modo de run loop pode travar) e esperar 3 s *por sessão* em série (até 18 s com 6 sessões) estoura o prazo do sistema.
  2. `LocalProcess.terminate()` do SwiftTerm não implementa o fluxo `SIGHUP` no grupo (`-pgid`) → 3 s → `SIGKILL` no grupo, e o acesso a `process`/`shellPid` no `LocalProcessTerminalView` varia entre versões.
  3. Disparar `kill(-pgid, SIGKILL)` após 3 s sem confirmar se o processo já foi colhido (`waitpid`) cria risco de atingir um PID reutilizado pelo SO; e subprocessos que chamam `setsid()` (como servidores dev ou MCPs lançados por Claude/Codex) saem do grupo de processos inicial e ficam órfãos mesmo após `SIGKILL` no PGID.
- **Correção sugerida:** Separar ⌘Q (alerta modal → `.terminateLater` → `SIGHUP` em **paralelo** para todas as sessões com teto global único de 3 s → `SIGKILL` apenas nos processos ainda vivos antes do `waitpid` → `NSApp.reply(toApplicationShouldTerminate: true)`) de desligamento/logout (detectado por `kAEQuitReason` no AppleEvent / `NSWorkspace.willPowerOffNotification`, encerrando em paralelo sem alerta bloqueante, ou definindo explicitamente que o app cancela o shutdown). Na F1-09, validar se o `LocalProcess` da versão 1.99.6 expõe `shellPid`/master FD ou se exige controle próprio da árvore de processos filhos.

### 4. Captura de ambiente via `$SHELL -ilc` pode travar, corromper `stdout` e falha com `env -0` no macOS
- **Onde:** [Seção 3](../arquitetura.md#L57-L58).
- **Motivo:**
  1. A flag `-i` (interativo) executa `~/.zshrc`/`~/.bashrc` completos, que frequentemente travam esperando entrada de TTY (prompts de `oh-my-zsh`, `compaudit`, `p10k`, `gpg-agent`/`ssh-add`) ou imprimem avisos/MOTD em `stdout` (`nvm`, `pyenv`), corrompendo o parse do ambiente.
  2. No macOS, `/usr/bin/env` é BSD e **não suporta `-0`** (`illegal option -- 0`), enquanto separar a saída de `env` por `\n` quebra em variáveis com quebra de linha no valor.
  3. Shells não-POSIX (ex.: `fish`, `nu`) podem falhar com `-ilc` ou sintaxe POSIX.
- **Correção sugerida:** Tentar primeiro shell de login não interativo (`$SHELL -lc`) e só recorrer a `-ilc` se as CLIs não forem encontradas no `PATH`; sempre fechar `stdin` (`/dev/null`), usar timeout curto (ex.: 3 s) matando o grupo de processos se estourar, e envolver a saída em marcadores aleatórios imprimindo pares chave/valor terminados em `\0` via `/usr/bin/perl -e` ou `/usr/bin/python3` (sem depender de `env -0` GNU).

### 5. SwiftTerm + SwiftUI: perda/quebra de TUI no redimensionamento, `WindowGroup`, atalhos `⌘` e notificações OSC
- **Onde:** [Seção 4](../arquitetura.md#L65-L67) e [Seção 7](../arquitetura.md#L193-L196).
- **Motivo:**
  1. Em SwiftUI, alternar abas com `if`/`switch` ou `TabView` destrói o `NSViewRepresentable`; ocultá-lo com frame `0x0` dispara `SIGWINCH` de 0 colunas/linhas e quebra a renderização das TUIs (`claude`, `codex`, `agy`). Se a janela única for implementada com `WindowGroup`, o usuário pode abrir uma segunda janela que rouba o `NSView` da primeira (um `NSView` só pode ter um superview) e o sistema disputa o atalho `⌘N`.
  2. A regra "Atalhos com ⌘ ficam com o app; o resto vai para a CLI" conflita com `⌘C`, `⌘V`, `⌘A` e `⌘K`, que precisam atuar no terminal quando ele está focado.
  3. "Aviso da própria CLI" (como sequências OSC 9 / OSC 777 emitidas por agentes como Claude Code) não aciona o delegate `bell(source:)` padrão do SwiftTerm, que só trata `BEL` (`0x07`).
- **Correção sugerida:** Usar cena `Window` (janela única no macOS, não `WindowGroup`), manter as instâncias de `LocalProcessTerminalView` sob posse do `SessionManager` num host AppKit/`ZStack` que preserve dimensões válidas e gerencie `makeFirstResponder` (inclusive na tela dividida); detalhar a tabela de precedência de atalhos `⌘` com foco no terminal; e verificar na F1-09 quais eventos OSC o SwiftTerm 1.99.6 expõe ou interceptar OSC 9/777 no fluxo de saída.

### 6. Concorrência estrita do Swift 6 sem fronteiras de isolamento definidas
- **Onde:** [Seção 1](../arquitetura.md#L29-L30), [Seção 3](../arquitetura.md#L49-L54) e [Seção 7](../arquitetura.md#L197).
- **Motivo:** Com Swift 6 *strict concurrency*, `protocol Provider` não exige `Sendable` nem declara se `DetectResult`/`TerminalLaunch` são `Sendable`. Além disso, `LocalProcessTerminalView` é `@MainActor`, enquanto callbacks de PTY/processo do SwiftTerm (versão pré-2.0 `1.99.6`), `Process` (git e detecção de CLIs) e watchers de arquivo chegam em filas de fundo. Sem definir as fronteiras de isolamento, a implementação trava em erros de compilação ou cai em `waitUntilExit()` bloqueando threads do pool cooperativo do Swift Concurrency (causando *starvation*/travamento da UI) ou em `@unchecked Sendable` sem proteção real.
- **Correção sugerida:** Exigir `Sendable` em `Provider`, `DetectResult`, `TerminalLaunch` e nos modelos de `StarHubCore`; isolar `SessionManager` e estado de interface em `@MainActor`; rodar `Process` (git, env, detect) de forma assíncrona via `terminationHandler` + `CheckedContinuation` (nunca `waitUntilExit()` no pool cooperativo); e prever `@preconcurrency import SwiftTerm` caso a versão 1.99.6 ainda tenha delegates não anotados para Swift 6.

### 7. Perda de dados na escrita de `contexto.md`/gerados e watcher quebrado por escrita atômica
- **Onde:** [Seção 5.1](../arquitetura.md#L98), [Seção 5.4](../arquitetura.md#L176-L180) e [Seção 7](../arquitetura.md#L197).
- **Motivo:**
  1. Salvar `hub/contexto.md`, `CLAUDE.md` e `AGENTS.md` envolve três escritas separadas: mesmo com cada gravação individual atômica, há janela de corrida (*TOCTOU*) se uma CLI editar o arquivo no intervalo, ou estado meio-atualizado se a segunda ou terceira gravação falhar.
  2. A arquitetura não define o que acontece se `hub/contexto.md` mudar no disco enquanto o usuário tem edições não salvas no editor do app, nem como o watcher lida com escritas atômicas: `DispatchSourceFileSystemObject` em um único arquivo para de receber eventos quando o arquivo é substituído por rename (troca de inode).
  3. Na criação do projeto, o rename final de `projetos/.criando-...` para `projetos/<slug>` pode colidir em APFS *case-insensitive* se a pasta for criada entre a validação e o rename.
- **Correção sugerida:** Verificar conflito de `contexto.md` comparando o hash SHA-256 do conteúdo lido (não só `mtime`) imediatamente antes de gravar, reportando falha parcial caso algum dos gerados falhe; monitorar o **diretório** `hub/` (via `FSEvents` ou `DispatchSource` na pasta com *debounce*) em vez de descritores individuais de arquivo, preservando rascunho não salvo no editor com aviso de conflito; e usar rename exclusivo (`renamex_np` com `RENAME_EXCL`) na criação de projetos.

### 8. `currentDirectory` ausente em `TerminalLaunch`, lacunas na regra "Sem API" e detecção de pasta sincronizada
- **Onde:** [Seção 2](../arquitetura.md#L43) e [Seção 3](../arquitetura.md#L53-L60).
- **Motivo:**
  1. `TerminalLaunch` lista apenas `executável, argumentos, ambiente`, omitindo o diretório de trabalho (`currentDirectory`). Em um app com até 6 sessões simultâneas, mudar o `cwd` global do processo com `FileManager.changeCurrentDirectoryPath` antes do `startProcess` cria condição de corrida entre sessões.
  2. Remover apenas 8 variáveis de ambiente não cobre `ANTHROPIC_BASE_URL`/`OPENAI_BASE_URL` nem impede que uma CLI use chaves de API salvas em arquivos locais de configuração (ex.: `~/.claude/settings.json`, `~/.codex/config.toml` ou `auth.json`), podendo gerar cobrança inesperada mesmo com o ambiente limpo.
  3. A checagem de pasta sincronizada não cita `~/Dropbox` (fora de `CloudStorage` em instalações antigas) nem deixa claro que `~/Desktop` e `~/Documents` disparam prompt TCC se o app inspecionar essas pastas diretamente, além de exigir resolução de symlinks (`realpath`) para ambos os lados da comparação.
- **Correção sugerida:** Incluir `currentDirectory: URL` em `TerminalLaunch` e garantir na F1-09 que o `chdir` ocorra apenas no processo filho do PTY (nunca no processo do app); acrescentar `ANTHROPIC_BASE_URL`/`OPENAI_BASE_URL` à lista sanitizada e checar no `detect()` indícios de autenticação por chave de API na configuração local das CLIs; e comparar apenas strings de caminhos normalizados com `realpath` (sem enumerar `~/Desktop` ou `~/Documents`), incluindo `~/Dropbox`.
