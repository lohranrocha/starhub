# Diário de decisões do StarHub

Entradas novas sempre no topo.

## 2026-12-11 · O repositório público é o principal
- Contexto: com contribuições de fora, manter o código em dois lugares perderia mudanças.
- Decisão: o código passa a ser desenvolvido em `~/dev/akale-hub` (público). Este repositório fica como caderno privado. O nome do Lohran como autor pode aparecer.
- Quem opinou: Claude recomendou; Lohran aprovou.

## 2026-12-11 · Código aberto, licença MIT
- Contexto: o Lohran quer colaboração, sem expor dados pessoais. Substitui a decisão de publicar só o instalador.
- Decisão: código, testes, scripts e três documentos no repositório público, sem o histórico, o diário e o backlog. Licença MIT em nome de "Akale Hub contributors". O nome e o logo não entram na licença.
- Em aberto: onde o desenvolvimento acontece daqui em diante, para as contribuições não se perderem.
- Quem opinou: Lohran decidiu.

## 2026-12-11 · Repositório público só com o instalador
- Contexto: o app vai para fora; o repositório de trabalho tem registros internos.
- Decisão: `github.com/lohranrocha/akale-hub`, público e sem divulgação, só com a página e o instalador (release `v0.1.0`, marcada como prévia). O código continua privado. Antes, o app foi limpo de dados pessoais, e `scripts/empacotar.sh` passou a recusar a geração se houver algum.
- Em aberto: aviso de versão nova dentro do app (F3-07).
- Quem opinou: Claude recomendou; Lohran escolheu.

## 2026-12-11 · Próximas frentes: testes, repositório público, Windows, celular
- Contexto: o app do Mac está funcionando.
- Decisão, nesta ordem: (1) nova bateria completa de testes; (2) repositório público do app, sem divulgar; (3) versão para Windows; (4) versão para celular. O que se faz num aparelho deve poder ser visto e continuado nos outros.
- Em aberto: o app em Swift não roda no Windows (será outro app); como os aparelhos se comunicam; se o repositório público terá o código ou só o instalador.
- Quem opinou: Lohran decidiu.

## 2026-12-11 · Cada pessoa conecta os seus provedores
- Contexto: o app consultava e oferecia todas as CLIs instaladas.
- Decisão: tela Provedores, como no Monocode Native. Nada é consultado nem aberto sem a pessoa conectar. Isso resolve a F3-04 (a consulta de limite só existe para IA conectada). As perguntas à Anthropic e à OpenAI (F3-05) não serão enviadas agora.
- Risco registrado: não há permissão escrita das duas empresas para um app distribuído (`docs/pesquisa-termos.md`).
- Quem opinou: Lohran decidiu; Claude registrou o risco.

## 2026-12-11 · Aviso de versão só quando for mais antiga
- Contexto: num app público, quem tiver CLIs mais novas veria avisos sem motivo.
- Decisão: avisar só quando a versão instalada for mais antiga que a testada.
- Quem opinou: Claude propôs; Lohran aprovou.

## 2026-12-10 · Destaque laranja, do logo
- Contexto: o logo é preto, branco e laranja; o app usava violeta.
- Decisão: destaque laranja (`#FFB000`) com texto escuro nos botões. Os avisos passam a amarelo claro (`#FDE68A`) para não parecerem botões. Substitui o violeta do protótipo.
- Quem opinou: Claude recomendou; Lohran escolheu pela comparação.

## 2026-12-10 · Logo do Akale Hub
- Contexto: o Lohran trouxe o logo, feito com o Codex.
- Decisão: usar o símbolo transparente (`design/logo.png`) sobre um quadrado escuro no formato do macOS; a versão em alta tinha fundo texturizado. O ícone é gerado por `scripts/gerar-icone.swift`.
- Quem opinou: Lohran escolheu o logo.

## 2026-12-10 · Conta de desenvolvedor da Apple fica para depois
- Contexto: custa 99 dólares por ano e permite que o app abra em outros Macs sem bloqueio.
- Decisão: não abrir agora. A distribuição começa sem ela; quem baixar libera o app nos Ajustes do macOS na primeira vez.
- Em aberto: rever quando houver usuários.
- Quem opinou: Lohran decidiu.

