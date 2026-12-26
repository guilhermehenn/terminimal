# Terminimal · Como instalar

O Terminimal deixa o Terminal do Windows 11 pronto para trabalhar: visual escuro, fonte com ícones, linha de comando com informações úteis e atalhos. A instalação é quase toda automática e leva de 10 a 20 minutos.

## Antes de começar

- Um computador com Windows 11. No Windows 10 atualizado também funciona, com um aviso no começo.
- Internet ligada durante toda a instalação.
- Cerca de 1 GB livre no disco.
- Sua conta de todo dia no Windows. Não precisa ser administrador: quando o Windows pedir permissão, é só clicar em **Sim**.
- Se o computador for da empresa, confira antes com o suporte de TI. Alguns computadores bloqueiam a instalação de programas.

## Passo 1 · Baixar e extrair

1. Baixe o arquivo **terminimal.zip**: na página do projeto, [github.com/guilhermehenn/terminimal](https://github.com/guilhermehenn/terminimal), clique em **Download Terminimal**. Ele vai para a pasta **Downloads**.
2. Clique com o botão direito no arquivo e escolha **Propriedades**. Na parte de baixo da aba **Geral**, se aparecer **Desbloquear**, marque a caixa e clique em **OK**. Isso evita avisos de segurança nos próximos passos.
3. Clique de novo com o botão direito no arquivo e escolha **Extrair Tudo**. Na janela que abrir, clique em **Extrair**.
4. Abre uma pasta chamada **terminimal** e, dentro dela, outra pasta **terminimal**. Entre nela: lá estão os arquivos **instalar.bat**, **desinstalar.bat** e **verificar.bat**, os guias em PDF e as pastas **scripts** e **config**.

Guarde essa pasta, por exemplo em **Documentos**. Ela é usada de novo se um dia você quiser desinstalar. Não rode o instalador de dentro do ZIP: ele precisa da pasta extraída.

## Passo 2 · Rodar o instalador

1. Feche o Terminal, se estiver aberto.
2. Na pasta **terminimal**, dê dois cliques em **instalar.bat**.
3. Se o Windows mostrar um aviso de segurança:
    - **O Windows protegeu o computador**: clique em **Mais informações** e depois em **Executar assim mesmo**.
    - **Abrir Arquivo - Aviso de Segurança**: clique em **Executar**.
4. Abre uma janela escura com a pergunta **O que você quer fazer?**. Digite **1** (Completa) e aperte **Enter**.
5. Aparece a lista **O que vai acontecer** e, depois, algumas perguntas. Para aceitar a resposta sugerida, aperte **Enter** em cada uma:
    - Configurar o Git para mostrar diffs e conflitos com o delta?
    - Ativar o backup automático toda segunda às 9h?
    - Abrir o Terminal configurado no fim?
    - Começar?
6. O instalador trabalha sozinho, em etapas numeradas (por exemplo, **3/9**), com uma barra de progresso à direita. Não feche a janela.
7. Enquanto instala os programas, o Windows pode perguntar duas ou três vezes **Deseja permitir que este aplicativo faça alterações no seu dispositivo?**. Clique em **Sim** em todas.
8. No fim aparece uma caixa com o resultado:
    - verde, **Terminal pronto**: deu tudo certo;
    - amarela, **Pronto, com avisos**: leia os avisos logo acima da caixa. Cada um diz o que fazer.
9. Aperte qualquer tecla para fechar a janela.

Nem sempre aparecem todas as perguntas: o instalador só pergunta sobre o que ainda falta no computador.

## Passo 3 · Abrir o Terminal

1. Feche todas as janelas do Terminal, inclusive a que o instalador abriu no fim.
2. Abra o menu **Iniciar**, digite **Terminal** e aperte **Enter**.
3. O Terminal abre com fundo grafite, barra de rolagem à direita, um cartão de boas-vindas com seu nome, a versão do Windows e a data, e a linha de comando com a pasta atual e a hora à direita.

Se aparecerem quadradinhos ou pontos de interrogação no lugar dos ícones, reinicie o computador. A fonte nova só fica completa depois disso.

## Passo 4 · Conferir (opcional)

1. Na pasta **terminimal**, dê dois cliques em **verificar.bat**.
2. Em **Começar?**, aperte **Enter**.
3. Espere cerca de 30 segundos. A verificação não muda nada no computador: só confere.
4. No fim deve aparecer a caixa verde **Tudo certo**. Se aparecer **Há falhas**, cada linha marcada com ✗ diz o que fazer. O relatório completo fica na pasta **relatorios**.

## Se algo der errado

| O que aparece | O que fazer |
| --- | --- |
| A pasta scripts não está ao lado deste arquivo | O instalar.bat foi aberto de dentro do ZIP. Volte ao Passo 1 e extraia o ZIP. |
| O Windows protegeu o computador | Clique em **Mais informações** e em **Executar assim mesmo**. Para não ver mais o aviso, faça o item 2 do Passo 1 e extraia de novo. |
| Parte deste aplicativo foi bloqueada (Controle Inteligente de Aplicativos) | Apague a pasta extraída, faça o item 2 do Passo 1 (Desbloquear) e extraia de novo. |
| O PowerShell está em modo restrito (AppLocker ou WDAC) | O computador é gerenciado por uma empresa. Peça ao suporte de TI para liberar o Terminimal. |
| **O antivírus bloqueou…** ou **…malicious content** | É um alarme falso. Não desligue o antivírus: siga o [guia do antivírus](https://github.com/guilhermehenn/terminimal/blob/main/docs/antivirus.md). Num computador da empresa, mande esse link ao suporte de TI. |
| Caixa amarela **Pronto, com avisos** | Leia os avisos acima da caixa e faça o que eles pedem. Depois, rode o instalar.bat de novo: ele só faz o que falta. |
| O winget não está disponível | Abra a **Microsoft Store**, procure **Instalador de Aplicativo** e clique em **Atualizar**. Depois, rode o instalar.bat de novo. |
| Sem internet | Confira a conexão e rode o instalar.bat de novo. |
| Quadradinhos no lugar dos ícones | Reinicie o computador. |
| O Terminal abre com a aparência antiga | Feche todas as janelas do Terminal, inclusive as minimizadas, e abra de novo. |
| Quer voltar atrás | Siga o guia **Como desinstalar**. |

Para pedir ajuda, envie o arquivo mais recente da pasta **scripts\logs**, dentro da pasta do Terminimal. Ele registra cada passo da instalação. Problemas também podem ser relatados em [github.com/guilhermehenn/terminimal/issues](https://github.com/guilhermehenn/terminimal/issues).
