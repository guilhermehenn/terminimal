# Inventário do Terminimal 1.2.0

Feito pela engenharia na revisão do desinstalador. Lista os arquivos, as funções, o que o Terminimal usa de fora, tudo o que ele muda no computador e como cada mudança sai.

## Arquivos

O hash é o começo do SHA-256 do arquivo no repositório (o deste inventário fica de fora). "Release" marca o que vai no `terminimal.zip` (e no `terminimal-1.2.0.zip`, igual), dentro da pasta `terminimal`; os PDFs entram com os nomes `Como instalar.pdf` e `Como desinstalar.pdf`.

| Arquivo | Linhas | Bytes | SHA-256 | Release | Para quê |
|---|---|---|---|---|---|
| `.editorconfig` | 23 | 417 | `7b4f5f917016` | — | Codificação, fim de linha e recuo por tipo de arquivo |
| `.gitattributes` | 15 | 402 | `94c88ca0df62` | — | Fim de linha por tipo de arquivo (CRLF nos .ps1 e .bat) |
| `.gitignore` | 16 | 193 | `fa80b00bab6d` | — | Logs, resultados dos testes e relatórios ficam fora do Git |
| `CHANGELOG.md` | 164 | 10082 | `1be66c658eb7` | — | Mudanças por versão |
| `CODE_OF_CONDUCT.md` | 128 | 5261 | `bd513aac939b` | — | Código de conduta (Contributor Covenant) |
| `CONTRIBUTING.md` | 106 | 5605 | `96f46d463b9d` | — | Como contribuir, em inglês e português |
| `LEIA-ME.txt` | 46 | 1941 | `5fe931001f21` | sim | Resumo para quem baixa o ZIP, com a versão na primeira linha (o CI confere) |
| `LICENSE` | 21 | 1071 | `cca6416c56d9` | sim | Licença MIT |
| `README.md` | 281 | 17273 | `ac5c181f1893` | — | Página do repositório em inglês: visão geral, modos, opções, desinstalação, testes e estrutura |
| `README.pt-BR.md` | 280 | 17551 | `97c0ccbafe44` | — | A mesma página em português |
| `SECURITY.md` | 61 | 2423 | `4ed76fee95a5` | — | Política de segurança e relato privado de falhas, em inglês e português |
| `desinstalar.bat` | 19 | 709 | `6ea54fe01aa8` | sim | Atalho de dois cliques do desinstalador |
| `instalar.bat` | 19 | 694 | `161a15f286ca` | sim | Atalho de dois cliques do instalador (chama o Windows PowerShell 5.1) |
| `testar.bat` | 19 | 777 | `c115cd00156c` | — | Roda os testes no Windows PowerShell 5.1 e no PowerShell 7 |
| `verificar.bat` | 19 | 721 | `15f2e16aceaf` | sim | Atalho da verificação (segundo check no PC) |
| `.github/CODEOWNERS` | 2 | 102 | `e4b940b213f8` | — | Quem revisa os pull requests |
| `.github/PULL_REQUEST_TEMPLATE.md` | 16 | 1233 | `8b36dee4d885` | — | Modelo de pull request, em inglês e português |
| `.github/dependabot.yml` | 17 | 602 | `66a044b683e7` | — | Atualização semanal das GitHub Actions |
| `.github/ISSUE_TEMPLATE/config.yml` | 5 | 279 | `58c4ac9d4bc4` | — | Sem issue em branco; link para o relato privado de falhas |
| `.github/ISSUE_TEMPLATE/ideia.yml` | 29 | 1093 | `01703a90bbe4` | — | Formulário de ideia, em inglês e português |
| `.github/ISSUE_TEMPLATE/problema.yml` | 63 | 2668 | `e235aec749e7` | — | Formulário de problema, em inglês e português |
| `.github/scripts/guias_pdf.py` | 129 | 6430 | `24f5f4d084ee` | — | Gera os guias em PDF a partir do Markdown |
| `.github/workflows/ci.yml` | 139 | 5217 | `f97edb7a75ac` | — | CI: testes no 5.1 e no 7, instalador e desinstalador no Windows do GitHub |
| `.github/workflows/release.yml` | 175 | 8445 | `bffb01ac2075` | — | Release a partir da tag: monta e testa o ZIP, SHA256SUMS.txt, atestado de origem e notas do CHANGELOG |
| `config/backup.ps1` | 61 | 2692 | `a75eb0f235f3` | sim | Backup em ZIP da configuração (usado pela tarefa semanal) |
| `config/grafite.omp.json` | 110 | 2864 | `8a1844c642e6` | sim | Tema do Oh My Posh (versão 4) na paleta Grafite |
| `config/perfil-comandos.ps1` | 56 | 2929 | `65654068436e` | sim | Parte do perfil: navegação, listagem, logs, histórico e backup |
| `config/perfil-dados.ps1` | 41 | 1980 | `edf1017a584e` | sim | Parte do perfil: jsonclip, b64, deb64, epoch e uuid |
| `config/perfil-rede.ps1` | 38 | 1728 | `063e93181d44` | sim | Parte do perfil: testa, portas, ip e dns |
| `config/perfil-visual.ps1` | 122 | 6994 | `a64af89a2ed4` | sim | Parte do perfil: cores, sugestões, prompt e cartão de boas-vindas |
| `config/perfil.ps1` | 114 | 6531 | `e488cf4a83fa` | sim | Perfil do PowerShell 7: prepara o básico e carrega as partes, uma por vez |
| `config/terminal.json` | 335 | 9808 | `a7838b10e534` | sim | Modelo do Windows Terminal: esquema, tema, perfis, ações, atalhos, ids antigos |
| `docs/antivirus.md` | 76 | 4302 | `2e17d7d07bb9` | — | O que fazer quando o antivírus bloqueia o perfil, com a parte para o TI |
| `docs/como-desinstalar.md` | 104 | 7697 | `2a358a300948` | — | Guia de desinstalação para leigos (vai em PDF na release) |
| `docs/como-instalar.md` | 75 | 6042 | `e3b559abf9f6` | — | Guia de instalação para leigos (vai em PDF na release) |
| `docs/inventario.md` | 277 | 34790 | `—` | — | Este inventário |
| `docs/revisao-1.1.md` | 60 | 4841 | `a2c60c5d87b4` | — | Achados e decisões das revisões de design, engenharia e QA |
| `docs/revisao-1.2.md` | 133 | 9420 | `352b8a374e79` | — | O que mudou na 1.2.0: causas, decisões e o que falta conferir |
| `docs/guias/como-desinstalar.pdf` | — | 129710 | `672cb3130f74` | sim | Guia de desinstalação em PDF (vai no ZIP como Como desinstalar.pdf) |
| `docs/guias/como-instalar.pdf` | — | 100084 | `3cf9b33fb077` | sim | Guia de instalação em PDF (vai no ZIP como Como instalar.pdf) |
| `docs/marca/assinatura-fundo-claro.svg` | 24 | 3555 | `66ef4d9fd2ba` | — | Símbolo e nome, para fundo claro (topo dos PDFs) |
| `docs/marca/faixa-readme.png` | — | 17670 | `2cfc2df93096` | — | Faixa do topo do README |
| `docs/marca/imagem-social-en.png` | — | 31831 | `a4a413ff512c` | — | Imagem de prévia do repositório em inglês (Settings › Social preview) |
| `docs/marca/imagem-social.png` | — | 32941 | `8b47b174ef84` | — | Imagem de prévia do repositório no GitHub |
| `docs/marca/simbolo.svg` | 7 | 532 | `3a8b959db0a3` | — | Símbolo do Terminimal |
| `docs/marca/tela.png` | — | 43363 | `00f73190f444` | — | Ilustração do Terminal pronto, usada no README |
| `docs/qa/matriz-de-fluxos.md` | 277 | 20912 | `d7ec0a542a08` | — | Fluxos testados por frente de QA e resultado de cada rodada |
| `scripts/desinstalar.ps1` | 655 | 35316 | `6c17c70adb6a` | sim | O desinstalador: modos tudo e config, cópia em ZIP, etapas e resumo |
| `scripts/instalar.ps1` | 1031 | 56784 | `325e11ecf0ce` | sim | O instalador: modos, plano, perguntas, etapas, resumo e desfazer |
| `scripts/verificar.ps1` | 575 | 35427 | `a8c9e89043b0` | sim | Verificação: confere a instalação real e roda instalador e desinstalador numa pasta temporária |
| `scripts/lib/comandos.ps1` | 119 | 5411 | `bd8055e78525` | sim | Roda programas com indicador e log, escreve as linhas do plano; PowerShell 7 com a pasta de módulos certa |
| `scripts/lib/terminimal.ps1` | 1332 | 65813 | `31cde81d8ae9` | sim | Funções sem tela: caminhos, pacotes, JSON, settings.json, perfil, fonte, backup, desfazer e desinstalação |
| `scripts/lib/ui.ps1` | 630 | 25339 | `cb5dd141064b` | sim | Interface no terminal (padrão de scripts): banner, etapas, perguntas, resumo, log |
| `tests/Arquivos.Tests.ps1` | 245 | 14508 | `e7aaac9687e2` | — | Codificação, sintaxe, compatibilidade com o 5.1, código morto, nome antigo, JSON, release sem tests |
| `tests/Desinstalar.Tests.ps1` | 238 | 12512 | `2a6ea5070d6c` | — | Desinstalador de ponta a ponta numa pasta de teste |
| `tests/Instalar.Tests.ps1` | 353 | 18513 | `e4ab9a2d041d` | — | Instalador de ponta a ponta numa pasta de teste |
| `tests/Perfil.Tests.ps1` | 184 | 10940 | `19e80a239850` | — | O perfil num PowerShell 7 novo, com Oh My Posh e zoxide de mentira |
| `tests/Terminimal.Tests.ps1` | 663 | 39566 | `b670907895a1` | — | Testes das funções da biblioteca |
| `tests/executar.ps1` | 166 | 8258 | `b45ea87f6541` | — | Executor dos testes (instala Pester 5 e PSScriptAnalyzer se faltarem) |
| `tests/dados/settings-antigo.json` | 8 | 395 | `3f3c04ae2bbb` | — | Exemplo: settings.json no formato antigo (profiles como lista) |
| `tests/dados/settings-comentarios.json` | 43 | 1811 | `4fc5f31e76ad` | — | Exemplo: settings.json com comentários, vírgulas sobrando e perfis do usuário |
| `tests/dados/settings-invalido.json` | 4 | 123 | `22b4060b0676` | — | Exemplo: settings.json quebrado |
| `tests/dados/settings-regravado.json` | 373 | 10925 | `e6029b4cc3e1` | — | Exemplo real: settings.json da 1.1.0 como o Terminal 1.25 o regrava |

