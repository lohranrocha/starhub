# Diário de decisões do StarHub

Entradas novas sempre no topo.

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
