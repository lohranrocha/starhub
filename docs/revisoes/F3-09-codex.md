# F3-09 · revisão antes de publicar (Codex, 2026-12-11)

## F3-09 · Revisão antes de publicar

1. **Fechar fase pode enviar um commit fora da revisão.** Se uma CLI commitar enquanto o envio da branch está em andamento, a tag pega o `HEAD` mais recente e pode publicar esse commit pelo próprio envio da tag. Fixe o SHA verificado, confirme o destino e envie apenas a referência autorizada. [PhaseCloser.swift:67](Sources/StarHubCore/PhaseCloser.swift:67)
2. **Falha no envio da tag deixa a fase registrada como fechada.** Se a conexão cair entre os dois envios, o diário já está no remoto. Tentar de novo duplica o registro. Envie branch e tag num push atômico e faça a tentativa seguinte reaproveitar o commit local. [PhaseCloser.swift:66](Sources/StarHubCore/PhaseCloser.swift:66)
3. **Colar uma tarefa pode enviá-la antes do Enter.** Clique em **Colar na sessão** enquanto o terminal estiver em login ou outro prompt sem suporte à colagem delimitada. O app injeta texto multilinha mesmo assim. Só cole quando a CLI estiver pronta para receber a tarefa. [AppModel.swift:268](Sources/StarHubUI/AppModel.swift:268)
4. **O app consulta contas de provedores desconectados.** Abra o app com Codex autenticado e sem conectá-lo no Hub. A detecção já roda `login status` e inicia `app-server` para ler a conta. Separe a detecção da instalação das consultas de conta, que devem depender da conexão. [AppModel.swift:95](Sources/StarHubUI/AppModel.swift:95) · [Providers.swift:188](Sources/StarHubCore/Providers.swift:188)
5. **Cancelar o login do Gemini pode conectá-lo.** Abra **Entrar na conta** e dispense a janela sem autenticar. O fechamento chama `finishLogin`, que aceita status desconhecido como suficiente. Separe cancelar de concluir e só confirme a conexão com evidência positiva de login. [ContentView.swift:33](Sources/StarHubUI/ContentView.swift:33) · [AppModel.swift:148](Sources/StarHubUI/AppModel.swift:148)
6. **A entrevista pode cair numa sessão de revisão.** Deixe uma segunda opinião aberta e comece o plano com o mesmo provedor. O roteiro é colado na sessão de leitura, embora a entrevista precise gravar três arquivos. Registre o modo da sessão e exija uma sessão de trabalho para a entrevista. [AppModel.swift:271](Sources/StarHubUI/AppModel.swift:271) · [AppModel.swift:289](Sources/StarHubUI/AppModel.swift:289)
7. **Primeiros passos pode indicar GitHub pronto com o Git sem credencial.** Use uma conta autenticada no `gh`, sem credencial para um remoto HTTPS privado. A tela diz **Conectado**, mas **Salvar sessão** falha. Mostre separadamente o login do `gh` e a configuração de autenticação do Git. [Setup.swift:77](Sources/StarHubCore/Setup.swift:77)
8. **Uma tag importada pode derrubar o app ao abrir Fechar fase.** Num projeto com uma tag `fase-` cujo número seja `Int.max`, a sugestão soma 1 e estoura. Trate o limite e deixe o usuário informar o nome da versão. [PhaseCloser.swift:35](Sources/StarHubCore/PhaseCloser.swift:35)

## O que impede publicar o código

- **Eu manteria o repositório atual privado até aprovar o que vai a público.** O histórico inclui o nome e o identificador GitHub do autor, além de registros internos sobre cotas, caminhos locais e um repositório de teste. Uma opção é publicar uma cópia limpa, com os arquivos aprovados, preservando o histórico privado. [backlog.md:34](hub/backlog.md:34) · [decisoes.md:65](hub/decisoes.md:65) · [decisoes.md:182](hub/decisoes.md:182)
- **Se a intenção é liberar o código para reutilização**, falta escolher e incluir a licença do Akale Hub. O instalador já inclui a licença do SwiftTerm. [montar-app.sh:20](scripts/montar-app.sh:20)

A busca por padrões de credenciais nos 553 blobs alcançáveis pelas referências locais não encontrou segredo confirmado. A revisão foi estática e incluiu a checagem de sintaxe dos scripts, sem alterações, execução da suíte ou abertura das CLIs.
## Resposta do Claude

Os 8 pontos foram corrigidos, e mais um achado pela repetição dos testes (consulta de limite descartada quando outra estava em andamento; 5 falhas em 15 rodadas). Sobre publicar: o repositório atual continua privado; o público será uma cópia limpa, a definir.