## Funções

"Testada: direto" quer dizer que um teste chama a função; "ponta a ponta", que ela roda nos testes que executam o script inteiro numa pasta de teste.

### `scripts/lib/terminimal.ps1`

| Função | Usada em | Testada | O que faz |
|---|---|---|---|
| `Get-TerminimalVersao` | instalar.ps1, desinstalar.ps1, verificar.ps1 | direto | Versão do Terminimal (aparece no instalador e no desinstalador). |
| `Get-TerminimalGuidPadrao` | terminimal.ps1 | ponta a ponta | GUID que o Windows Terminal dá ao perfil gerado do PowerShell 7 (o mesmo em toda máquina). |
| `Repair-TerminimalPastaModulos` | instalar.ps1, desinstalar.ps1, verificar.ps1 | ponta a ponta | Aberto a partir do PowerShell 7 (pelo .bat ou direto), o Windows PowerShell herda a pasta de módulos do 7 e não acha comandos como Get-FileHash, Expand-Archive e Get-ScheduledTask. Aqui ela volta a ser a do Windows PowerShell, mantendo as pastas extras da máquina. No 7, não faz nada. |
| `Get-TerminimalPropriedade` | terminimal.ps1, instalar.ps1, verificar.ps1 | ponta a ponta | Lê uma propriedade de um objeto ou dicionário sem quebrar no Set-StrictMode. |
| `Get-TerminimalCaminhoCurto` | instalar.ps1, desinstalar.ps1, verificar.ps1 | direto | Troca a pasta do usuário por ~ para caber na tela. |
| `ConvertTo-TerminimalLiteral` | terminimal.ps1, instalar.ps1 | direto | Um texto como literal do PowerShell, já com as aspas simples em volta. O PowerShell aceita como aspa simples também as curvas (U+2018, U+2019, U+201A e U+201B), que o celular e o Word põem sozinhos: todas são dobradas, senão um nome como o de Joana D’Arc fecharia o texto e o resto viraria código. |
| `Get-TerminimalCaminhos` | instalar.ps1, desinstalar.ps1, verificar.ps1 | direto | Onde cada coisa fica. Com TERMINIMAL_SANDBOX, tudo vai para uma pasta de teste e nada do Windows é tocado (é o que os testes e o CI usam). |
| `Get-TerminimalPerfilPadrao` | instalar.ps1, desinstalar.ps1 | ponta a ponta | Perfil padrão do PowerShell 7 quando o próprio pwsh ainda não pode dizer onde fica. |
| `Get-TerminimalSistema` | instalar.ps1, desinstalar.ps1, verificar.ps1 | ponta a ponta | Nome, versão, build e arquitetura do Windows, e se está como administrador. |
| `Test-TerminimalInternet` | instalar.ps1, verificar.ps1 | ponta a ponta | Responde se há internet do jeito que o winget vê (respeita o proxy do Windows). |
| `Find-TerminimalPwsh` | instalar.ps1, desinstalar.ps1, verificar.ps1 | direto | Caminho do pwsh.exe: PATH, Arquivos de Programas ou o atalho da Microsoft Store. |
| `Update-TerminimalPath` | instalar.ps1 | ponta a ponta | Depois de instalar com o winget, o PATH novo só vale em janelas novas. Isto traz o PATH do registro para esta sessão, sem perder o que já estava nela. |
| `Reset-TerminimalPath` | desinstalar.ps1 | ponta a ponta | Depois de desinstalar com o winget, o PATH desta sessão ainda aponta para o que saiu. Isto o troca pelo PATH do registro. |
| `Get-TerminimalConsultaPolitica` | instalar.ps1, verificar.ps1 | direto | Consulta para o PowerShell 7: a política de scripts que vale numa janela nova. Ignora a do processo, que o .bat deixa em Bypass e o filho herda (variável PSExecutionPolicyPreference). Só aspas simples: vai como argumento para o pwsh. |
| `Get-TerminimalPacotes` | instalar.ps1, desinstalar.ps1, verificar.ps1 | direto | Os programas instalados pelo winget: os essenciais e, com -ComExtras, as ferramentas. |
| `Test-TerminimalPacote` | instalar.ps1, desinstalar.ps1, verificar.ps1 | ponta a ponta | O comando do programa existe nesta sessão? |
| `Get-TerminimalModulos` | terminimal.ps1, instalar.ps1, verificar.ps1 | ponta a ponta | Os módulos do PowerShell 7 que o perfil usa. |
| `Get-TerminimalResultadoWinget` | instalar.ps1, desinstalar.ps1 | direto | Código de saída do winget -> o que aconteceu (os códigos estão na documentação do winget). |
| `Test-TerminimalSucessoWinget` | instalar.ps1 | direto | O resultado do winget conta como instalado? |
| `Get-TerminimalDicaWinget` | instalar.ps1 | direto | O que fazer quando o winget não instalou. |
| `Remove-TerminimalJsonComments` | terminimal.ps1 | direto | Tira comentários (// e /* */) e vírgulas sobrando, sem mexer no que está dentro de textos. O settings.json do Windows Terminal aceita essas coisas; o ConvertFrom-Json do 5.1, não. |
| `ConvertTo-TerminimalMapa` | terminimal.ps1 | direto | Objetos do ConvertFrom-Json -> dicionários ordenados e listas (também serve de cópia funda). Atenção: em dicionários, use .get_Keys(), nunca .Keys. Num dicionário com a chave "keys" (os atalhos do Terminal têm), $d.Keys devolve o valor dessa chave, não a lista de chaves. |
| `ConvertFrom-TerminimalJson` | terminimal.ps1, instalar.ps1, desinstalar.ps1, verificar.ps1 | direto | Lê JSON (com comentários e vírgulas sobrando) para dicionários ordenados. |
| `ConvertTo-TerminimalJson` | terminimal.ps1, instalar.ps1, verificar.ps1 | direto | Escreve JSON com recuo de 4 espaços, igual no PowerShell 5.1 e no 7 (o ConvertTo-Json do 5.1 desalinha o texto e troca < > & ' por \u003c etc.). Listas curtas de valores simples ficam numa linha só, como o Windows Terminal faz. |
| `ConvertTo-TerminimalJsonTexto` | terminimal.ps1 | ponta a ponta | Texto JSON entre aspas, com os escapes necessários. |
| `Test-TerminimalJsonSimples` | terminimal.ps1 | ponta a ponta | O valor cabe numa lista de uma linha só (não é objeto nem lista)? |
| `Add-TerminimalJson` | terminimal.ps1 | ponta a ponta | Escreve um valor no StringBuilder, com recuo (usado por ConvertTo-TerminimalJson). |
| `Resolve-TerminimalMarcadores` | terminimal.ps1 | ponta a ponta | Troca {POWERSHELL} pelo GUID do perfil do PowerShell 7 em qualquer texto do valor. |
| `Test-TerminimalIgual` | terminimal.ps1, instalar.ps1, verificar.ps1 | direto | Compara dois valores lidos de JSON pelo conteúdo: a ordem das chaves e as chaves com null não contam, e 11 é igual a 11.0. O Windows Terminal regrava o settings.json do jeito dele (ordem alfabética, "icon": null), e isso não deve parecer uma configuração diferente. |
| `Get-TerminimalListaPerfis` | terminimal.ps1 | ponta a ponta | A lista de perfis do settings.json, no formato novo ou no antigo. |
| `Get-TerminimalGuidPowerShell` | terminimal.ps1 | ponta a ponta | O GUID do perfil do PowerShell 7 que o Terminal gerou nesta máquina (ou o padrão). |
| `Merge-TerminimalProfundo` | terminimal.ps1 | direto | Junta $Novo por cima de $Existente e devolve uma cópia. Em dicionários, as chaves de $Novo mandam e as outras de $Existente ficam: o Windows Terminal acrescenta valores padrão quando regrava o arquivo (por exemplo "iconStyle" no tema), e isso não pode virar uma diferença. Listas do mesmo tamanho são juntadas item a item; no resto, vale $Novo. |
| `Merge-TerminimalListaPorChave` | terminimal.ps1 | ponta a ponta | Junta duas listas de objetos: o que tem a mesma chave (name, id) é atualizado no lugar; o resto entra no fim. |
| `Get-TerminimalTeclas` | terminimal.ps1, verificar.ps1 | ponta a ponta | As teclas de um atalho, em minúsculas, como lista. |
| `Merge-TerminimalSettings` | instalar.ps1, verificar.ps1 | direto | Aplica o modelo do Terminimal (config\terminal.json) num settings.json, mantendo o que é do usuário: outros perfis, outros atalhos, chaves desconhecidas. Não altera $Atual. |
| `Get-TerminimalPastasUsadas` | instalar.ps1 | direto | As pastas iniciais (Projetos, Trabalho) que algum perfil do Terminal ainda usa. Quem trocou a pasta do perfil não precisa que o instalador crie a antiga de novo. |
| `Get-TerminimalConteudoSalvo` | comandos.ps1, instalar.ps1, desinstalar.ps1, verificar.ps1 | direto | Os arquivos em que o Windows Terminal guarda, em texto puro, o conteúdo das abas para restaurar na próxima abertura (buffer_{guid}.txt e elevated_{guid}.txt, ao lado do settings.json). |
| `Get-TerminimalArquivosConfig` | instalar.ps1, verificar.ps1 | direto | Os arquivos que vão para a pasta de configuração (~\.config\terminal). |
| `Get-TerminimalComandoPerfil` | instalar.ps1, verificar.ps1 | direto | O comando que carrega o perfil num PowerShell 7 novo e conta como ficou cada parte dele: linhas "PARTE arquivo=ok|falta|antivirus|erro: ..." e PERFIL_OK se o perfil.ps1 rodou. Sem try em volta: ele faria um erro sem importância parar o perfil no meio, o que não acontece no uso normal. Numa linha só e sem aspas duplas, por causa do Invoke-Pwsh. |
| `ConvertFrom-TerminimalPartes` | instalar.ps1, verificar.ps1 | direto | Lê a saída do comando acima. |
| `Get-TerminimalDicaAntivirus` | instalar.ps1, verificar.ps1 | ponta a ponta | O que fazer quando o antivírus bloqueia o perfil. O caminho é a liberação por quem cuida dele. |
| `New-TerminimalPonteiro` | instalar.ps1 | direto | A linha que o $PROFILE ganha. Dentro da pasta do usuário fica com $HOME, para funcionar mesmo se o perfil for copiado para outra máquina. |
| `Get-TerminimalPadraoPonteiro` | terminimal.ps1 | ponta a ponta | A linha que carrega o perfil.ps1: o caminho entre aspas duplas (pode ter apóstrofo), entre aspas simples ('' dentro) ou sem aspas. |
| `Test-TerminimalPonteiro` | instalar.ps1, desinstalar.ps1, verificar.ps1 | direto | O perfil já carrega o perfil.ps1 do Terminimal? |
| `Remove-TerminimalPonteiro` | desinstalar.ps1 | direto | Tira de um perfil as linhas que carregam o perfil.ps1. Devolve o texto que sobra (vazio se só havia isso) e quantas linhas saíram. |
| `Test-TerminimalFonte` | instalar.ps1, desinstalar.ps1, verificar.ps1 | ponta a ponta | A GeistMono Nerd Font está registrada (usuário ou máquina)? |
| `Get-TerminimalNomeFonte` | terminimal.ps1 | direto | "GeistMonoNerdFontMono-BoldItalic" -> "GeistMono Nerd Font Mono Bold Italic" |
| `Install-TerminimalFonteUsuario` | instalar.ps1 | ponta a ponta | Instala, só para o usuário atual, as fontes .otf e .ttf de uma pasta. Devolve quantas. |
| `New-TerminimalBackup` | instalar.ps1 | direto | Copia os arquivos que vão mudar e grava um manifesto. Arquivos que não existiam também entram no manifesto: o desfazer apaga o que o instalador criou. |
| `Add-TerminimalProgramaInstalado` | instalar.ps1 | direto | Anota no backup desta instalação um programa que o winget acabou de instalar. O que já estava no computador não entra: não é do Terminimal, e o desinstalador não pode tirá-lo. |
| `Get-TerminimalBackups` | instalar.ps1, desinstalar.ps1 | direto | Backups com manifesto, do mais novo para o mais antigo. |
| `Get-TerminimalCadeiaDesfazer` | instalar.ps1, desinstalar.ps1 | direto | Quais backups o desfazer usa. A partir do mais novo, junta os de instalação até achar um desfazer: o mais antigo da sequência guarda como tudo estava antes do Terminimal. Devolve a lista do mais antigo para o mais novo (vazia se não há o que desfazer). |
| `Get-TerminimalItensOriginais` | instalar.ps1 | direto | Para cada arquivo, o registro mais antigo da sequência (é como ele estava no começo). |
| `Get-TerminimalExtraOriginal` | instalar.ps1, desinstalar.ps1 | direto | O primeiro valor guardado para uma chave do "extra" ao longo da sequência. |
| `Restore-TerminimalArquivos` | instalar.ps1 | direto | Volta os arquivos: restaura o que existia e apaga o que o instalador criou. |
| `Move-TerminimalDadosAntigos` | instalar.ps1 | direto | Até a 1.0.0 o projeto se chamava Terminal Grafite e guardava os backups em outra pasta. Move esses backups para a pasta nova; se a nova já existe, junta só as pastas que faltam. Devolve quantas pastas de backup foram movidas. |
| `Get-TerminimalGitConfig` | terminimal.ps1, instalar.ps1, desinstalar.ps1 | direto | As chaves do Git que deixam os diffs e os conflitos com o delta. |
| `Test-TerminimalGitZdiff3` | instalar.ps1 | direto | O estilo zdiff3 (o conflito mostra também a versão original) existe desde o Git 2.35. Num Git mais antigo, esse valor faz o merge parar com erro. |
| `Test-TerminimalIdentidadeGit` | instalar.ps1, verificar.ps1 | ponta a ponta | O Git já tem nome e e-mail? Só responde sim ou não: os valores são dados pessoais e não passam pelo log, que as pessoas mandam para pedir ajuda. |
| `Test-TerminimalSettingsDoTerminimal` | desinstalar.ps1 | direto | O settings.json tem algo do Terminimal (ou do guia que veio antes dele)? Tema ou esquema Grafite, ou ações User.Terminimal.* e User.Grafite.*. |
| `Get-TerminimalGitDesfazer` | desinstalar.ps1 | direto | O que fazer com cada chave do Git que o Terminimal usa. Devolve só as que mudam, com o valor a gravar ($null = apagar a chave). Com o valor de antes guardado no backup, volta a ele; sem ele, apaga a chave só se ela ainda tiver o valor do Terminimal. |
| `Get-TerminimalModulosInstalados` | desinstalar.ps1 | direto | As pastas dos módulos do Terminimal que existem nas pastas de módulos do usuário. |
| `Get-TerminimalArquivosFonte` | desinstalar.ps1 | direto | Os arquivos da GeistMono Nerd Font numa pasta de fontes (as outras fontes ficam). |
| `Test-TerminimalLink` | terminimal.ps1, desinstalar.ps1 | ponta a ponta | O caminho é um link (junção ou link simbólico) para outro lugar? |
| `Remove-TerminimalArvore` | terminimal.ps1, desinstalar.ps1 | direto | Apaga um arquivo ou uma pasta inteira sem entrar em links: de um link sai só ele, nunca o que está do outro lado. Não depende de como cada versão do Remove-Item -Recurse trata os links. |
| `Get-TerminimalProgramasInstalados` | desinstalar.ps1 | direto | Os programas que o Terminimal instalou, pelo que cada instalação anotou no backup dela. Os outros já estavam no computador e não são dele. Conhecido é $false se alguma instalação não anotou (feita antes da 1.2.0) ou se não há registro: aí não dá para saber. |
| `Register-TerminimalLimpeza` | desinstalar.ps1 | direto | Arquivos em uso (uma fonte aberta pelo Terminal, um módulo carregado) saem no próximo login: grava um script que apaga a lista e depois se apaga, e o registra no RunOnce do usuário. Se o Terminimal for instalado de novo antes disso, o script não apaga nada. |
| `Stop-TerminimalLimpeza` | instalar.ps1 | direto | Cancela a limpeza que uma desinstalação deixou para o próximo login (o Terminimal está sendo instalado de novo). Devolve $true se havia uma. |

### `scripts/lib/comandos.ps1`

| Função | Usada em | Testada | O que faz |
|---|---|---|---|
| `Join-Nomes` | instalar.ps1, desinstalar.ps1 | ponta a ponta | "a, b e c" |
| `Write-Plano` | instalar.ps1, desinstalar.ps1 | direto | Linha do plano com o texto quebrado em linhas que cabem ao lado do nome (a Write-UiPlanRow não quebra). De um caminho maior que a coluna aparece o fim, com reticências. |
| `Invoke-ComIndicador` | comandos.ps1, instalar.ps1, desinstalar.ps1 | direto | Roda um programa com o indicador girando e a saída no log. Não escreve o resultado: quem chama decide (o winget, por exemplo, devolve códigos diferentes de 0 que são sucesso). |
| `Write-UltimasLinhas` | instalar.ps1, desinstalar.ps1 | ponta a ponta | Mostra as últimas linhas da saída de um comando que falhou. |
| `Invoke-Pwsh` | terminimal.ps1, comandos.ps1, instalar.ps1, desinstalar.ps1 | ponta a ponta | O PowerShell 7 aberto daqui herdaria a pasta de módulos do Windows PowerShell; sem ela, ele monta a dele. Assim os módulos são procurados e instalados no lugar certo. Usa $script:Pwsh. |
| `Clear-ConteudoSalvo` | instalar.ps1, desinstalar.ps1 | ponta a ponta | Apaga o conteúdo de abas de sessões anteriores que o Windows Terminal guardou em texto puro. As abas de administrador têm uma proteção a mais e podem pedir uma aba de administrador. |

### `scripts/instalar.ps1`

| Função | Usada em | Testada | O que faz |
|---|---|---|---|
| `Show-Ajuda` | instalar.ps1, desinstalar.ps1 | ponta a ponta | Mostra o cabeçalho de comentários deste arquivo. |
| `Get-Situacao` | instalar.ps1 | ponta a ponta | Levanta o estado da máquina: programas, fonte, módulos, perfil, Terminal, Git, tarefa. |
| `Get-Faltando` | instalar.ps1 | ponta a ponta | Os pacotes de um grupo que ainda não estão instalados. |
| `Install-Pacotes` | instalar.ps1 | ponta a ponta | Instala pelo winget, com nova tentativa e dica para cada erro. |
| `Repair-Winget` | instalar.ps1 | ponta a ponta | Tenta registrar de novo o Instalador de Aplicativo quando o winget some. |
| `Install-FonteDireta` | instalar.ps1 | ponta a ponta | Baixa a GeistMono do Nerd Fonts e instala só para o usuário. |
| `Install-Fonte` | instalar.ps1 | ponta a ponta | Instala a fonte pelo Oh My Posh e, se falhar, direto do Nerd Fonts. |
| `Install-Modulos` | instalar.ps1 | ponta a ponta | Instala os módulos no PowerShell 7 (Install-Module e, na falha, PSResourceGet). |
| `Set-Arquivos` | instalar.ps1 | ponta a ponta | Copia a configuração, liga o $PROFILE, grava o local.ps1 e cria as pastas. |
| `Set-Terminal` | instalar.ps1 | ponta a ponta | Junta o modelo ao settings.json (ou cria um novo) e confere o arquivo gravado. |
| `Set-Git` | instalar.ps1 | ponta a ponta | Configura o delta no Git e avisa se faltar nome ou e-mail. |
| `Get-ComandoBackup` | instalar.ps1 | ponta a ponta | O que a tarefa semanal roda: o Windows PowerShell com o backup.ps1. RemoteSigned basta, porque o arquivo é local; com Bypass, a tarefa teria uma permissão de que não precisa. |
| `Update-TarefaBackup` | instalar.ps1 | ponta a ponta | Até a 1.1.0 a tarefa rodava com Bypass. Troca só o comando: o dia e a hora ficam como estão. |
| `Set-TarefaBackup` | instalar.ps1 | ponta a ponta | Cria a tarefa semanal de backup e roda o primeiro backup. |
| `Test-Instalacao` | instalar.ps1 | ponta a ponta | Carrega o perfil num PowerShell 7 novo, mede o tempo e separa bloqueio do antivírus de erro. |
| `Write-TestePerfil` | instalar.ps1 | ponta a ponta | Mostra como o perfil carregou e, se algo falhou, o que fazer. |
| `Move-BackupsAntigos` | instalar.ps1 | ponta a ponta | Traz os backups da 1.0.0 (Terminal Grafite, o nome antigo) para a pasta do Terminimal. |
| `Get-GitAntes` | instalar.ps1 | ponta a ponta | Como estavam as chaves do Git que o instalador muda (null = não existia). |
| `Invoke-Desfazer` | instalar.ps1 | ponta a ponta | Volta arquivos, tarefa e Git para antes da primeira instalação. |

### `scripts/desinstalar.ps1`

| Função | Usada em | Testada | O que faz |
|---|---|---|---|
| `Show-Ajuda` | instalar.ps1, desinstalar.ps1 | ponta a ponta | Mostra o cabeçalho de comentários deste arquivo. |
| `Get-ProgramasRemoviveis` | desinstalar.ps1 | ponta a ponta | Os programas que o modo tudo tira: os do instalador menos o Windows Terminal (é do Windows). O PowerShell 7 fica por último, porque esta janela pode depender dele. |
| `Get-FonteRegistro` | desinstalar.ps1 | ponta a ponta | Os nomes da GeistMono no registro de fontes do usuário. |
| `Get-Ancestrais` | desinstalar.ps1 | ponta a ponta | Os nomes dos processos acima deste (quem abriu o desinstalador), em minúsculas. |
| `Get-SituacaoDesinstalar` | desinstalar.ps1 | ponta a ponta | Levanta o que o Terminimal deixou nesta máquina. |
| `Remove-Caminho` | desinstalar.ps1 | ponta a ponta | Apaga um arquivo ou uma pasta. Devolve 'removido', 'ausente' ou 'preso' (em uso agora: entra na lista do que sai no próximo login). |
| `Remove-PastaVazia` | desinstalar.ps1 | ponta a ponta | Apaga uma pasta se ela estiver vazia. |
| `New-CopiaDesinstalacao` | desinstalar.ps1 | ponta a ponta | Junta numa pasta temporária tudo o que vai ser apagado ou mudado e faz um ZIP na pasta de backups (Documentos\Backups\Terminal). Sem a cópia, nada é apagado. |
| `Remove-Perfis` | desinstalar.ps1 | ponta a ponta | Tira a linha do Terminimal de cada perfil. O perfil que só tinha essa linha é apagado ou, se o instalador guardou o perfil de antes, volta a ser ele. |
| `Remove-ConfigDados` | desinstalar.ps1 | ponta a ponta | Apaga a configuração, os dados do instalador e as pastas Projetos e Trabalho vazias. |
| `Remove-TarefaGit` | desinstalar.ps1 | ponta a ponta | Tira a tarefa semanal, as opções do delta no Git e devolve a política de scripts. |
| `Remove-Modulos` | desinstalar.ps1 | ponta a ponta | Apaga os módulos e, depois, as pastas de módulos que ficaram vazias. |
| `Remove-Fonte` | desinstalar.ps1 | ponta a ponta | Tira a GeistMono do registro de fontes do usuário e apaga os arquivos. |
| `Remove-Programa` | desinstalar.ps1 | ponta a ponta | Desinstala um programa pelo winget. O PowerShell 7 da Microsoft Store sai pelo próprio Windows. |
| `Remove-Programas` | desinstalar.ps1 | ponta a ponta | Desinstala os programas e apaga os dados que eles criaram (cache do Oh My Posh, base do zoxide). |

### `scripts/verificar.ps1`

| Função | Usada em | Testada | O que faz |
|---|---|---|---|
| `Add-Check` | verificar.ps1 | no PC (verificar.bat) | Registra e mostra uma verificação (ok, aviso, falha ou info). |
| `Start-Grupo` | verificar.ps1 | no PC (verificar.bat) | Abre uma etapa da verificação. |
| `Invoke-Filho` | verificar.ps1 | direto | Roda um programa e devolve código, texto e tempo. O PowerShell 7 ganha a pasta de módulos dele. |
| `Invoke-Pwsh7` | verificar.ps1 | no PC (verificar.bat) | Roda um comando no PowerShell 7 com a pasta de módulos dele. |
| `Get-Contagem` | verificar.ps1 | no PC (verificar.bat) | "1 aviso", "2 avisos" |
| `Get-Linhas` | verificar.ps1 | no PC (verificar.bat) | Quebra a saída de um comando em linhas não vazias. |
| `Test-Ambiente` | verificar.ps1 | no PC (verificar.bat) | Windows, PowerShell 5.1 e 7, política de scripts, winget, internet. |
| `Test-WindowsTerminal` | verificar.ps1 | no PC (verificar.bat) | Confere o settings.json: tema, esquema, fonte, perfis, menu e atalhos. |
| `Test-Perfil` | verificar.ps1 | no PC (verificar.bat) | Confere o $PROFILE, os arquivos, o tempo de carga, os comandos e o prompt. |
| `Test-FonteModulosFerramentas` | verificar.ps1 | no PC (verificar.bat) | Confere a fonte, os módulos e cada programa com --version. |
| `Test-GitBackup` | verificar.ps1 | no PC (verificar.bat) | Confere o Git, a tarefa de backup e faz um backup de teste numa cópia. |
| `Test-Fluxos` | verificar.ps1 | no PC (verificar.bat) | Roda o instalador em todos os modos numa pasta temporária, no 5.1 e no 7. |
| `Get-TextoContagem` | verificar.ps1 | no PC (verificar.bat) | "62 ok, 1 aviso, 0 falhas" |
| `Write-Relatorio` | verificar.ps1 | no PC (verificar.bat) | Grava o relatório em Markdown e JSON na pasta relatorios. |

`scripts/lib/ui.ps1` é a biblioteca compartilhada do padrão de scripts de terminal e não entra nesta lista.

## O que o Terminimal usa de fora

| O quê | De onde | Quando |
|---|---|---|
| Windows Terminal (`wt`) | winget `Microsoft.WindowsTerminal` | sempre (essencial) |
| PowerShell 7 (`pwsh`) | winget `Microsoft.PowerShell` | sempre (essencial) |
| Oh My Posh (`oh-my-posh`) | winget `JanDeDobbeleer.OhMyPosh` | sempre (essencial) |
| Git (`git`) | winget `Git.Git` | sempre (essencial) |
| zoxide (`zoxide`) | winget `ajeetdsouza.zoxide` | sempre (essencial) |
| fzf (`fzf`) | winget `junegunn.fzf` | sempre (essencial) |
| GitHub CLI (`gh`) | winget `GitHub.cli` | modo Completa |
| bat (`bat`) | winget `sharkdp.bat` | modo Completa |
| ripgrep (`rg`) | winget `BurntSushi.ripgrep.MSVC` | modo Completa |
| fd (`fd`) | winget `sharkdp.fd` | modo Completa |
| eza (`eza`) | winget `eza-community.eza` | modo Completa |
| delta (`delta`) | winget `dandavison.delta` | modo Completa |
| lazygit (`lazygit`) | winget `JesseDuffield.lazygit` | modo Completa |
| jq (`jq`) | winget `jqlang.jq` | modo Completa |
| fastfetch (`fastfetch`) | winget `Fastfetch-cli.Fastfetch` | modo Completa |
| GeistMono Nerd Font | `oh-my-posh font install`; reserva: github.com/ryanoasis/nerd-fonts, versão fixa com SHA-256 conferido | se a fonte faltar |
| Terminal-Icons, PSFzf, CompletionPredictor | PowerShell Gallery | se faltarem no PowerShell 7 |
| Pester 5 e PSScriptAnalyzer | PowerShell Gallery | só nos testes |

## O que muda no computador e como sai

| O quê | Onde | `-Modo desfazer` | Desinstalar: tudo | Desinstalar: config |
|---|---|---|---|---|
| Windows Terminal | `settings.json` (estável, Preview ou sem pacote) | volta como estava | volta ao padrão do Windows (cópia no ZIP) | volta ao padrão do Windows |
| Conteúdo de abas antigas | `buffer_*.txt` e `elevated_*.txt`, ao lado do `settings.json` | apagado na instalação; não volta | apagado | apagado |
| Perfil do PowerShell 7 | `$PROFILE` (uma linha) | volta como estava | sai a linha; o perfil anterior volta | igual |
| Perfil do Windows PowerShell 5.1 | linha do guia antigo, se houver | — | sai a linha | igual |
| Arquivos de configuração | `%USERPROFILE%\.config\terminal\` | volta como estava | pasta apagada (cópia no ZIP) | igual |
| Backups do instalador | `%LOCALAPPDATA%\Terminimal\` (e `TerminalGrafite`, da 1.0.0) | — | apagados (cópia no ZIP) | igual |
| Tarefa agendada | "Backup do Terminal" (semanal, sem admin, com `RemoteSigned`) | sai, se não existia | sai | sai |
| ZIPs do backup automático | `Documentos\Backups\Terminal` | — | ficam | ficam |
| Git | 6 chaves `--global` do delta | voltam como estavam | voltam como estavam (ou saem) | igual |
| Política de execução | `CurrentUser` do PowerShell 7, só com o seu sim | continua (o plano avisa) | volta como estava | igual |
| Pastas | `%USERPROFILE%\Projetos` e `\Trabalho` | — | saem se estiverem vazias | igual |
| Fonte | `%LOCALAPPDATA%\Microsoft\Windows\Fonts` + registro HKCU | — | sai (em uso: no próximo login) | fica |
| Módulos | `Documentos\PowerShell\Modules` (e `WindowsPowerShell`) | — | saem (em uso: no próximo login) | ficam |
| Programas | winget (PowerShell 7 também da Microsoft Store) | — | saem os que o Terminimal instalou (sem registro, todos os da lista); Git e GitHub CLI só com confirmação | ficam |
| Dados dos programas | `%LOCALAPPDATA%\oh-my-posh` e `\zoxide` | — | saem com o programa (zoxide com cópia no ZIP) | ficam |
| Windows Terminal (programa) | Windows 11 | — | fica | fica |
| Limpeza no próximo login | RunOnce do usuário + `%LOCALAPPDATA%\Terminimal-limpeza.ps1` | — | só quando algo estava em uso; o instalador cancela | igual |

Antes de apagar, o desinstalador guarda tudo o que vai sair em `Documentos\Backups\Terminal\antes-de-desinstalar_<data>.zip`, com um `LEIA-ME.txt` que diz de onde veio cada arquivo.

## Configuração do Terminal

- 5 perfis, 12 ações, 7 atalhos, 1 esquema e 1 tema.
- 23 ids de versões anteriores são removidos na atualização.
