# Backlog do StarHub

Status possíveis: `a fazer`, `em andamento`, `bloqueada`, `revisão`, `feita`.

## Fase 1: app para Mac

Em 10/12 a Fase 1 passou a ser um app nativo em Swift, só para Mac (ver `decisoes.md`). Pronto quando os 5 critérios de `contexto.md` passarem.

| ID | Tarefa | IA | Motivo | Aceite | Status |
| --- | --- | --- | --- | --- | --- |
| F1-00 | Montar o maestro: o Claude Code toca o backlog e chama Gemini e Codex pelas CLIs em modo não interativo (`docs/maestro.md`, frase "toca o backlog") | Gerente + você | automação do processo; você testa | ao ouvir "toca o backlog", o Claude Code executa a F1-03 pelo Gemini sem você colar nada, commita, faz push e para no ponto certo | feita |
| F1-01 | Criar o repositório privado `starhub` no GitHub e fazer o primeiro push | Você | precisa da sua conta | `main` no GitHub com os commits iniciais | feita |
| F1-02 | Definir a arquitetura da Fase 1: módulos, interface dos provedores, contratos WebSocket, formato dos arquivos `hub/` e interface mínima do Marco 1 (versão 2, depois da crítica do Gemini) | Claude | arquitetura; difícil de desfazer, pede segunda opinião do Gemini (era Codex) | `docs/arquitetura.md` aprovado por você, com a crítica do Gemini resumida em `decisoes.md` | feita |
| F1-03 | Pesquisar o Windows: node-pty e ferramentas de compilação; Claude Code, Codex e Gemini CLI no Windows nativo e no WSL; versões a fixar | Gemini | pesquisa; também alimenta a arquitetura e é o primeiro teste do maestro | `docs/pesquisa-windows.md` com recomendação (nativo ou WSL), passos de instalação e versões | feita |
| F1-18 | Protótipo das telas do Marco 1 no Starpoint (começou no Paper), via MCP, a partir da seção 8 de `docs/arquitetura.md`: componentes, todas as telas e o fluxo completo. Sempre 3 direções visuais; cada ajuste mostra o antes e o depois | Gemini | design pelo `agy` com o MCP do Paper, por decisão sua (a tabela indicaria Claude); se o Paper não funcionar no `agy`, volta para o Claude | uma direção escolhida por você, com componentes e telas no Starpoint; resumo e decisões em `docs/` | feita |
| F1-19 | Reescrever a arquitetura para o app em Swift: módulos, terminal embutido, o que acontece com as sessões ao fechar o app, onde guardar o índice, assinatura do app | Claude | arquitetura; difícil de desfazer, pede segunda opinião (Gemini; o Codex estava sem cota) | `docs/arquitetura.md` aprovado por você | feita |
| F1-20 | Criar o projeto Swift e remover o monorepo TypeScript; atualizar README e `.gitignore` | Claude | implementação | o app abre uma janela no Mac e os testes passam pela linha de comando | feita |
| F1-05 | Configuração: pasta raiz (padrão `~/StarHub`) e aviso se estiver sincronizada | Claude | implementação | testes cobrem a detecção de pasta sincronizada | feita |
| F1-07 | Projetos: criar, listar e abrir, com os modelos `hub/` e `git init` | Claude | implementação | criar pelo app gera pasta, repositório e os três arquivos `hub/` | feita |
| F1-08 | Detecção das CLIs `claude`, `codex` e `agy` (sempre com modelo Gemini) | Claude | implementação | o app mostra o status das três e como instalar a que falta | feita |
| F1-09 | Terminal embutido na pasta do projeto | Claude | implementação | as três CLIs abrem; trocar de projeto e voltar mantém a sessão | feita |
| F1-10 | Gerador de contexto: `hub/contexto.md` gera `CLAUDE.md` e `AGENTS.md` | Claude | implementação | teste passa; editar pelo app atualiza os dois arquivos | feita |
| F1-11 | Salvar sessão: commit e push com o git do sistema, nunca force push | Claude | implementação | o commit aparece no GitHub privado; o app não guarda token | feita |
| F1-17 | Telas do app conforme o protótipo, com atalhos, menu e notificações definidos na F1-19 | Claude | implementação | o fluxo completo funciona no app e você aprova o acabamento | feita |
| F1-21 | No lugar das versões das CLIs, mostrar o limite de uso de cada IA e, quando acabar, o tempo até renovar (as versões continuam nos detalhes) | Claude | pedido do Lohran em 10/12; começa pesquisando o que cada CLI informa, sem API | o rodapé mostra o uso de cada IA que a CLI informar e, esgotado, quando renova; o que não der para obter é dito ao Lohran | feita |
| F1-22 | Teste de integração: o ciclo completo (criar projeto, abrir as três CLIs, editar o contexto, Salvar sessão, restaurar do GitHub e reabrir) | Claude + você | pedido do Lohran em 10/12; confere que as partes funcionam juntas | o que der é um teste automático pela linha de comando; o resto é um roteiro curto que você segue no app, sem falhas | feita |
| F1-23 | Testes unitários e de ponta a ponta para cada funcionalidade, procurando erros e vulnerabilidades | Claude + Codex (revisão) | pedido do Lohran em 10/12, depois de erros que os testes não pegaram; começa quando ele pedir | lista de funcionalidades com o teste de cada uma; testes rodam no mesmo modo de compilação do app; o que só dá para ver à mão fica listado | feita |
| F1-16 | Aceite da Fase 1, incluindo restaurar um projeto do GitHub numa pasta limpa | Você + gerente | fechamento de fase | os 5 critérios marcados em `contexto.md` | feita |