## 2026-12-10 · O app passa a se chamar Akale Hub
- Contexto: "StarHub" é o nome de uma operadora de Singapura, o que pesa num app público.
- Decisão: Akale Hub. Troca o nome visível, o `.app` e o identificador; a pasta padrão vira `~/AkaleHub` (quem já tem `~/StarHub` continua nela). Módulos, variáveis `STARHUB_*` e o repositório mantêm o nome antigo, que o usuário não vê.
- Em aberto: busca só na web, não é parecer de marca; há marcas "AKALE" em outros ramos, inclusive acessórios eletrônicos.
- Quem opinou: Claude recomendou trocar; Lohran escolheu o nome.

## 2026-12-10 · Chave de API na versão distribuída: não esconder, avisar
- Contexto: o StarHub remove as chaves de API antes de abrir as IAs. A Anthropic não permite que um produto restrinja a forma de login da pessoa.
- Decisão: na versão distribuída, o app se comporta como o Terminal e avisa com destaque quando houver chave, porque ela cobra por uso. Entra na etapa de distribuição; até lá nada muda. O StarHub continua sem usar API por conta própria, e cada pessoa entra com a própria conta.
- Quem opinou: Claude recomendou; Lohran aprovou.

## 2026-12-10 · O StarHub passa a ser para distribuir; modo de trabalho à escolha
- Contexto: começo do detalhamento do gerente.
- Decisão: o usuário escolhe entre acompanhar as IAs passo a passo (padrão) ou deixar com elas. E o Lohran quer distribuir o app, o que substitui o "uso pessoal, sem planos de virar produto".
- Público (decidido na sequência): o público em geral, de graça.
- Ordem: o gerente primeiro, a distribuição depois.
- Em aberto: instalador e assinatura da Apple; primeira configuração; termos de uso de cada IA num app distribuído (a pesquisa de 2026-12-08 olhou só o uso individual).
- Quem opinou: Lohran decidiu.

## 2026-12-10 · Versionamento por fase
- Contexto: o Lohran quer versionamento do projeto como um todo, fase a fase.
- Decisão: commits e push durante a fase; no aceite, uma tag anotada (`fase-1`, `fase-2`…) enviada ao GitHub.
- Quem opinou: Lohran pediu; Claude propôs a tag.

## 2026-12-10 · Fase 1 aceita
- Contexto: os 5 critérios de `contexto.md` passam, cobertos por testes.
- Decisão: o Lohran deu o aceite. Próximo passo planejado: gerente e roteamento dentro do app, a detalhar.
- Envio ao GitHub: testado de verdade no `starhub-teste` depois do aceite, pelo código do app.
- Quem opinou: Claude recomendou; Lohran aceitou.

## 2026-12-10 · Testes de cada funcionalidade e segunda rodada de segurança (F1-23)
- Contexto: erros que os testes não pegaram; um deles só existia na compilação do app.
- O que se fez: mapa em `docs/testes.md`, testes nos dois modos (`scripts/testar.sh`). Corrigido um vazamento (arquivo do projeto apontando para fora iria para o GitHub) e quatro pontos da revisão do Codex.
- Em aberto: não há teste que clique na tela; riscos que ficam estão em `docs/testes.md`.
- Quem opinou: Lohran pediu; Claude escreveu; Codex revisou.

## 2026-12-10 · Revisão de código antes do aceite da Fase 1 (F1-16)
- Contexto: o Claude escreveu todo o código; o Codex revisou (`docs/revisoes/F1-16-codex.md`).
- O que se fez: os 8 problemas foram corrigidos. Os mais graves: um segredo já commitado e apagado ainda seria enviado, e o `git push` podia publicar outras branches conforme a configuração do git.
- Em aberto: segredos são reconhecidos pelo nome do arquivo, não pelo conteúdo.
- Quem opinou: Codex revisou, Claude corrigiu; uma rodada.

