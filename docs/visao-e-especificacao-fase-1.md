# StarHub — Visão e Especificação da Fase 1

Dec 8, 2026 · @Lohran

> Cópia do documento de referência do Projeto STARHUB. Os diagramas de arquitetura e de roadmap ficam no documento original.

## Visão

O StarHub é um app pessoal que reúne Claude, ChatGPT (Codex) e Gemini num só lugar, com os projetos no centro. Ele roda as CLIs oficiais de cada IA com o login das assinaturas, sem API e sem custo por token. A referência é o [Monocode](https://github.com/hardbeat920/monocode), que segue a mesma lógica mas não tem Gemini nem uma camada de projetos.

**Problema que resolve:** hoje o contexto de cada projeto fica espalhado nos chats de três empresas, e é preciso repetir tudo a cada troca de IA.

**Princípios**

- **Sem API:** só CLIs oficiais com login de assinatura. O Hub nunca guarda nem usa tokens de API.
- **Projeto no centro:** você abre um projeto e escolhe com qual IA trabalhar nele naquele momento.
- **Economia de cota:** nada é enviado para mais de uma IA por padrão. O roteamento é feito por regras e o gerente entra só em momentos-chave.
- **A memória é sua:** contexto, decisões e backlog ficam em arquivos de texto no repositório do projeto.
- **Uso pessoal:** um usuário só, sem planos de virar produto.

## Decisões tomadas

| Tema | Decisão | Por quê |
| --- | --- | --- |
| Integração com as IAs | CLIs oficiais via ACP (Agent Client Protocol), com terminal embutido como plano B | Um protocolo só para as três; usa as assinaturas |
| Gemini | Antigravity CLI (`agy`), com ACP nativo (`agy acp`) e sempre um modelo Gemini fixado. Substituiu o Gemini CLI em 2026-12-08 | Usa o login da assinatura e mostra a cota (`agy usage`); o Gemini CLI estava preso a chave de API. Gemini é o que falta no Monocode |
| Claude e Codex | Adaptadores ACP prontos: `claude-agent-acp` e `codex-acp` | Evita reescrever integração |
| Arquitetura | Cliente e servidor: servidor no PC, interface como PWA | Acessar do Mac e do celular com os mesmos dados |
| Stack | TypeScript de ponta a ponta: servidor Node, interface React | Você lê e revisa o código que as IAs escreverem |
| Electron / Tauri | Descartados por enquanto | Não servem para o acesso pelo celular; Tauri teria núcleo em Rust |
| Acesso remoto | Tailscale, sem expor nada na internet, com login no Hub | O servidor executa comandos no PC |
| Ambiente | Desenvolvimento no Mac agora; servidor definitivo no Windows | O servidor precisa rodar nos dois desde o início |
| Envio para várias IAs | Nunca por padrão; só segunda opinião com critérios | Protege as cotas das assinaturas |

## Arquitetura

O servidor no PC de casa é o único que roda as CLIs e guarda os projetos. O Mac e o celular acessam pelo Tailscale, e o GitHub guarda uma cópia que permite ao Mac assumir se o PC parar.

## Gerente de projeto e roteamento

Cada projeto novo nasce com um gerente de projeto. Ele planeja e organiza, mas não executa, e roda num modelo mais leve para poupar cota.

**O que o gerente faz**

- **Ao criar o projeto:** faz uma entrevista curta e gera o documento do projeto e o backlog, com a IA recomendada e o motivo em cada tarefa.
- **Nos momentos-chave:** entra na criação do projeto, no fechamento de fase e quando você chama. Não fica no meio de toda conversa.
- **Escreve briefings curtos:** a IA que executa recebe só o que a tarefa precisa, não o projeto inteiro.
- **Considera as cotas:** se uma IA estiver perto do limite, sugere outra ou deixa a tarefa para depois.

**Roteamento por regras**

Uma tabela editável decide qual IA recebe cada tipo de tarefa, sem gastar token. O gerente só é chamado quando nenhuma regra se aplica. A tabela inicial é um ponto de partida para ajustar com o uso:

| Tipo de tarefa | IA inicial |
| --- | --- |
| Arquitetura, especificação e escrita | Claude |
| Implementação de código | Codex |
| Pesquisa e documentos longos | Gemini |
| Revisão e segunda opinião | Uma IA diferente da que executou |

**Segunda opinião**

A IA que está trabalhando pede a segunda opinião sozinha em cinco casos:

1. Decisão difícil de desfazer (arquitetura, banco de dados, tecnologia).
2. Segurança, dados pessoais ou dinheiro.
3. Insegurança própria ou mais de um caminho razoável.
4. Duas ou três tentativas falhas no mesmo problema.
5. Discordância de algo que você pediu.

Funciona como um debate de no máximo duas rodadas: a segunda IA critica, a primeira responde e o gerente resume numa recomendação para você decidir. Se a IA revisora estiver perto do limite, o gerente avisa antes. Tudo fica registrado no diário de decisões.

## Dados, backup e recuperação

Tudo o que importa vira arquivo de texto dentro do repositório do projeto. O banco do Hub (SQLite) serve só de índice e pode ser reconstruído a partir dos arquivos.

**Arquivos de cada projeto**

- `hub/contexto.md`: regras, objetivo e status. É a fonte única.
- `hub/backlog.md`: tarefas, com a IA recomendada para cada uma.
- `hub/decisoes.md`: diário de decisões e resumos de sessão.
- `CLAUDE.md` e `AGENTS.md`: gerados pelo Hub a partir de `contexto.md`, com o mesmo conteúdo. O `CLAUDE.md` é lido pelo Claude Code; o `AGENTS.md`, pelo Codex e pelo `agy`. Ninguém edita esses dois à mão. Não há `GEMINI.md`: o `agy` lê os dois e duplicaria o contexto.

**Camadas de backup**

| Camada | O que cobre | Como |
| --- | --- | --- |
| GitHub privado | Código e arquivos `hub/` | Commit e push automáticos no fim de cada sessão |
| Nuvem (ex.: Google Drive) | Configurações do Hub: regras de roteamento, personas, preferências | Exportação diária |
| Fora do backup | Logins das CLIs, senhas e tokens | Basta logar de novo; nunca vão para o repositório |

**O Mac como plano B**

No dia a dia, o Windows é o cérebro e o Mac e o celular são telas. Se o PC parar, o Mac assume com os mesmos dados: clona os repositórios, restaura as configurações, faz login nas CLIs e sobe o mesmo servidor. Esse caminho é testado já na Fase 1, porque backup nunca testado não dá garantia nenhuma.

## Roadmap

Quatro fases com três portões de aceite. A Fase 1 é a única com especificação fechada (abaixo). As outras serão detalhadas quando a anterior passar no aceite.

## Especificação da Fase 1

A Fase 1 entrega o esqueleto do Hub: projetos organizados e qualquer uma das três IAs aberta na pasta do projeto, por um terminal embutido, acessível do Mac e do celular.

**Dentro do escopo**

1. **Servidor Node em TypeScript** que roda no macOS e no Windows, com login por senha única.
2. **Projetos:** criar, listar e abrir. Cada projeto é uma pasta com repositório git e a estrutura `hub/` criada automaticamente.
3. **Detecção das CLIs:** o Hub verifica se `claude`, `codex` e `agy` estão instaladas e mostra como instalar a que faltar.
4. **Terminal embutido:** abre a CLI escolhida na pasta do projeto. A sessão vive no servidor, então dá para sair do Mac e continuar no celular no mesmo ponto.
5. **Contexto único:** ao salvar `hub/contexto.md`, o Hub gera `CLAUDE.md` e `AGENTS.md`.
6. **Salvar sessão:** um botão faz commit e push do projeto.
7. **PWA:** interface instalável, que funciona bem na tela do celular.

**Fora do escopo (fases seguintes)**

- Chat estruturado via ACP
- Gerente de projeto, roteamento e segunda opinião
- Painel de cotas
- Backup automático das configurações na nuvem

**Stack sugerida**

Node LTS, Fastify com WebSocket, React com Vite, xterm.js com node-pty para o terminal, SQLite para o índice e simple-git para o git. As IAs podem propor alternativas, desde que tudo continue em TypeScript.

**Estrutura inicial do repositório**

```
starhub/
  server/      # Node + Fastify: projetos, CLIs, terminal, git
  web/         # React + Vite: PWA
  shared/      # tipos TypeScript usados pelos dois
  docs/        # este documento e decisões do próprio StarHub
  CLAUDE.md
  AGENTS.md
```

**Critérios de aceite**

- [ ] Criar um projeto pela interface gera a pasta, o repositório git e os arquivos `hub/`
- [ ] Abrir Claude Code, Codex e Antigravity CLI na pasta de um projeto, pelo terminal embutido
- [ ] Começar uma sessão no Mac e continuar no celular, pelo Tailscale, sem perder nada
- [ ] Editar `contexto.md` atualiza os arquivos de contexto das CLIs (`CLAUDE.md` e `AGENTS.md`)
- [ ] O botão Salvar sessão faz commit e push no GitHub privado
- [ ] O servidor sobe no Windows (nativo ou WSL), num teste rápido
- [ ] Restaurar um projeto do GitHub numa pasta limpa e abrir no Hub funciona

## Riscos e questões em aberto

| Risco | Impacto | Como tratar |
| --- | --- | --- |
| CLIs se comportam diferente no Windows | Algo que funciona no Mac falha no servidor definitivo | Teste rápido no Windows já na Fase 1; WSL como alternativa |
| node-pty precisa de ferramentas de compilação no Windows | Instalação mais trabalhosa | Documentar a instalação no `README` |
| As CLIs e o ACP mudam rápido | Uma atualização quebra a integração | Fixar versões e atualizar de propósito, nunca sozinho |
| O servidor executa comandos no PC | Acesso indevido é grave | Só pelo Tailscale, com login; nada exposto na internet |
| Termos de uso das assinaturas | Uso automatizado fora do permitido | Usar só as CLIs oficiais, do jeito previsto por cada empresa |

**Questões levantadas e respostas**

- **Nome:** StarHub (by Stardust).
- **Pastas dos projetos:** `~/StarHub/projetos/<projeto>` no Mac e `C:\Users\<você>\StarHub\projetos\<projeto>` no Windows (ou `~/StarHub` dentro do WSL, se as CLIs rodarem lá). Configurações em `~/StarHub/config`.
  - Nunca dentro de iCloud, OneDrive ou Google Drive: quem sincroniza é o GitHub. No Mac, isso inclui Mesa e Documentos quando estão no iCloud.
  - A pasta raiz é uma configuração do StarHub, não um caminho fixo no código.
- **Modelo do gerente de projeto:** Sonnet com esforço médio. Se a cota do Claude apertar, testar um modelo leve do Gemini na Fase 3.
- **Medição da cota restante:** em aberto; discutir mais à frente.
