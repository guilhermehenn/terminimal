# Terminimal · Como desinstalar

O desinstalar.bat tira do computador o que o Terminimal colocou e deixa o Terminal com a aparência que o Windows entrega. Antes de apagar qualquer coisa, ele guarda uma cópia num arquivo ZIP. Leva de 3 a 10 minutos.

## O que sai e o que fica

No começo, o desinstalador pergunta se você quer remover **Tudo** ou **Só a configuração**.

| Item | Tudo | Só a configuração |
| --- | --- | --- |
| Aparência, fonte e atalhos do Terminal | sai: volta ao padrão do Windows | sai: volta ao padrão do Windows |
| Perfil do PowerShell: linha de comando, comandos e cartão de boas-vindas | sai | sai |
| Pasta de configuração (.config\terminal, na sua pasta de usuário) | sai | sai |
| Backup automático semanal | sai | sai |
| Opções do delta no Git | saem | saem |
| PowerShell 7, Oh My Posh, zoxide, fzf, bat, ripgrep, fd, eza, delta, lazygit, jq e fastfetch | saem os que o Terminimal instalou | ficam |
| Git e GitHub CLI | saem, se o Terminimal instalou e você confirmar | ficam |
| Fonte GeistMono Nerd Font | sai | fica |
| Módulos Terminal-Icons, PSFzf e CompletionPredictor | saem | ficam |
| Windows Terminal, o programa | fica: faz parte do Windows 11 | fica |
| Backups em Documentos\Backups\Terminal | ficam | ficam |

O que você já tinha antes do Terminimal fica: seus programas continuam instalados, e o seu perfil do PowerShell volta para o lugar. Se a primeira instalação foi com a versão 1.1.0 ou anterior, não há registro dos programas: confira a lista antes de confirmar.

## Antes de começar

- Tenha a pasta do Terminimal, a mesma usada na instalação. Se ela foi apagada, baixe o **terminimal.zip** e extraia de novo, como no Passo 1 do guia **Como instalar**.
- Salve o que estiver aberto: no fim, você reinicia o computador.
- Feche todas as janelas do Terminal e do PowerShell.
- Deixe a internet ligada: o Windows usa o winget para tirar os programas.

## Passo a passo

1. Na pasta do Terminimal, dê dois cliques em **desinstalar.bat**. Abra sempre pelo Explorador de Arquivos, não por uma aba do PowerShell: o PowerShell 7 é um dos programas que saem.
2. Se o Windows mostrar um aviso de segurança, faça como na instalação: **Mais informações** e **Executar assim mesmo**, ou **Executar**.
3. Na pergunta **O que você quer remover?**, digite **1** (Tudo) ou **2** (Configuração) e aperte **Enter**.
4. Confira a lista **O que vai acontecer**.
5. Se aparecer **Remover também: Git e GitHub CLI?**, aperte **Enter** para manter os dois. Outros programas podem usar o Git. Para remover, digite **s** e aperte **Enter**.
6. Em **Começar?**, aperte **Enter**.
7. Clique em **Sim** sempre que o Windows perguntar se o aplicativo pode fazer alterações.
8. No fim aparece uma caixa com o resultado:
    - verde, **Terminimal removido**: deu tudo certo;
    - amarela, **Removido, com avisos**: leia os avisos acima da caixa. Cada um diz o que fazer.
9. Aperte qualquer tecla para fechar a janela e **reinicie o computador**. A fonte e os arquivos que estavam em uso saem nessa hora.

## Conferir que saiu tudo

1. Abra o Terminal pelo menu **Iniciar**. Ele abre com a aparência padrão do Windows: fundo preto, sem cartão de boas-vindas, com a linha de comando **PS C:\Users\seu-nome>**.
2. Abra **Configurações › Aplicativos › Aplicativos instalados** e procure **PowerShell 7** e **Oh My Posh**. Se você escolheu **Tudo**, eles não aparecem mais (a não ser que já existissem antes do Terminimal).
3. Dê dois cliques em **desinstalar.bat** de novo. Ele deve mostrar a caixa **Nada para remover**.

## Se algo der errado