## 2026-12-10 · Repositório no GitHub criado pelo app, e terminal comum
- Contexto: o Lohran não quer abrir o navegador para criar repositórios.
- Decisão: formulário no app com as opções do GitHub, executado pelo `gh`, privado por padrão e público só com confirmação. Entra também uma aba Terminal comum. Modelos de repositório (template) e times ficaram de fora.
- Quem opinou: Lohran pediu; Claude desenhou.

## 2026-12-10 · Limite de uso das IAs no rodapé (F1-21)
- Contexto: o Lohran quer ver, no lugar das versões, o limite de cada IA e quanto falta para renovar.
- Decisão: entra como última tarefa antes do aceite da Fase 1. É o pedido explícito que a regra de escopo exigia para um painel de cotas.
- Em aberto: o que cada CLI informa sem API, e em que janela (nem todo limite é diário).
- Quem opinou: Lohran pediu.

## 2026-12-10 · Arquitetura aprovada; marco de integrações e extensões
- Decisão: o Lohran aprovou `docs/arquitetura.md` (versão 3.1). Pediu um marco futuro para integrações e extensões, ao estilo do VS Code. Fica fora da Fase 1 e será detalhado depois.
- Quem opinou: Claude recomendou aprovar; Lohran aprovou e pediu o marco.

## 2026-12-10 · Arquitetura do app em Swift: segunda opinião (F1-19), aguarda aprovação
- Contexto: `docs/arquitetura.md` reescrita. O Lohran decidiu que sair do app encerra as IAs. Codex sem cota; o Gemini revisou.
- O que fazer: aprovar a versão 3.1. Aceita os 8 pontos (um em parte): revisão de arquivos antes do commit, encerramento de todos os processos filhos, desligamento sem pergunta, certificado local para assinar, janela única.
- Em aberto: avisos das CLIs para notificação (F1-09).
- Quem opinou: Claude escreveu, Gemini criticou (`docs/revisoes/F1-19-gemini.md`); falta o Lohran.

## 2026-12-10 · App nativo em Swift, só para Mac na primeira versão
- Contexto: o Lohran quer um app de verdade, leve e com sensação premium no Mac antes de portar para outros aparelhos.
- Opções: Electron; Tauri (janela nativa com a interface web, Windows quase pronto); Swift com SwiftUI.
- Decisão: Swift. Celular e Windows saem da primeira versão. Substitui as decisões de 2026-12-08 sobre cliente e servidor com PWA em TypeScript e sobre o acesso remoto (que volta a ser discutido quando houver celular).
- Custo aceito: o port para Windows será praticamente um app novo; o monorepo da F1-04 é descartado.
- Quem opinou: gerente (Claude) recomendou Tauri; Lohran decidiu Swift.

## 2026-12-09 · Protótipo aprovado: Clean & Premium, no Starpoint (F1-18)
- Contexto: o plano grátis do Paper atingiu o limite semanal durante a prototipagem. O Lohran passou para o Starpoint, app próprio, via MCP.
- Decisão: direção Clean & Premium (macOS). Tela do projeto em 3 colunas (projetos e sessões, terminais em abas ou divididos, contexto e git recolhível), sem cartões por IA. Aba fixa `Quadro`, só leitura, montada de `hub/backlog.md`. Detalhes em `docs/prototipo-marco-1.md`; seção 8 de `docs/arquitetura.md` ajustada. Contratos da API não mudam.
- Quem opinou: Gemini prototipou; Lohran escolheu.

## 2026-12-08 · Protótipo das telas (F1-18) no Paper, feito pelo Gemini
- Contexto: o Lohran quer definir componentes, ver todas as telas e o fluxo, sempre com 3 direções visuais e antes/depois, no Paper (paper.design) via MCP.
- Opções: Claude pelo MCP do Paper (integração oficial); Gemini pelo `agy` com o mesmo MCP.
- Decisão: testar com o Gemini (`agy`). O MCP do Paper (`http://127.0.0.1:29979/mcp`) já está configurado no `agy`. Se não funcionar, a F1-18 volta para o Claude.
- Em aberto: o plano grátis do Paper pode limitar as chamadas do MCP por semana; no modo sem interação, o `agy` pode negar as ferramentas do MCP como negou o terminal.
- Quem opinou: gerente (Claude) recomendou o Claude, pela tabela de roteamento; Lohran decidiu testar o Gemini.

