# F1-23 · vulnerabilidades e lacunas de teste (Codex, 2026-12-10)

## F1-23 · Vulnerabilidades

1. **O push pode enviar código a um destino que a prévia não mostra.** Com várias URLs de push, a tela mostra só a primeira e o Git envia a todas. Fixe a URL e a referência aprovadas e peça nova confirmação se o destino mudar. [SessionSaver.swift:128](Sources/StarHubCore/SessionSaver.swift:128)
2. **A checagem de segredos pode examinar outro histórico.** Se o upstream local representar um destino diferente do push, a checagem pode excluir commits que o destino real ainda vai receber. Se `HEAD` mudar durante a operação, a checagem também pode ler um commit diferente do que será enviado. Inspecione o SHA exato contra a referência do destino efetivo e verifique os blobs novos. [SessionSaver.swift:136](Sources/StarHubCore/SessionSaver.swift:136) · [SessionSaver.swift:215](Sources/StarHubCore/SessionSaver.swift:215)
3. **A prévia do Git confia na configuração local do repositório.** Ao selecionar uma pasta importada com metadados Git de terceiros, o `status` automático pode executar um auxiliar configurado ali com os privilégios do app. Isole os comandos Git de projetos importados até haver confiança explícita na configuração. [AppModel.swift:297](Sources/StarHubUI/AppModel.swift:297) · [SessionSaver.swift:87](Sources/StarHubCore/SessionSaver.swift:87)
4. **Salvar contexto pode gravar fora do projeto.** Se `hub/` virar um link externo entre a validação e a escrita, a gravação usa o caminho já redirecionado. Abra o diretório de forma segura e faça a escrita e a substituição atômica relativas ao descritor validado. [ProjectContext.swift:35](Sources/StarHubCore/ProjectContext.swift:35) · [ProjectContext.swift:56](Sources/StarHubCore/ProjectContext.swift:56)
5. **Uma recusa pode apagar a seleção já preparada para commit.** Se um arquivo de risco aparecer entre a prévia e a preparação do commit, o `reset` limpa todo o índice. Quem preparou só partes de um arquivo perde essa seleção. Use um índice temporário e preserve o índice do usuário em caso de recusa. [SessionSaver.swift:196](Sources/StarHubCore/SessionSaver.swift:196)
6. **Aplicar um modelo pode apagar regras do `.gitignore`.** Se o arquivo existente passar de 2 MB ou estiver em outra codificação, a leitura vira texto vazio e o modelo substitui as regras locais, inclusive as que protegem segredos. Valide a leitura antes de criar o remoto e aborte se o arquivo existente não puder ser preservado. [GitHub.swift:120](Sources/StarHubCore/GitHub.swift:120) · [GitHub.swift:147](Sources/StarHubCore/GitHub.swift:147)

## Oito lacunas de teste

- Fluxo da janela **Salvar sessão**, da confirmação até o resultado do push.
- Confirmação obrigatória de visibilidade pública no formulário.
- Carregamento do catálogo de contas, organizações, licenças e modelos do GitHub.
- `⌘Q` pelo AppKit com push em andamento e opção de cancelar a saída.
- Fechar e reabrir a janela preservando o terminal, o processo e seu conteúdo.
- Retomar a última conversa de ponta a ponta nas três CLIs.
- Trocar a pasta raiz pelos Ajustes, reabrir o app e restaurar a padrão.
- Entrega e limitação de notificações do terminal no macOS.

Revisei o código e os testes presentes no workspace. Nenhum arquivo foi alterado e a suíte ficou sem execução, conforme o briefing.

## Resposta do Claude

1, 2, 5 e 6 corrigidos, com teste. 3: o monitor de arquivos do git é desligado; filtros configurados no repositório continuam como risco. 4: aceito como risco, porque exige uma IA que já tem a pasta agir no instante da gravação. Ver `docs/testes.md`.
