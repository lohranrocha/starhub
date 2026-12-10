# Pesquisa de Termos de Uso e Marcas para Distribuição Pública (F2-01)

Data da pesquisa: 2026-12-10 · Autor: Gemini (`agy`)

> Este documento responde ao briefing `docs/briefings/F2-01.md`. Avalia o cenário de um **app gratuito de macOS distribuído ao público geral**, no qual cada pessoa usa as próprias assinaturas nas CLIs oficiais (`claude`, `codex`, `agy`), sem que o app toque em tokens, sem API paga e sem proxy.
>
> **Critério de rigor:** foram consideradas apenas fontes oficiais da Anthropic, da OpenAI e do Google. Onde não existe texto oficial claro cobrindo o caso de distribuição pública de app de terceiros com assinatura do usuário, o item foi marcado como **Incerto**. Esta pesquisa é técnica e documental — não substitui aconselhamento jurídico formal.

---

## Conferência do gerente (2026-12-10), antes de usar este relatório

A página [Legal and compliance](https://code.claude.com/docs/en/legal-and-compliance) foi relida. Só os pontos da Anthropic foram conferidos.

- **`claude -p` não é citado na página.** O item (b) da Anthropic deve ser lido como **incerto, com risco**, e não "proibido". Há texto proibindo o desenvolvedor de rotear pedidos pelas credenciais do plano "em nome dos usuários", e texto preservando o direito de o usuário usar o Claude Code oficial com a própria assinatura.
- **Confirmado:** quem roda o Claude Code num produto não pode remover, desativar nem restringir métodos de autenticação, inclusive a chave de API do próprio usuário.
- **Faltava no relatório:** a página diz que pré-instalar ou rodar o Claude Code em produtos ou serviços exige aceitar os **Commercial Terms** da Anthropic. Não está claro se isso vale para um app gratuito que usa a CLI já instalada pelo usuário. Perguntar à Anthropic antes de distribuir.

## Tabela resumo: item × empresa

| Item | Anthropic (`claude` / Claude Code) | OpenAI (`codex` / Codex CLI) | Google (`agy` / Antigravity CLI · Gemini) |
| --- | --- | --- | --- |
| **(a) Abrir a CLI oficial, sem modificar, num terminal embutido** | **Permitido** *(com condições — ver conflito com remoção de `ANTHROPIC_API_KEY`)* | **Incerto** *(sem cláusula explícita para app distribuído; baixo risco prático)* | **Permitido** *(binário oficial sem modificações, conta individual)* |
| **(b) Rodar sem tela em modo automático (`claude -p`, `codex exec`, `agy -p`), disparada pelo app** | **Proibido** *(com assinatura OAuth; exige chave de API do usuário para produto de terceiros)* | **Incerto** *(não há texto claro para app distribuído sem Sign in with ChatGPT)* | **Permitido** *(explicitamente autorizado na Seção 6 dos termos do Antigravity)* |
| **(c) Consultar limite de uso (`claude -p /usage`, `codex app-server`, `agy usage`)** | **Incerto** *(alto risco: `-p /usage` não é documentado e polling de terceiros via OAuth esbarra na restrição de automação)* | **Incerto** *(método `account/rateLimits/read` é oficial no `app-server`, mas partes são experimentais e uso em app público sem SIWC não é claro)* | **Permitido** *(`agy usage --json` é interface oficial de shell para assinatura)* |
| **(d) Usar os nomes Claude, Codex e Gemini na interface** | **Permitido** *(só texto simples descritivo, sem logo/UI da Anthropic e sem sugerir afiliação)* | **Permitido** *(só texto simples referencial verdadeiro, sem logo nem nome no título do app)* | **Permitido** *(só texto simples descritivo, sem ícone/logo do Gemini e com atribuição legal)* |

---

## Trechos e fundamentos oficiais por item

### (a) Abrir a CLI oficial, sem modificar, num terminal embutido

#### Anthropic (`claude`) — **Permitido** *(com condições obrigatórias)*
- **Fonte:** [Claude Code — Legal and compliance](https://code.claude.com/docs/en/legal-and-compliance) *(verificado em 2026-12-10)*.
- **O que o texto oficial diz:** na seção *Preinstalling or running Claude Code in products or services*, a Anthropic estabelece que rodar o Claude Code dentro de produtos ou serviços de terceiros exige cumprir cumulativamente:
  1. **Integridade do binário:** o binário do Claude Code não pode ser modificado; deve ser instalado e executado exatamente como publicado pela Anthropic.
  2. **Não restringir métodos de autenticação:** não é permitido remover, desabilitar ou restringir nenhum método de autenticação embutido — incluindo login com conta Claude **ou com chave de API própria do usuário**.
  3. **Sem intermediação nem revenda:** o terceiro não pode pagar, revender ou intermediar o uso de Claude em nome dos usuários finais.
  4. **Autenticação direta do usuário final:** cada usuário autentica com suas próprias credenciais (incluindo *"Claude subscription plan credentials"*, chave de API própria ou provedor 3P autorizado), sendo faturado diretamente sob seu contrato com a Anthropic.
- **Condição complementar:** na seção *Authentication and credential use* da mesma página, o app de terceiros não pode oferecer login `claude.ai` próprio nem coletar, armazenar ou intermediar tokens OAuth ou de sessão.

#### OpenAI (`codex`) — **Incerto**
- **Fontes:**
  - [OpenAI Terms of Use](https://openai.com/policies/terms-of-use/) *(vigência: 2026-01-01; verificado em 2026-12-10)*.
  - [OpenAI Sign in with ChatGPT Terms](https://openai.com/policies/sign-in-with-chatgpt-terms/) *(vigência: 2026-11-04; verificado em 2026-12-10)*.
  - [Repositório oficial `openai/codex`](https://github.com/openai/codex) *(licença Apache-2.0; verificado em 2026-12-10)*.
- **O que o texto oficial diz:** o código da CLI `codex` é distribuído sob licença **Apache-2.0**, e os Termos de Uso cobrem o acesso pelo titular da conta. Os *Sign in with ChatGPT Terms* regulam apenas apps que implementam diretamente o fluxo OAuth do ChatGPT (obtendo tokens de acesso/atualização).
- **Por que é incerto:** não há cláusula oficial nos documentos públicos da OpenAI autorizando ou proibindo expressamente um app desktop de terceiros distribuído ao público que apenas embute um terminal (PTY) e abre o binário oficial `codex` já autenticado pelo usuário. Embora na prática seja equivalente a abrir o `codex` no terminal integrado de uma IDE, falta texto explícito.

#### Google (`agy`) — **Permitido**
- **Fontes:**
  - [Google Antigravity Additional Terms of Service](https://antigravity.google/terms) *(Seção 6 atualizada em nov/dez de 2026 — 2026-11-30 / 2026-12-01; verificado em 2026-12-10)*.
  - [Google Antigravity Docs](https://antigravity.google/docs) *(verificado em 2026-12-10)*.
  - [Google Terms of Service](https://policies.google.com/terms) *(vigência: 2024-05-22; verificado em 2026-12-10)*.
- **O que o texto oficial diz:** a Seção 6 atualizada dos Termos Adicionais do Antigravity autoriza explicitamente executar o binário/harness oficial **sem modificações** a partir de interfaces de terceiros e superfícies suportadas (como gerenciadores de terminal, UIs alternativas via ACP e extensões oficiais), mantendo vedados apenas: extração/reaproveitamento de tokens OAuth fora do runtime oficial, proxy bruto de modelo e compartilhamento/pooling de assinatura entre múltiplos usuários. Além disso, eventual suspensão por violação fica isolada ao acesso Antigravity, sem atingir a conta Google geral (Gmail, Drive, etc.), com caminho formal de apelação.

---

### (b) Rodar sem tela em modo automático (`claude -p`, `codex exec`, `agy -p`), disparada pelo app

#### Anthropic (`claude -p`) — **Proibido** *(usando assinatura do usuário)*
- **Fontes:**
  - [Claude Code — Legal and compliance](https://code.claude.com/docs/en/legal-and-compliance) *(verificado em 2026-12-10)*.
  - [Anthropic Consumer Terms of Service](https://anthropic.com/legal/consumer-terms) *(vigência: 2025-10-08; verificado em 2026-12-10)*.
  - [Claude Help Center — planos, OAuth e ferramentas de terceiros](https://support.claude.com) *(verificado em 2026-12-10)*.
- **O que o texto oficial diz:**
  - Em *Authentication and credential use* (`code.claude.com/docs/en/legal-and-compliance`), a Anthropic afirma que a autenticação OAuth das assinaturas (Free, Pro, Max, Ultra, Team, Enterprise) destina-se exclusivamente ao *"ordinary use of Claude Code and other native Anthropic applications"*, e que **desenvolvedores que constroem produtos ou serviços que interagem com as capacidades do Claude — incluindo os que usam o Agent SDK — devem usar autenticação por chave de API** (via Claude Console ou provedor de nuvem suportado), não podendo rotear requisições através de credenciais de planos Free, Pro, Max ou Ultra em nome dos usuários.
  - Na Central de Ajuda (`support.claude.com`), a Anthropic reafirma que o caminho para software de terceiros é chave de API e reserva-se o direito de redirecionar qualquer uso tolerado por ferramentas de terceiros para créditos pagos à parte (**extra usage**), fora do limite da assinatura.
  - Os *Consumer Terms of Service* restringem acesso automatizado/não humano fora dos usos nativos autorizados, direcionando automação programática em produtos de terceiros para a API sob *Commercial Terms*.
- **Conclusão:** diferentemente de abrir o terminal interativo para o usuário operar diretamente o Claude Code (item a), um app distribuído ao público que dispara `claude -p` automaticamente sem tela sobre a assinatura OAuth do usuário entra em conflito direto com essas diretrizes. O caminho compatível para automação programática em produto de terceiros é chave de API própria do usuário (fora da assinatura).

#### OpenAI (`codex exec`) — **Incerto**
- **Fontes:**
  - [OpenAI Codex Documentation (`codex exec`)](https://developers.openai.com/codex) *(verificado em 2026-12-10)*.
  - [OpenAI Terms of Use](https://openai.com/policies/terms-of-use/) *(vigência: 2026-01-01; verificado em 2026-12-10)*.
  - [OpenAI Sign in with ChatGPT Terms](https://openai.com/policies/sign-in-with-chatgpt-terms/) *(vigência: 2026-11-04; verificado em 2026-12-10)*.
  - [OpenAI Developers — Sign in with ChatGPT](https://platform.openai.com/docs/guides/sign-in-with-chatgpt) *(verificado em 2026-12-10)*.
- **O que o texto oficial diz:**
  - A documentação oficial do Codex descreve `codex exec` como o modo não interativo/headless oficial para scripts, automações e pipelines de CI/CD.
  - Os Termos de Uso gerais proíbem usar métodos automatizados ou programáticos para extrair dados ou conteúdo dos Serviços, salvo quando permitido.
  - Para aplicativos de terceiros que desejam permitir que usuários consumam a assinatura ChatGPT em recursos de IA do app, a OpenAI disponibilizou o fluxo formal **Sign in with ChatGPT (SIWC)** (regido pelos *Sign in with ChatGPT Terms*, sujeito a identificação do app, fluxos OAuth suportados e elegibilidade/aprovação conforme o caso de uso).
- **Por que é incerto:** não há texto claro da OpenAI confirmando se um aplicativo desktop distribuído ao público pode disparar `codex exec` automaticamente reaproveitando a sessão já logada na CLI do usuário sem aderir ao fluxo *Sign in with ChatGPT*.

#### Google (`agy -p`) — **Permitido**
- **Fontes:**
  - [Google Antigravity Additional Terms of Service](https://antigravity.google/terms) *(Seção 6 atualizada em nov/dez de 2026; verificado em 2026-12-10)*.
  - [Google Antigravity Docs](https://antigravity.google/docs) *(verificado em 2026-12-10)*.
- **O que o texto oficial diz:** a Seção 6 dos Termos Adicionais do Antigravity permite **explicitamente**:
  1. Executar a CLI oficial sem modificações em **modo headless (`agy -p`)** a partir de scripts, terminais ou automações;
  2. Chamar o harness oficial `agy` como **ferramenta ou subagente** a partir de outro orquestrador ou ferramenta local na máquina do usuário (como quadros de tarefas ou outros harnesses).
- **Condições e ressalva prática:** o binário deve permanecer sem modificações, rodando localmente na máquina do próprio titular da assinatura, sem extrair tokens OAuth, sem agir como proxy bruto e sem alternar/compartilhar contas. A documentação oficial também observa que cada chamada isolada `agy -p` começa com cache de prompt frio (consumindo mais cota) e que sistemas anti-abuso monitoram padrões semelhantes a proxy ou automação multi-conta.

---

### (c) Consultar limite de uso (`claude -p /usage`, `codex app-server`, `agy usage`)

#### Anthropic (`claude -p /usage`) — **Incerto** *(alto risco)*
- **Fontes:**
  - [Claude Code — Headless mode](https://code.claude.com/docs/en/headless) e [Legal and compliance](https://code.claude.com/docs/en/legal-and-compliance) *(verificados em 2026-12-10)*.
  - [Anthropic Consumer Terms of Service](https://anthropic.com/legal/consumer-terms) *(vigência: 2025-10-08; verificado em 2026-12-10)*.
- **O que o texto oficial diz:**
  - Não existe cláusula específica nos termos tratando de consulta local de cota via `/usage`.
  - Contudo, `/usage` é um comando slash interativo da interface de terminal (TUI); a documentação oficial de modo headless (`claude -p`) **não documenta nem garante** invocar `/usage` em modo `-p`.
  - Somado a isso, disparar `claude -p /usage` em segundo plano a cada 5 minutos a partir de um app distribuído ao público cai na mesma área restrita do item (b) (execução automatizada de terceiros sobre credenciais OAuth de consumidor) e na vedação geral de acesso/coleta automatizada dos *Consumer Terms*.
- **Conclusão:** marcado como **Incerto** por ausência de texto específico sobre leitura local de `/usage`, mas com **alto risco** técnico (quebra silenciosa em qualquer atualização) e de política/conta para um app público.

#### OpenAI (`codex app-server` → `account/rateLimits/read`) — **Incerto**
- **Fontes:**
  - [Codex app-server Documentation](https://platform.openai.com/docs/codex/app-server) e [OpenAI Codex Docs](https://developers.openai.com/codex) *(verificados em 2026-12-10)*.
  - [Repositório oficial `openai/codex` (`codex-rs/app-server`)](https://github.com/openai/codex) *(licença Apache-2.0; verificado em 2026-12-10)*.
  - [OpenAI Sign in with ChatGPT Terms](https://openai.com/policies/sign-in-with-chatgpt-terms/) *(vigência: 2026-11-04; verificado em 2026-12-10)*.
  - [OpenAI Terms of Use](https://openai.com/policies/terms-of-use/) *(vigência: 2026-01-01; verificado em 2026-12-10)*.
- **O que o texto oficial diz:**
  - O `codex app-server` é uma interface JSON-RPC oficial e open source (Apache-2.0) projetada para clientes ricos e integrações locais, e expõe formalmente o método `account/rateLimits/read` (que lê `usedPercent`, `windowDurationMins` e `resetsAt` sem gastar turnos de modelo).
  - Porém, partes do contrato do `app-server` (incluindo recursos de telemetria/limites em fluxos de terceiros) são marcadas como **experimentais / preview**, e a documentação de integração de terceiros com planos ChatGPT direciona para autenticação via **Sign in with ChatGPT** (com termos próprios).
- **Por que é incerto:** embora o método exista oficialmente no binário open source, não há declaração explícita autorizando polling contínuo em segundo plano por um app distribuído ao público sobre o login local da CLI sem passar por *Sign in with ChatGPT*, além do risco de mudança de contrato por ser experimental.

#### Google (`agy usage`) — **Permitido**
- **Fontes:**
  - [Google Antigravity Docs](https://antigravity.google/docs) *(verificado em 2026-12-10)*.
  - [Google Antigravity Additional Terms of Service](https://antigravity.google/terms) *(Seção 6 atualizada em nov/dez de 2026; verificado em 2026-12-10)*.
- **O que o texto oficial diz:** desde a v1.5.22+, a documentação oficial do Antigravity CLI disponibiliza `agy usage` diretamente pelo shell com saída estruturada (`agy usage --json` / `--output-format json`) especificamente para scripts e ferramentas consultarem os limites de 5 horas e semanal da conta de assinatura fora da TUI (observando que o comando não se aplica a `GEMINI_API_KEY`). Combinado à Seção 6 (permissão para acionar o binário oficial sem modificações por interfaces suportadas), o uso é claramente permitido, recomendando-se apenas frequência moderada de consulta.

---

### (d) Usar os nomes Claude, Codex e Gemini na interface

#### Anthropic ("Claude") — **Permitido** *(com restrições)*
- **Fontes:**
  - [Claude Code — Legal and compliance](https://code.claude.com/docs/en/legal-and-compliance) *(verificado em 2026-12-10)*.
  - [Anthropic Legal Center — Trademark Guidelines](https://anthropic.com/legal) *(verificado em 2026-12-10)*.
  - [Claude Platform — Agent SDK Branding](https://platform.claude.com) *(verificado em 2026-12-10)*.
- **O que o texto oficial diz:**
  - Em *Legal and compliance*: é permitido afirmar com precisão em **texto simples** (*plain text*) que seu produto roda o Claude Code; é proibido usar "Claude", "Claude Code" ou "Anthropic" (ou seus logos) como parte do nome do seu produto, recurso ou empresa, dentro do seu logo, ou de forma que sugira que a Anthropic construiu, endossa ou é parceira do produto.
  - Nas *Trademark Guidelines*: uso de logos e ativos de marca exige aprovação prévia (`marketing@anthropic.com`), não se pode alterar cores/fontes/proporções e não se deve adicionar símbolos `™` ou `®` às marcas da Anthropic.
  - Nas diretrizes do Agent SDK: em menus/seletores claramente rotulados como agentes/provedores, `"Claude"` é aceito em texto simples; são proibidos logos ou arte ASCII da marca Claude Code e imitação da interface oficial.

#### OpenAI ("Codex") — **Permitido** *(com restrições)*
- **Fontes:**
  - [OpenAI Brand Guidelines](https://openai.com/brand/) *(verificado em 2026-12-10)*.
  - [OpenAI Sign in with ChatGPT Terms](https://openai.com/policies/sign-in-with-chatgpt-terms/) *(vigência: 2026-11-04; verificado em 2026-12-10)*.
- **O que o texto oficial diz:** "OpenAI", "ChatGPT", "GPT", "Codex" e o logo *Blossom* são marcas exclusivas da OpenAI. Terceiros podem fazer referência verdadeira, precisa e não enganosa em texto para indicar compatibilidade ou integração com um serviço oficial da OpenAI, mas **não podem**: incorporar "Codex" (ou outros nomes de produtos/modelos) no título do app, nome de produto ou empresa; usar ou alterar o logo da OpenAI sem seguir as diretrizes/autorização; dar mais destaque à marca OpenAI do que à própria marca; ou insinuar endosso, patrocínio ou parceria.

#### Google ("Gemini") — **Permitido** *(com restrições)*
- **Fontes:**
  - [Google Brand Resource Center — Trademark List](https://about.google/brand-resource-center/trademark-list/) *(lista oficialmente `Gemini™ large language model & API`; verificado em 2026-12-10)*.
  - [Google Brand Resource Center — General Guidance](https://about.google/brand-resource-center/guidance/) *(verificado em 2026-12-10)*.
- **O que o texto oficial diz:** o Google permite uso referencial verdadeiro e preciso de suas marcas nominais em **texto simples** para indicar compatibilidade ou interação com produtos Google, desde que:
  1. Não incorpore "Gemini" no nome do aplicativo, marca, domínio ou slogan;
  2. Não utilize ícones, logos ou o motivo visual *sparkle*/gradiente do Gemini como elementos de marca do app;
  3. Não dê à marca Google destaque superior ao da marca própria (StarHub) nem sugira patrocínio, endosso ou afiliação;
  4. Inclua aviso de atribuição de marca (ex.: *"Gemini é uma marca da Google LLC"*).
- **Detalhe específico do StarHub:** como o StarHub chama a aba de "Gemini", mas executa o binário **Antigravity CLI (`agy`)** com `--model gemini-…`, convém deixar explícito em texto simples (Ajustes, tooltip e tela *Sobre*) que se trata do Antigravity CLI (`agy`) rodando modelos Gemini — evitando confusão com o Gemini CLI (`gemini`).

---

## O que muda no desenho do app (para distribuição pública)

Comparando as fontes oficiais com o desenho atual descrito em `docs/arquitetura.md` e `docs/padroes.md`, cinco pontos precisam mudar ou ser decididos antes de distribuir o StarHub ao público:

1. **Parar de remover `ANTHROPIC_API_KEY` à força ao abrir o `claude` (mudança obrigatória):**
   - Hoje, `docs/arquitetura.md` (§3) e `docs/padroes.md` (regra 1) removem `ANTHROPIC_API_KEY` e `ANTHROPIC_AUTH_TOKEN` do ambiente antes de iniciar o Claude Code.
   - No app público, isso **conflita diretamente** com a regra da Anthropic em `code.claude.com/docs/en/legal-and-compliance`: *"may not remove, disable, or restrict any built-in authentication methods (including signing in with a Claude account or a user's own API key)"*.
   - **Ajuste recomendado:** não bloquear nem apagar `ANTHROPIC_API_KEY` automaticamente no modo padrão do app público. Se o usuário quiser evitar cobrança acidental por API, oferecer uma **preferência opt-in do próprio usuário** (ex.: aviso visual quando uma chave de API estiver definida no ambiente + opção explícita do usuário para ignorar chaves de API na sessão).

2. **Desenho do gerente e roteamento da Fase 2 sem disparar `claude -p` na assinatura:**
   - O modo "maestro automático" que dispara `claude -p` em segundo plano sobre a assinatura do usuário **não deve ir para o app distribuído ao público** (proibido pela política da Anthropic para produtos de terceiros), e o disparo automático de `codex exec` sobre assinatura sem SIWC permanece **incerto**.
   - **Ajuste recomendado:**
     - No app público, o **gerente/roteador** deve atuar em modo **assistido no terminal embutido**: escolhe a IA segundo a tabela de roteamento, prepara o briefing/contexto e abre ou foca a aba do terminal interativo da CLI correspondente para o próprio usuário enviar/confirmar.
     - Se no futuro houver execução headless pelo próprio app distribuído: liberar nativamente apenas onde há permissão explícita (`agy -p`), exigir **chave de API do usuário** para `claude -p`, e só habilitar `codex exec` com assinatura se/quando adotar **Sign in with ChatGPT** (ou se a OpenAI publicar permissão expressa).

3. **Medidor de limite de uso no rodapé (`F1-21`):**
   - **`agy usage --json`:** pode continuar ativo no app público (interface oficial de shell), pausando o polling quando o app estiver sem foco ou ocioso para evitar excesso de requisições.
   - **`claude -p /usage`:** **remover do polling automático padrão do app público** (não documentado em `-p` e alto risco de política/bloqueio de conta). Substituir por orientação para o usuário rodar `/usage` dentro da própria sessão do Claude Code (ou exibir "ver `/usage` na sessão").
   - **`codex app-server` (`account/rateLimits/read`):** manter **desligado por padrão** (opt-in explícito em Ajustes, marcado como experimental e acionado preferencialmente sob demanda por clique em vez de polling automático a cada 5 min) até haver definição clara da OpenAI ou integração formal via *Sign in with ChatGPT*.

4. **Identidade visual, rótulos e tela *Sobre*:**
   - Manter **Claude**, **Codex** e **Gemini** estritamente em **texto simples** (sem importar logos das três empresas, sem o *sparkle* do Gemini, sem o *Blossom* da OpenAI, sem arte ASCII do Claude Code e sem símbolos `™`/`®` em "Claude").
   - Nunca usar os nomes das três empresas no nome do app, identificador de bundle ou nomes de funcionalidades próprias.
   - Incluir em **Sobre o StarHub** e no `README` um aviso claro de independência e atribuição: o StarHub é um projeto independente, não afiliado nem endossado por Anthropic, OpenAI ou Google; cada usuário instala e autentica as próprias CLIs com suas assinaturas; *Claude* é marca da Anthropic, *Codex* e *OpenAI* são marcas da OpenAI, e *Gemini* é marca da Google LLC; a aba *Gemini* abre o Antigravity CLI (`agy`) configurado para modelos Gemini.

5. **Garantias de empacotamento a preservar na distribuição:**
   - **Nunca embutir os binários** `claude`, `codex` ou `agy` no pacote `.app` do StarHub (o usuário instala pelos instaladores oficiais das empresas e o StarHub apenas localiza e abre o binário local sem modificá-lo).
   - **Nunca ler, copiar, armazenar nem encaminhar tokens OAuth**, cookies ou arquivos de credencial das CLIs, e manter a regra de zero proxy e zero servidor intermediário.