## 2026-12-08 · Arquitetura da Fase 1 aprovada; protótipo das telas antes do código
- Contexto: versão 2 de `docs/arquitetura.md`, depois da crítica do Gemini.
- Decisão: o Lohran aprovou as dez decisões como recomendadas, inclusive servidor só em `127.0.0.1` com `tailscale serve` (Decisão 1) e WSL2 no Windows com o nativo como plano B (Decisão 10). Antes de codar, entra a F1-18: protótipo visual das telas do Marco 1, para dar a direção da interface.
- Quem opinou: gerente (Claude) recomendou; Lohran aprovou e pediu o protótipo primeiro.

## 2026-12-08 · Segunda opinião da arquitetura (F1-02): resumo para decisão
- Contexto: o Gemini (`agy`) criticou `docs/arquitetura.md` em `docs/revisoes/F1-02-gemini.md`, com 13 problemas (4 críticos). O Claude respondeu no mesmo arquivo e publicou a versão 2 da arquitetura.
- O que fazer: aprovar a versão 2. Ela aceita os 13 pontos: segurança do login e do WebSocket atrás do `tailscale serve` (`trustProxy`, cookie `Secure` e `SameSite=Lax`, `preValidation`, fechar terminais no logout), validação do `remoteUrl`, `SaveResult` com commit e push separados, protocolo de reconexão do terminal sem perder texto, contratos completos em `shared/`, convenções do monorepo para a F1-04, provedor `gemini` abrindo o `agy` com modelo fixado e sem atualização automática, e a interface mínima do Marco 1.
- Por quê: são falhas que apareceriam na implementação ou no Windows; resolver agora custa só texto.
- Para o Lohran decidir: as dez Decisões da seção 7, com atenção à **Decisão 1** (só `127.0.0.1` + `tailscale serve`; muda o texto da F1-06, da F1-13 e da regra de rede) e à **Decisão 10** (WSL2 no Windows, com o nativo como plano B).
- Em aberto: fixar versão pelos instaladores nativos do Claude Code e do `agy`; onde o `agy` guarda o login no WSL2; como manter o WSL2 ligado (F1-08, F1-14, F1-15).
- Quem opinou: Gemini criticou; Claude respondeu; gerente (Claude) resumiu. Aguarda o Lohran.

## 2026-12-08 · Só `CLAUDE.md` e `AGENTS.md`; sem `GEMINI.md`
- Contexto: a F1-03 mostrou que o `agy` lê tanto `GEMINI.md` quanto `AGENTS.md` e deduplica por caminho, não por conteúdo. Com os dois iguais, o contexto entra em dobro no Gemini.
- Opções: só `CLAUDE.md` e `AGENTS.md`, iguais; base comum em `AGENTS.md` e acréscimos por IA (`GEMINI.md`, `AGENTS.override.md`); tirar o Gemini do Hub e usá-lo por fora.
- Decisão: o gerador cria só `CLAUDE.md` e `AGENTS.md`, com o mesmo conteúdo. O Codex e o `agy` leem o mesmo `AGENTS.md`; a função de cada IA vem do briefing de cada tarefa, não do arquivo de contexto. Instruções exclusivas por IA ficam para depois, se surgir necessidade.
- Quem opinou: gerente (Claude) recomendou o caminho simples, depois de propor a base com acréscimos; Lohran decidiu simplificar.

