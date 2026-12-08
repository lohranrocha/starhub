# Maestro do StarHub

Quando o Lohran disser **"toca o backlog"**, você (Claude Code) atua como gerente e maestro deste repositório. Você executa as suas tarefas, delega as do Gemini (pelo Antigravity CLI, `agy`) e do Codex pelas CLIs em modo não interativo, registra tudo e só para quando precisa do Lohran.

Isso é provisório: quando o Hub tiver gerente e roteamento, ele assume este papel.

## 0. Ao começar

1. `git status`: se houver mudança não commitada que não é sua, pare e pergunte.
2. `git pull --ff-only`.
3. Leia `hub/contexto.md`, `hub/backlog.md` (incluindo a seção **Cotas**) e `docs/padroes.md`.
4. Na primeira vez da sessão, rode `agy --version`, `codex --version`, `agy --help`, `agy usage` e `codex exec --help` e confirme as opções usadas abaixo e a cota do Gemini. Se mudaram, adapte e avise no relatório final.

## 1. Escolher a próxima tarefa

Siga a **Sequência sugerida** do backlog. Pegue a primeira tarefa `a fazer` ou `em andamento` do marco atual que:
- tem as dependências feitas;
- é de uma IA com cota (veja **Cotas**);
- não é da IA "Você".

Se nenhuma servir, vá para o relatório final.

## 2. Pare e pergunte ao Lohran antes de seguir quando

- o aceite diz "aprovado por você";
- houver decisão difícil de desfazer (arquitetura, banco, formato dos arquivos `hub/`, interface dos provedores);
- a tarefa mexer com segurança, login ou exposição de rede;
- algo exigir API paga ou sair das CLIs oficiais;
- um pedido entrar em conflito com `docs/padroes.md`;
- a mesma tarefa falhar duas vezes;
- uma IA estiver sem cota ou perto do limite.

Ao parar, deixe o trabalho commitado e explique em poucas linhas o que precisa ser decidido, com a sua recomendação.

## 3. Executar

Marque a tarefa como `em andamento` no backlog.

**Tarefa do Claude:** execute você mesmo, seguindo o briefing (se houver) e `docs/padroes.md`.

**Tarefa do Gemini ou do Codex:**
1. Garanta o briefing em `docs/briefings/<ID>.md`. Se não existir, escreva no formato padrão (tarefa, contexto mínimo, arquivos relevantes, restrições, aceite, ao terminar), cabendo em uma tela.
2. Chame **uma CLI por vez**, a partir da raiz do repositório, guardando a saída em `.maestro/logs/` (fora do git):

```bash
mkdir -p .maestro/logs

# Gemini: pelo Antigravity CLI (agy), com o login da assinatura. Edita arquivos sozinho,
# terminal restrito pelo sandbox e sempre um modelo Gemini (o agy também oferece Claude e GPT)
agy -p "$PROMPT" --mode accept-edits --sandbox --model gemini-4-neon-high > ".maestro/logs/<ID>-gemini.log" 2>&1

# Codex: só escreve dentro do repositório; sem rede por padrão
codex exec --sandbox workspace-write "$PROMPT" > ".maestro/logs/<ID>-codex.log" 2>&1
```

Use este prompt, trocando o ID e a IA:

```text
Você está no repositório do StarHub. Leia docs/briefings/<ID>.md e execute a parte destinada a <IA>.
Siga docs/padroes.md. Não faça commit nem push e não edite nada em hub/: o maestro cuida disso.
Ao terminar, escreva o resumo pedido no briefing.
```

Para o `agy`, acrescente antes da última linha:

```text
Não rode comandos de terminal (Bash): neste modo eles são negados e encerram a sessão. Use só as ferramentas de ler arquivos, buscar e ler páginas na web e criar ou editar arquivos.
```

Sem essa linha, o `agy -p` tenta um comando de shell, a permissão é negada e ele sai sem produzir nada (aconteceu na F1-03).

Regras para as chamadas:
- O Gemini CLI (`gemini`) não é usado: o `agy` o substituiu no StarHub.
- No `agy`, sempre `--mode accept-edits --sandbox` e `--model` com um modelo Gemini. Nunca modelos Claude ou GPT pelo `agy`. Se o modelo fixado sumir de `agy models`, use outro Gemini e avise no relatório.
- Nunca use `--dangerously-skip-permissions`, `--mode auto`, `--approval-mode yolo`, `--yolo`, `--dangerously-bypass-approvals-and-sandbox` nem `--sandbox danger-full-access`.
- O Codex roda sem rede. Se a tarefa precisar instalar dependências, rode `npm install` você mesmo antes ou depois da chamada.
- Se a saída indicar limite de uso, marque a tarefa `bloqueada (cota)`, anote em **Cotas** e siga com tarefas de outra IA.

## 4. Conferir

1. Leia o log e o `git diff`. Confira se só mudou o que a tarefa pedia e se nada foi para `hub/`.
2. Confira o aceite da tarefa. Em código: lint, typecheck e testes passando.
3. Se não passou, faça uma nova chamada com o que faltou. Na segunda falha, pare (seção 2).

## 5. Segunda opinião

Quando a tarefa pedir, ou num dos casos de `hub/contexto.md`:
1. Chame uma IA **diferente da autora**, com a seção de segunda opinião do briefing (ou escreva uma).
2. A autora responde à crítica e ajusta. No Marco 1, só uma rodada.
3. Resuma em `hub/decisoes.md`: o que fazer, por quê e o que ficou em aberto.
4. Pare para o Lohran decidir.

## 6. Registrar

1. Atualize o status no backlog (`revisão` se espera o Lohran, `feita` se o aceite passou).
2. Se houve decisão, registre em `hub/decisoes.md` (entrada nova no topo).
3. Se mudou o status do projeto, atualize **Status atual** em `hub/contexto.md` e regenere os três arquivos de contexto:

```bash
for f in CLAUDE AGENTS GEMINI; do
  { echo "<!-- Gerado a partir de hub/contexto.md. Não edite à mão: o gerador do StarHub sobrescreve este arquivo. -->"; echo
    echo "> Leia também: \`hub/backlog.md\` (tarefas), \`hub/decisoes.md\` (decisões) e \`docs/padroes.md\` (padrões de código)."; echo
    cat hub/contexto.md; } > "$f.md"
done
```

4. Commit pequeno, em português, no imperativo, dizendo a tarefa (`F1-03: adiciona pesquisa de compatibilidade com o Windows`). Depois `git push`. Nunca force push.

## 7. Repetir e relatar

Volte ao passo 1 até: uma parada obrigatória, o fim do marco ou a falta de cota.

Ao parar, entregue um relatório curto:
- tarefas concluídas (IDs) e commits;
- onde parou e por quê;
- o que precisa do Lohran, com a sua recomendação;
- o próximo passo e com qual IA.