**Sequência sugerida:** F1-19 (aprovada por você), F1-20, F1-05, F1-07 a F1-11, F1-17, F1-21, F1-22, F1-16.

**Fora da Fase 1** (voltam quando houver port): login (F1-06), telas do celular (F1-12), PWA e Tailscale (F1-13), README do Windows (F1-14), teste no Windows (F1-15).

**Cotas**
- 2026-12-08: o Codex esgotou o limite semanal (volta em 10/12). Por decisão do Lohran, todas as tarefas dele passaram para o Claude. As segundas opiniões que seriam do Claude vão para o Gemini.
- A partir de 10/12, o Codex volta como revisor de código (segunda opinião). Se a cota do Claude apertar, o Codex pode reassumir tarefas que ainda não começaram.
- O Claude concentra a implementação da Fase 1. Se a cota dele apertar, o maestro para e avisa antes de seguir.
- 2026-12-08: a primeira chamada da F1-03 parou. O Gemini CLI está autenticado por chave de API (`gemini-api-key`), não pelo login da assinatura, e recebeu 429 (cota do AI Studio) nas buscas. O maestro passou a chamar o Gemini pelo `agy` (login da assinatura); cota semanal do Gemini em 42%, renova em 12/12.

## Fase 2: gerente dentro do app (a detalhar)

| ID | Tarefa | IA | Motivo | Aceite | Status |
| --- | --- | --- | --- | --- | --- |
| F2-01 | Verificar os termos das três empresas para um app gratuito distribuído, inclusive o modo automático | Gemini | pesquisa; um "não" muda o desenho do gerente | `docs/pesquisa-termos.md` com o que é permitido, proibido ou incerto, com fontes | revisão |
| F2-02 | No Quadro, mandar um cartão para a IA: sugestão pela tabela de roteamento, texto da tarefa revisável e abertura no terminal | Claude | primeiro pedaço do gerente, no modo acompanhado | num cartão, o app sugere a IA com o motivo; Começar abre a aba com a tarefa escrita; coberto por teste | feita |
| F2-03 | Montar o plano de um projeto novo: o gerente entrevista e preenche contexto, backlog e decisões; o app oferece atualizar `CLAUDE.md` e `AGENTS.md` | Claude | sem isso o projeto nasce com textos de exemplo | num projeto novo, um clique abre a IA com o roteiro; depois das respostas, o Quadro tem as tarefas e os gerados são atualizados pelo app | feita |
| F2-04 | Segunda opinião: num cartão em revisão, outra IA abre em modo de leitura com o pedido de crítica | Claude | já achou problemas sérios no próprio StarHub | o app sugere uma IA diferente da autora; ela abre sem poder editar; coberto por teste | feita |
| F2-05 | Fechar fase pelo app (pendências, registro no diário e tag `fase-N` no GitHub) e aviso quando a IA sugerida estiver perto do limite | Claude | o Lohran quer versionar por fase; o gerente considera as cotas | num projeto salvo, Fechar fase mostra o que falta, registra e cria a tag no remoto; coberto por teste | revisão |