## 2026-12-08 · Antigravity CLI (`agy`) substitui o Gemini CLI no StarHub
- Contexto: o Gemini CLI deste Mac estava autenticado por chave de API, e a primeira chamada da F1-03 bateu na cota do AI Studio. O `agy` (Antigravity CLI, do Google) usa o login da assinatura, mostra a cota em `agy usage` e tem ACP nativo (`agy acp`).
- Opções: manter o Gemini CLI e trocar o login; usar o `agy` só no maestro; trocar no StarHub inteiro.
- Decisão: o `agy` substitui o Gemini CLI no StarHub inteiro: regras, maestro e o provedor do Hub (F1-08). Sempre com um modelo Gemini fixado, com `--mode accept-edits --sandbox` no maestro; nunca os modelos Claude ou GPT que o `agy` oferece. `GEMINI.md` continua sendo gerado até a F1-03 confirmar quais arquivos o `agy` lê.
- Em aberto: o suporte do `agy` no Windows e a versão a fixar entraram na F1-03; `docs/arquitetura.md` ainda cita o Gemini CLI e será ajustada na resposta à segunda opinião da F1-02.
- Quem opinou: Lohran decidiu; gerente (Claude) registrou.

## 2026-12-08 · Maestro chama o Gemini pelo Antigravity CLI (`agy`)
- Contexto: na primeira chamada da F1-03, o `gemini` CLI estava autenticado por chave de API (`gemini-api-key`) e recebeu 429 da cota do AI Studio. O `agy` (Antigravity CLI 1.5.25, do Google) usa o login da assinatura e mostra a cota em `agy usage`.
- Opções: arrumar o login do `gemini` CLI; usar o `agy` no maestro; usar o `agy` também como provedor do Hub.
- Decisão: o maestro chama o Gemini com `agy -p --mode accept-edits --sandbox --model gemini-4-neon-high`, nunca `--dangerously-skip-permissions` nem modelos Claude ou GPT. O provedor do Hub continua `gemini` até o Lohran decidir; a chave de API do `gemini` CLI fica para ele trocar ou apagar.
- Quem opinou: gerente (Claude) recomendou; Lohran aprovou.

## 2026-12-08 · Claude assume todas as tarefas do Codex
- Contexto: o Codex está sem cota até 10/12 e o Lohran não quer esperar.
- Opções: esperar o Codex na quinta; passar tudo para o Claude.
- Decisão: F1-06 a F1-11, F1-17, F1-13 e a parte técnica da F1-15 passam para o Claude. Segundas opiniões de código vão para o Gemini. O Codex volta em 10/12 como revisor e pode reassumir tarefas não iniciadas se a cota do Claude apertar.
- Quem opinou: Lohran decidiu; gerente (Claude) registrou.

## 2026-12-08 · Gerente e roteamento no Hub logo depois do Marco 1
- Contexto: o objetivo é parar de fazer o processo à mão; o maestro no Claude Code é provisório.
- Opções: seguir o roadmap original (gerente na Fase 3); trazer gerente e roteamento para logo depois do Marco 1.
- Decisão: logo depois do Marco 1, antes do Marco 2 e do resto da Fase 2.
- Quem opinou: gerente (Claude) recomendou; Lohran aprovou.

## 2026-12-08 · Maestro: Claude Code toca o backlog e chama Gemini e Codex pelas CLIs
- Contexto: o Lohran não quer abrir cada CLI, colar briefing e fazer push à mão.
- Opções: continuar manual até o Hub ficar pronto; o Claude Code orquestrar as outras CLIs em modo não interativo.
- Decisão: maestro conforme `docs/maestro.md`, acionado pela frase "toca o backlog". Gemini com `--approval-mode auto_edit` e Codex com `codex exec --sandbox workspace-write`, nunca os modos sem proteção. As outras IAs não commitam nem editam `hub/`; o maestro commita, faz push e para nas decisões do Lohran.
- Quem opinou: gerente (Claude) recomendou; Lohran aprovou.

## 2026-12-08 · Fase 1 dividida em Marco 1 (usável no Mac) e Marco 2
- Contexto: o Lohran quer usar o Hub o quanto antes para programar outros sistemas.
- Opções: Fase 1 inteira de uma vez; Marco 1 usável no Mac, depois celular, Windows e restauração.
- Decisão: dois marcos. Marco 1 cobre os critérios 1, 2, 4 e 5. Login, código portável para Windows e versões fixadas continuam desde o Marco 1. Nova tarefa F1-17 (interface mínima no computador); F1-12 vai para o Marco 2.
- Quem opinou: gerente (Claude) recomendou; Lohran aprovou.