| O que aparece | O que fazer |
| --- | --- |
| Um aviso amarelo diz que um programa não foi removido | Abra **Configurações › Aplicativos › Aplicativos instalados**, procure o programa, clique nos três pontos e em **Desinstalar**. |
| A janela fechou sozinha no fim | O desinstalar.bat foi aberto por uma aba do PowerShell 7, que saiu junto. O resto já estava feito. Confira com a seção **Conferir que saiu tudo**. O registro fica na pasta **scripts\logs**. |
| A pasta scripts não está ao lado deste arquivo | Extraia o ZIP inteiro e rode o desinstalar.bat de dentro da pasta extraída. |
| A GeistMono continua na lista de fontes | Reinicie o computador. Se continuar, abra **Configurações › Personalização › Fontes**, procure **GeistMono** e clique em **Desinstalar**. |
| Quer algo de volta | A cópia fica em **Documentos\Backups\Terminal**, num ZIP que começa com **antes-de-desinstalar**. Dentro dele, o arquivo **LEIA-ME.txt** diz de onde veio cada arquivo. |
| Quer instalar de novo | Reinicie o computador, se ainda não reiniciou, e siga o guia **Como instalar**. |

## Remover à mão, se o desinstalador não abrir

Use estes passos só se o desinstalar.bat não abrir de jeito nenhum. Faça na ordem, com o Terminal fechado.

1. **Programas.** Abra o menu **Iniciar**, digite **PowerShell** e abra o **Windows PowerShell**. Copie o bloco abaixo, cole na janela e aperte **Enter**. Clique em **Sim** nos avisos do Windows. Se você usa o Git para outras coisas, apague as duas últimas linhas antes de colar.

    ```
    winget uninstall --id JanDeDobbeleer.OhMyPosh --exact
    winget uninstall --id ajeetdsouza.zoxide --exact
    winget uninstall --id junegunn.fzf --exact
    winget uninstall --id sharkdp.bat --exact
    winget uninstall --id BurntSushi.ripgrep.MSVC --exact
    winget uninstall --id sharkdp.fd --exact
    winget uninstall --id eza-community.eza --exact
    winget uninstall --id dandavison.delta --exact
    winget uninstall --id JesseDuffield.lazygit --exact
    winget uninstall --id jqlang.jq --exact
    winget uninstall --id Fastfetch-cli.Fastfetch --exact
    winget uninstall --id Microsoft.PowerShell --exact
    winget uninstall --id GitHub.cli --exact
    winget uninstall --id Git.Git --exact
    ```

    Se o PowerShell 7 continuar em **Aplicativos instalados**, desinstale por lá.
2. **Aparência do Terminal.** Aperte **Windows + R**, cole `%LOCALAPPDATA%\Packages\Microsoft.WindowsTerminal_8wekyb3d8bbwe\LocalState` e aperte **Enter**. Apague o arquivo **settings.json**. O Terminal cria um novo, padrão, na próxima vez que abrir.
3. **Configuração.** Aperte **Windows + R**, cole `%USERPROFILE%\.config` e aperte **Enter**. Apague a pasta **terminal**.
4. **Perfil e módulos do PowerShell.** Abra a pasta **Documentos** e entre na pasta **PowerShell**. Apague o arquivo **Microsoft.PowerShell_profile.ps1**, se você não escreveu nada seu nele. Dentro da pasta **Modules**, apague as pastas **Terminal-Icons**, **PSFzf** e **CompletionPredictor**. Se existir a pasta **Documentos\WindowsPowerShell**, faça o mesmo nela.
5. **Backup automático.** Abra o menu **Iniciar**, digite **Agendador de Tarefas** e abra. Em **Biblioteca do Agendador de Tarefas**, clique com o botão direito em **Backup do Terminal** e escolha **Excluir**.
6. **Fonte.** Abra **Configurações › Personalização › Fontes**, procure **GeistMono**, clique em cada resultado e em **Desinstalar**.
7. **Dados.** Aperte **Windows + R**, cole `%LOCALAPPDATA%` e aperte **Enter**. Apague as pastas **Terminimal**, **oh-my-posh** e **zoxide**, se existirem.
8. **Git.** Se o Git ficou instalado, abra o **Windows PowerShell**, cole o bloco abaixo e aperte **Enter**:

    ```
    git config --global --unset core.pager
    git config --global --unset interactive.diffFilter
    git config --global --unset delta.navigate
    git config --global --unset delta.line-numbers
    git config --global --unset delta.syntax-theme
    git config --global --unset merge.conflictStyle
    ```

9. Reinicie o computador.
