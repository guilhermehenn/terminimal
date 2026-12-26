<p align="center">
  <img src="docs/marca/faixa-readme.png" alt="terminimal: o símbolo amarelo e o nome em fonte de terminal, sobre fundo grafite" width="100%">
</p>

[![CI](https://github.com/guilhermehenn/terminimal/actions/workflows/ci.yml/badge.svg)](https://github.com/guilhermehenn/terminimal/actions/workflows/ci.yml)
[![Versão](https://img.shields.io/github/v/release/guilhermehenn/terminimal?label=vers%C3%A3o&color=FFD60A)](https://github.com/guilhermehenn/terminimal/releases/latest)
[![Windows 11](https://img.shields.io/badge/Windows-11-0078D4)](#requisitos)
[![PowerShell 5.1 e 7](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE)](#requisitos)
[![Licença MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-1C1C1E)](LICENSE)

# Terminimal: o terminal do Windows 11 pronto em um clique

[English](README.md) · **Português**

O **Terminimal** deixa o terminal do Windows 11 pronto em um clique: Windows Terminal com o
esquema **Grafite**, PowerShell 7 com prompt do Oh My Posh, fonte GeistMono Nerd Font, sugestões
de comando, atalhos, ferramentas de linha de comando e backup automático da configuração.

O instalador mostra o que vai fazer, faz as perguntas todas no começo e depois roda sozinho.
Antes de mudar qualquer arquivo, ele guarda uma cópia; se algo não ficar como você quer,
`instalar.bat -Modo desfazer` volta tudo. Para tirar tudo do computador, há o `desinstalar.bat`.

[**Baixar o Terminimal**](https://github.com/guilhermehenn/terminimal/releases/latest/download/terminimal.zip) · [Todas as versões](https://github.com/guilhermehenn/terminimal/releases) · [O que mudou](CHANGELOG.md)

> [!IMPORTANT]
> Os scripts não são assinados, e o Windows pode avisar na primeira vez. Antes de extrair,
> clique com o botão direito no `terminimal.zip` › **Propriedades** › marque **Desbloquear** ›
> **OK**. Para conferir o download, compare o SHA-256 (`(Get-FileHash terminimal.zip).Hash`)
> com o `SHA256SUMS.txt` da página da versão.

<p align="center">
  <img src="docs/marca/tela.png" alt="Windows Terminal configurado pelo Terminimal: cartão de boas-vindas, teste de porta, lista de arquivos com ícones e situação no Git, prompt com o nome da branch, sugestões do histórico e barra de rolagem" width="820">
  <br><sub>Ilustração com dados de exemplo.</sub>
</p>

## Como usar

1. Baixe o **[`terminimal.zip`](https://github.com/guilhermehenn/terminimal/releases/latest/download/terminimal.zip)**,
   desbloqueie (veja acima) e extraia: botão direito › **Extrair Tudo** › **Extrair**.
2. Na pasta `terminimal`, dê dois cliques em **`instalar.bat`**.
3. Escolha **Completa** (o padrão), responda às perguntas e confirme.
4. No fim, feche todas as janelas do Terminal e abra de novo.

O passo a passo para quem nunca usou um terminal está em [Como instalar](docs/como-instalar.md)
e [Como desinstalar](docs/como-desinstalar.md). No ZIP, os dois guias vão em PDF.

Alguns programas pedem a confirmação do Windows durante a instalação: clique em **Sim**.
O que depender de você (por exemplo, seu nome e e-mail no Git) aparece no fim, com o comando
para resolver.

## O que você ganha

Os comandos funcionam nas abas do PowerShell 7. `z`, `lg`, `ll`, `la` e `lt` dependem das ferramentas deles, que o modo
Completa instala (o `z` vem também no `essencial`).

| Comando | O que faz |
|---|---|
| `z <parte do nome>`, `zi` | Vai para uma pasta que você já usou, ou mostra uma lista para escolher. |
| `..`, `...`, `mkcd <pasta>` | Sobe uma ou duas pastas; cria uma pasta e entra nela. |
| `ll`, `la`, `lt` | Lista os arquivos com ícones e a situação no Git; com os ocultos; em árvore. |
| `g`, `lg` | `git` e `lazygit`. |
| `segue <arquivo>` | Acompanha um log e colore os erros e os avisos. |
| `hist <texto>` | Procura no histórico inteiro de comandos. |
| `testa <servidor> <porta>`, `portas`, `ip`, `dns <nome>` | Testa uma porta, lista as portas abertas nesta máquina, mostra os endereços dela, resolve um nome. |
| `jsonclip` | Formata o JSON que está na área de transferência. |
| `b64`, `deb64`, `epoch`, `uuid` | Codifica e decodifica Base64, converte um horário Unix em data, cria um UUID. |
| `which <comando>`, `config`, `backup-terminal` | Mostra de onde vem um comando, abre a pasta da configuração, faz um backup na hora. |

| Atalho | O que faz |
|---|---|
| `Ctrl+Shift+Z` | Amplia o painel atual e volta ao normal. |
| `Ctrl+↑`, `Ctrl+↓` | Vai para o comando anterior ou o próximo na tela. |
| `Ctrl+Shift+S` | Salva o texto da tela num arquivo. |
| `Alt+Shift++`, `Alt+Shift+-` | Divide o painel para a direita ou para baixo. |
| `Ctrl+Shift+L` | Abre uma aba com os painéis já divididos. |
| `Ctrl+T`, `Ctrl+R` | Procura arquivos, ou o histórico de comandos, com o fzf. |
| `Tab`, `↑`, `↓` | Abre o menu de opções; procura no histórico o que você já digitou. |

## Modos

| Modo | O que faz |
|---|---|
| `completa` | Instala o que faltar, configura e confere. **Recomendado.** |
| `essencial` | O mesmo, sem as ferramentas extras (bat, ripgrep, fd, eza, delta, lazygit, jq, fastfetch, GitHub CLI). |
| `config` | Configuração: só aplica tema, perfil e Terminal. Não instala programas. |
| `diagnostico` | Só confere o que há e o que falta. Não muda nada. |
| `desfazer` | Volta o Terminal, o perfil e os arquivos para antes da instalação. Os programas ficam. |

Sem `-Modo`, o instalador mostra um menu.

## Opções

```
instalar.bat [-Modo <modo>] [-Sim] [-Detalhes] [-SemCor] [-SemGit]
             [-SemBackupAutomatico] [-Nome <nome>] [-Ajuda]
```

| Opção | Para quê |
|---|---|
| `-Sim` | Responde "sim" a tudo e não mostra o menu (usa o modo Completa). |
| `-Detalhes` | Mostra a saída completa dos comandos (ela sempre vai para o log). |
| `-SemCor` | Sem cores. A variável `NO_COLOR` faz o mesmo. |
| `-SemGit` | Não mexe na configuração do Git. |
| `-SemBackupAutomatico` | Não cria a tarefa de backup semanal. |
| `-Nome <nome>` | Nome no cartão de boas-vindas (padrão: seu usuário do Windows). |
| `-Ajuda` | Mostra a ajuda. |

Códigos de saída: `0` deu certo, `1` não deu certo, `2` opção desconhecida.

## O que muda no computador

| O quê | Onde |
|---|---|
| Programas | Windows Terminal, PowerShell 7, Oh My Posh, Git, zoxide, fzf e, no modo Completa, as ferramentas extras. Tudo pelo `winget`. |
| Fonte | GeistMono Nerd Font, só para o seu usuário. |
| Módulos do PowerShell 7 | Terminal-Icons, PSFzf e CompletionPredictor, só para o seu usuário. |
| Configuração | `%USERPROFILE%\.config\terminal\` (perfil em partes, tema do prompt, backup). Ajustes só seus vão em `local.ps1`, na mesma pasta; o instalador não sobrescreve esse arquivo. |
| Perfil do PowerShell 7 | O `$PROFILE` ganha uma linha que carrega o `perfil.ps1`. Se já havia algo nele, isso fica guardado em `perfil-anterior.ps1`. |
| Windows Terminal | O `settings.json` recebe o esquema, o tema, a fonte, a barra de rolagem sempre visível, os perfis e os atalhos. O Terminal abre sempre do zero, como no padrão do Windows, e o conteúdo de abas antigas guardado no disco é apagado. Seus outros perfis, esquemas e atalhos ficam; só sai o atalho que usava a mesma tecla de um dos novos. |
| Git (se você aceitar) | Diffs e conflitos de merge com o `delta`, nas cores do Terminal. Os conflitos mostram também a versão original (`zdiff3`), no Git 2.35 ou mais novo. |
| Backup automático (se você aceitar) | Tarefa agendada "Backup do Terminal", toda segunda às 9h, com um ZIP em `Documentos\Backups\Terminal` (guarda os 10 mais recentes). |
| Pastas | `%USERPROFILE%\Projetos` e `%USERPROFILE%\Trabalho`, usadas pelos perfis de mesmo nome. Se você trocar a pasta de um perfil, a sua fica. |

O que o instalador **não** faz: não pede senha, não guarda dados pessoais nem tokens, não muda
a política de execução sem perguntar (e só para o seu usuário), não liga o `sudo` do Windows
(ele explica onde ligar) e não instala nada fora do `winget`, da PowerShell Gallery e do
repositório oficial do Nerd Fonts.

Os backups de cada instalação ficam em `%LOCALAPPDATA%\Terminimal\backups\`. Tudo o que está
nesta tabela sai com o `desinstalar.bat`.

A fonte só vem do Nerd Fonts quando o Oh My Posh não consegue instalá-la, numa versão fixa e com o
SHA-256 conferido. Os comandos do instalador rodam com a permissão do seu usuário: quando um
programa precisa de administrador, quem pede é o próprio Windows.

## Se algo der errado

| Sintoma | O que fazer |
|---|---|
| "A pasta scripts não está ao lado deste arquivo" | Extraia o ZIP inteiro e rode o `instalar.bat` de dentro da pasta extraída. |
| O Windows avisa que o arquivo veio da internet | É o aviso padrão para arquivos baixados. Clique em **Executar**. Para não ver o aviso, antes de extrair clique com o botão direito no ZIP › Propriedades › **Desbloquear**. |
| O winget não foi encontrado | Instale o **Instalador de Aplicativo** pela Microsoft Store e rode de novo. |
| Um programa não instalou | O instalador mostra o motivo e o que fazer. Rode de novo depois: o que já está pronto é mantido. |
| Ícones aparecem como quadrados | Reinicie o computador. Se os quadrados continuarem, rode o modo Completa de novo. |
| O prompt não mudou | Confira se a aba é do **PowerShell 7** (não do Windows PowerShell 5.1). Rode `instalar.bat -Modo diagnostico`. |
| "running scripts is disabled" | A política de execução bloqueia o perfil. Rode o instalador de novo e aceite liberar os scripts locais. |
| "This script contains malicious content" ou "O antivírus bloqueou…" | É um alarme falso do antivírus. Não o desligue: siga o [guia do antivírus](docs/antivirus.md), que tem o que mandar ao TI. |
| Quero voltar como estava | `instalar.bat -Modo desfazer` |
| Quero tirar tudo do computador | `desinstalar.bat` (veja abaixo) |

Cada execução grava um log em `scripts\logs\`. Ele mostra cada comando e a saída completa. O nome da
sua conta aparece nos caminhos: confira antes de publicar um log.

## Desinstalar

Dê dois cliques em **`desinstalar.bat`** e escolha o que remover. Antes de apagar qualquer coisa,
ele guarda uma cópia do que vai sair num ZIP em `Documentos\Backups\Terminal`
(`antes-de-desinstalar_<data>.zip`, com um `LEIA-ME.txt` que diz de onde veio cada arquivo).

| Modo | O que sai |
|---|---|
| `tudo` | A configuração (abaixo), os programas que o Terminimal instalou, a fonte e os módulos. O Git e o GitHub CLI saem só se você confirmar. **Padrão.** |
| `config` | Só a configuração: aparência e atalhos do Terminal (o `settings.json` volta ao padrão do Windows), a linha do `$PROFILE`, a pasta `.config\terminal`, os backups do instalador, a tarefa semanal, as opções do delta no Git e as pastas `Projetos` e `Trabalho` se estiverem vazias. |

```
desinstalar.bat [-Modo <modo>] [-Sim] [-ManterGit] [-Detalhes] [-SemCor] [-Ajuda]
```

Os programas que você já tinha antes ficam. Esse registro existe desde a 1.2.0: se a primeira
instalação foi com uma versão anterior, o desinstalador avisa e lista todos, para você conferir.

O Windows Terminal fica, porque faz parte do Windows 11, e os ZIPs do backup automático também.
Se o instalador tinha guardado um perfil anterior do PowerShell, ele volta para o lugar. Um
`settings.json` sem nada do Terminimal não é tocado. Arquivos em uso (a fonte aberta pelo
Terminal, um módulo carregado) saem no próximo login; se o Terminimal for instalado de novo
antes disso, essa limpeza é cancelada. No fim, o desinstalador pede para reiniciar o computador.

## Verificação (segundo check)

Depois de instalar, dê dois cliques em **`verificar.bat`**. Ele confere a instalação de verdade sem
mudar nada (Terminal, perfil, fonte, módulos, cada programa, Git, tarefa de backup e um backup de
teste numa cópia) e roda o instalador e o desinstalador numa pasta temporária, no Windows
PowerShell 5.1 e no PowerShell 7. No fim, grava um relatório em `relatorios\verificacao_<data>.md`.

```
verificar.bat [-Rapido] [-Detalhes] [-SemCor] [-Ajuda]
```

`-Rapido` só confere a instalação real. Códigos de saída: `0` tudo certo (avisos não contam), `1`
alguma verificação falhou, `2` opção desconhecida.

## Testes

Dê dois cliques em **`testar.bat`**. Ele roda os testes no Windows PowerShell 5.1 e, se houver,
no PowerShell 7, e grava os resultados em `tests\resultado-ps51.*` e `tests\resultado-ps7.*`.
O Pester 5 é instalado para o seu usuário na primeira vez.

| Arquivo | O que confere |
|---|---|
| `tests\Arquivos.Tests.ps1` | Codificação (UTF-8 com BOM e CRLF nos `.ps1`, ASCII nos `.bat`), sintaxe, nada que só exista no PowerShell 7, JSON válido e, se instalado, o PSScriptAnalyzer. |
| `tests\Terminimal.Tests.ps1` | As funções do instalador: leitura de JSON com comentários, junção com o `settings.json` (preserva o que é seu, não duplica, é idempotente), códigos do winget, perfil, backup e desfazer. |
| `tests\Instalar.Tests.ps1` | O instalador de ponta a ponta numa pasta de teste: opções e códigos de saída, instalação do zero, segunda execução sem mudanças, arquivo com comentários, arquivo quebrado, perfil anterior, desfazer e diagnóstico. |
| `tests\Perfil.Tests.ps1` | O perfil num PowerShell 7 novo, com um Oh My Posh e um zoxide de mentira: todas as partes, uma parte bloqueada pelo antivírus, prompt sem `Invoke-Expression` e caminho com acento. |
| `tests\Desinstalar.Tests.ps1` | O desinstalador de ponta a ponta numa pasta de teste: nada para remover, cópia em ZIP, `settings.json` de outra pessoa mantido, perfil anterior devolvido, módulos e fonte, arquivo em uso e instalar de novo. |

Os testes de ponta a ponta usam a variável `TERMINIMAL_SANDBOX`: com ela, tudo vai para
uma pasta temporária e nada do Windows é tocado.

No GitHub, o workflow `.github/workflows/ci.yml` roda os testes no Windows PowerShell 5.1 e no
PowerShell 7 e testa o instalador (ajuda, diagnóstico real, configuração, segunda execução,
desfazer) e o desinstalador a cada envio.

## Estrutura

```
instalar.bat            atalho de dois cliques (chama scripts\instalar.ps1)
desinstalar.bat         tira tudo do computador (chama scripts\desinstalar.ps1)
verificar.bat           segundo check no PC (chama scripts\verificar.ps1)
testar.bat              roda os testes
config\                 o que vai para %USERPROFILE%\.config\terminal
  perfil.ps1            perfil do PowerShell 7: carrega as partes abaixo
  perfil-visual.ps1     cores, sugestões, prompt e cartão de boas-vindas
  perfil-comandos.ps1   navegação, listagem, logs, histórico e backup
  perfil-rede.ps1       testa, portas, ip e dns
  perfil-dados.ps1      jsonclip, b64, deb64, epoch e uuid
  grafite.omp.json      tema do Oh My Posh
  backup.ps1            backup em ZIP (usado pela tarefa agendada)
  terminal.json         modelo do Windows Terminal (esquema, tema, perfis, atalhos)
scripts\
  instalar.ps1          o instalador
  desinstalar.ps1       o desinstalador
  verificar.ps1         a verificação
  lib\ui.ps1            a interface no terminal (banner, etapas, perguntas, resumo)
  lib\terminimal.ps1    as funções sem tela (testadas à parte)
  lib\comandos.ps1      roda programas com indicador e log (instalador e desinstalador)
tests\                  testes do Pester 5 e arquivos de exemplo
docs\                   guias (Markdown e PDF), antivírus, inventário, revisão, matriz de QA e marca
.github\                CI, release, formulários de issue, Dependabot e o gerador dos PDFs
```

### O que vai no ZIP da release

O `terminimal.zip` (e a cópia igual com a versão no nome, `terminimal-1.2.0.zip`) é montado pelo
GitHub a partir da tag, pelo `.github/workflows/release.yml`. Dentro da pasta `terminimal`: os três
`.bat`, `scripts\`, `config\`, o `LEIA-ME.txt`, a `LICENSE` e os dois guias em PDF. Testes, CI e
documentação técnica ficam só no repositório. Antes de publicar, o workflow extrai o ZIP num
Windows e roda o instalador e o desinstalador numa pasta de teste; depois publica com o
`SHA256SUMS.txt` e o atestado de origem
(`gh attestation verify terminimal-1.2.0.zip -R guilhermehenn/terminimal`).

Os `.ps1` ficam em UTF-8 com BOM e CRLF e rodam no Windows PowerShell 5.1 e no PowerShell 7;
os `.bat` ficam só em ASCII. O `.gitattributes` cuida do fim de linha.

## Atualizar da 1.1.0

Baixe o ZIP novo, rode o `instalar.bat` e escolha **Configuração** (não instala programas). Depois,
feche todas as janelas do Terminal e abra de novo. Se o Terminal estava fechado durante a
atualização, a primeira abertura ainda pode trazer as abas antigas; da segunda em diante, ele começa
do zero.

## Vindo da 1.0.0 (Terminal Grafite, nome antigo)

Rode o `instalar.bat` normalmente. Na primeira execução ele troca os atalhos antigos do
Terminal pelos novos (mesmas teclas) e move os backups para `%LOCALAPPDATA%\Terminimal`. O
`-Modo desfazer` continua voltando para antes da primeira instalação.

## Requisitos

Windows 11 (no Windows 10 quase tudo funciona) e internet para baixar os programas. Não precisa
abrir como administrador: o Windows pede a confirmação quando um programa precisa.

## Contribuir

Problemas e ideias vão nas [issues](https://github.com/guilhermehenn/terminimal/issues), pelos
formulários. Antes de mandar código, leia o [CONTRIBUTING.md](CONTRIBUTING.md). Falhas de
segurança vão em particular: veja o [SECURITY.md](SECURITY.md).

## Licença

[MIT](LICENSE). © 2026 Guilherme Henn.