## 2026-12-08 · Tarefas do Codex redistribuídas até 10/12
- Contexto: o Codex esgotou o limite semanal.
- Opções: esperar até quinta; redistribuir o que não depende dele.
- Decisão: segunda opinião da F1-02 vai para o Gemini; F1-04 e F1-05 vão para o Claude. O resto do Codex espera quinta.
- Quem opinou: gerente (Claude) recomendou; Lohran aprovou.

## 2026-12-08 · Repositório do StarHub em `~/dev/starhub`
- Contexto: o código do próprio Hub precisava de uma pasta no Mac antes de existir `~/StarHub`.
- Opções: `~/dev/starhub`, `~/StarHub/starhub`, só no Projeto do Claude.
- Decisão: `~/dev/starhub`, junto dos outros projetos de código. `~/StarHub` fica para os projetos que o Hub vai gerenciar.
- Quem opinou: gerente (Claude) recomendou; Lohran decidiu.

## 2026-12-08 · Forma de trabalhar: misto
- Contexto: entrevista de criação do projeto.
- Opções: consultar antes de toda decisão; fazer e revisar depois; misto.
- Decisão: misto. Consulta só em decisões difíceis de desfazer e em segurança; o rotineiro é revisado depois.
- Quem opinou: gerente (Claude) recomendou; Lohran decidiu.

## 2026-12-08 · Gerente de projeto roda no Sonnet com esforço médio
- Contexto: o gerente não deve gastar a cota do modelo principal.
- Opções: Sonnet; modelo leve do Gemini.
- Decisão: Sonnet com esforço médio. Se a cota do Claude apertar, testar um modelo leve do Gemini na Fase 3.
- Quem opinou: Lohran (documento de visão).

## 2026-12-08 · Pastas dos projetos fora de pastas sincronizadas
- Contexto: onde ficam os projetos gerenciados e as configurações.
- Opções: caminho fixo; pasta raiz configurável.
- Decisão: `~/StarHub/projetos/<projeto>` no Mac e `C:\Users\<você>\StarHub\projetos\<projeto>` no Windows (ou `~/StarHub` no WSL); configurações em `~/StarHub/config`. A raiz é configuração, nunca caminho fixo, e nunca fica em iCloud, OneDrive ou Google Drive: quem sincroniza é o GitHub.
- Quem opinou: Lohran (documento de visão).

## 2026-12-08 · Acesso remoto só pelo Tailscale, com login
- Contexto: o servidor executa comandos no PC.
- Opções: expor na internet; túnel público; Tailscale.
- Decisão: Tailscale, sem nada exposto na internet, com login no Hub.
- Quem opinou: Lohran (documento de visão).

## 2026-12-08 · Arquitetura cliente e servidor com PWA, em TypeScript
- Contexto: acessar do Mac e do celular com os mesmos dados, e o Lohran conseguir ler o código.
- Opções: Electron; Tauri; servidor Node com interface PWA.
- Decisão: servidor Node no PC e interface React como PWA, TypeScript de ponta a ponta. Electron e Tauri descartados por enquanto (não servem para o celular; Tauri teria núcleo em Rust). Servidor definitivo no Windows, desenvolvimento no Mac.
- Quem opinou: Lohran (documento de visão).

## 2026-12-08 · Integração pelas CLIs oficiais, sem API
- Contexto: usar as assinaturas sem custo por token.
- Opções: APIs; CLIs oficiais via ACP; terminal embutido.
- Decisão: CLIs oficiais via ACP (Gemini CLI nativo; `claude-agent-acp` e `codex-acp` como adaptadores), com terminal embutido como plano B. A Fase 1 entrega só o terminal; o ACP fica para a Fase 2.
- Quem opinou: Lohran (documento de visão).

## 2026-12-08 · Nada vai para mais de uma IA por padrão
- Contexto: proteger as cotas das assinaturas.
- Opções: enviar para várias IAs; uma por vez com segunda opinião por critérios.
- Decisão: uma IA por vez. Segunda opinião só nos cinco casos previstos, em debate de no máximo duas rodadas.
- Quem opinou: Lohran (documento de visão).
