# Diagnóstico de inicialização para Windows x64

Esta versão de teste é baseada no ResortRecomp 1.2.0 de Lane Carle (crazyman12). A causa do travamento no PC com Ryzen 5 5600GT e Radeon RX 7600 ainda está em investigação. O pacote não contém o jogo.

## Primeiro teste, sem disco ou save

1. Extraia todo o ZIP em uma pasta nova, curta e gravável, como `C:\RR-Teste`. Não misture com uma instalação antiga nem execute dentro do ZIP. Reserve cerca de 8 GB para o teste completo.
2. Execute **Diagnostico.cmd**. Não precisa de administrador. Deixe os testes terminarem. Até seis janelas podem abrir e fechar sozinhas. Uma tela sem conteúdo é esperada neste teste. Cada processo tenta 120 quadros. Após 60 segundos o script encerra apenas o teste que parou de responder.
3. O primeiro processo mantém o inventário de hardware original da Aurora. Os demais pulam essa consulta e pedem, na ordem, seleção automática, Direct3D 12, Vulkan, Direct3D 11 e seleção automática com preferência de economia de energia. O driver pode escolher outra placa ou outra API. O log registra a escolha efetiva.
4. Se aparecer uma mensagem sobre DLL ausente, anote o nome exato. Para `VCRUNTIME140` ou `MSVCP140`, verifique o Microsoft Visual C++ Redistributable x64. Para SDL3, Dawn ou outra DLL do pacote, confira a extração. Guarde o primeiro ZIP de relatórios antes de repetir o teste.

## Teste com sua cópia

1. Na nova pasta, abra **Launcher.exe**. Use a sua própria imagem americana RZTE01, primeira revisão, e o DolphinTool da sua instalação do Dolphin. Use **Set up the game** e aguarde **Ready to play**. A versão do diagnóstico força uma compilação local nova. Mantenha o save novo na pasta de teste. Não importe nem aponte para o save original.
2. Aperte **Play** no modo local, mantendo o launcher aberto. Abrir o executável do jogo diretamente, sem argumentos, usa o modo de desenvolvimento sem janela.
3. Se a janela não aparecer após 60 segundos, deixe o jogo como está e execute **Coletar.cmd**. Caso esteja respondendo, feche normalmente. Evite interromper uma gravação. Se o jogo abrir, confira o menu, jogue um esporte, feche normalmente e abra pelo **Play** mais duas vezes. Registre o resultado de cada etapa.
4. Execute **Coletar.cmd** depois de cada tentativa importante, antes de iniciar a próxima. O arquivo `run-window.txt` é recriado a cada partida. O arquivo `Relatorios-*.zip` mais recente fica ao lado do launcher. O script não envia nada pela internet.

## O que compartilhar

Envie o ZIP de relatórios nesta conversa, informando em qual etapa parou, se a janela apareceu e qual foi a última mensagem. Revise e oculte nomes e caminhos pessoais. Se o preparo ou a compilação falhar, envie também as últimas 50 linhas de `build-log.txt` após revisão. Não envie disco, arquivos extraídos, código gerado, saves, executáveis ou dumps.

Caso o coletor não funcione, copie de `analysis\native\` os arquivos disponíveis entre `probe.log`, `launcher.log`, `startup.log`, `run-window.txt` e `run-window-frames.txt`. Se faltar `startup.log`, procure também `%TEMP%\ResortRecomp-startup.log`. Relate arquivos ausentes. Um erro do carregador do Windows pode ocorrer antes de o programa conseguir registrar sua entrada.