## Fase 3: distribuição (proposta)

| ID | Tarefa | IA | Motivo | Aceite | Status |
| --- | --- | --- | --- | --- | --- |
| F3-01 | Nome e identidade para o público: nome, ícone e avisos de independência das três empresas | Você + Claude | o nome atual pode colidir com marca existente | nome conferido, ícone no app e tela Sobre com os avisos | feita |
| F3-02 | Primeiro uso: guiar quem não tem as CLIs, o git ou o GitHub configurados | Claude | outra pessoa não terá o Mac preparado como o seu | num Mac sem nada, o app diz o que falta e como instalar | revisão |
| F3-03 | Não esconder a chave de API e avisar que ela cobra por uso | Claude | exigência dos termos (decisão de 10/12) | com chave presente, o aviso aparece; coberto por teste | feita |
| F3-04 | Consulta de limite do Claude e do Codex: decidir o que vem ligado | Claude | a pesquisa marcou como incerto num app público | comportamento decidido e aplicado | feita |
| F3-05 | Perguntas à Anthropic e à OpenAI sobre o uso num app gratuito | Você + Claude | termos incertos; é o dono do app que pergunta | perguntas enviadas e respostas registradas | bloqueada (o Lohran não vai enviar agora) |
| F3-06 | Empacotar para download (notarizar fica para quando houver conta da Apple) | Claude + você | sem isso o macOS bloqueia o app; precisa da conta paga da Apple | outro Mac instala pelo `.dmg` e abre, liberando uma vez nos Ajustes (sem conta da Apple) | revisão |
| F3-08 | Tela Provedores: cada pessoa conecta as IAs que quer, vê a conta e o uso; o app só usa as conectadas | Claude | pedido do Lohran em 11/12, como no Monocode Native | conectar, entrar na conta e desconectar pela tela; nada é consultado nem aberto sem conexão; coberto por teste | feita |
| F3-07 | Página de download e atualização | Claude | público em geral | a pessoa baixa a versão nova sem instruções | a fazer |
| F3-09 | Nova bateria completa de testes antes de publicar: repetição, CLIs de verdade, restauração e revisão do Codex no que é novo | Claude + Codex | pedido do Lohran em 11/12 | achados corrigidos com teste; várias rodadas sem falha | em andamento |

**Depois, nesta ordem (a detalhar):** repositório público sem divulgação; versão para Windows; versão para celular; o mesmo trabalho acessível nos três.

## Depois da Fase 1: gerente e roteamento no Hub

Prioridade logo após a Fase 1, antes de qualquer port: levar o maestro para dentro do Hub, com a tabela de roteamento, os briefings, a segunda opinião e as paradas para decisão na interface. Será detalhado quando a Fase 1 fechar.

## Marco futuro: mais IAs

Pedido do Lohran em 11/12: a primeira versão lançada tem só Claude Code, Codex e Gemini (`agy`); outras entram depois. O rodapé e as listas já mostram só as IAs conectadas, e uma IA nova deve aparecer do mesmo jeito. Hoje as três estão fixas no código (`ProviderID`); antes de somar a quarta, vale transformar cada uma numa descrição única (comando, login, limite, cor).

## Marco futuro: integrações e extensões

Pedido do Lohran em 10/12: poder ligar integrações e instalar extensões no StarHub, ao estilo do VS Code. Fora da Fase 1. A ordem em relação ao gerente no Hub e às demais fases será decidida quando a Fase 1 fechar, junto com o que uma extensão pode fazer e como isso afeta a segurança.

## Fases 2 a 4
Serão detalhadas quando a fase anterior passar no aceite. Já previstos para depois: chat estruturado via ACP; painel de cotas; backup automático das configurações na nuvem.
