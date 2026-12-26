# Mudanças

Todas as mudanças relevantes do Terminimal ficam registradas aqui. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/), e as versões seguem o
[Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [Não lançado]

## [1.2.0] - 2026-12-26

O Terminal ganha a barra de rolagem, abre sempre do zero e deixa de guardar o texto das abas no disco. O perfil
foi dividido em partes, para um bloqueio do antivírus não derrubar tudo, e o desinstalador só tira o que o
Terminimal instalou. Para atualizar, rode o `instalar.bat` do ZIP novo e escolha **Configuração**.

*English: always-visible scrollbar, a fresh start every time, a profile that survives an antivirus false positive,
and an uninstaller that only removes what Terminimal installed.*

### Adicionado

- `docs/antivirus.md`: o que fazer quando o antivírus bloqueia o perfil, o que mandar ao TI e como
  avisar o fabricante de um alarme falso.
- O instalador, o diagnóstico e o `verificar.bat` reconhecem o bloqueio do antivírus, dizem qual
  arquivo foi barrado e o que fazer, em vez de mostrar o erro cru do PowerShell.
- O `verificar.bat` confere também a barra de rolagem, a abertura do zero e se sobrou conteúdo de
  abas no disco. O relatório traz a versão do Terminimal e a do Windows, e não traz mais o nome do
  computador.
- O plano do desinstalador lista também as abas antigas, as pastas vazias, os dados do Oh My Posh e do
  zoxide e os programas que ficam. As pastas lembradas pelo zoxide entram na cópia em ZIP.
- Mais erros do winget com explicação e próximo passo: arquivo que não bate com o registro, programa em uso,
  política da empresa, reinício pedido e Windows sem suporte. Antes, apareciam só como "erro".
- README com uma ilustração do resultado e a lista dos comandos e dos atalhos. O `LEIA-ME.txt` traz os
  principais.

### Alterado

- Barra de rolagem sempre visível no Terminal. Antes ela ficava escondida.
- Fechar e abrir o Terminal começa numa aba nova e limpa, como no padrão do Windows. Antes ele
  restaurava as abas e o texto da sessão anterior.
- O perfil do PowerShell 7 foi dividido: o `perfil.ps1` carrega `perfil-visual.ps1`,
  `perfil-comandos.ps1`, `perfil-rede.ps1` e `perfil-dados.ps1`, uma parte por vez. Uma parte com
  erro ou bloqueada não derruba as outras.
- O desinstalador tira só os programas que o Terminimal instalou; os que você já tinha ficam. Sem esse
  registro (instalação feita antes da 1.2.0), ele avisa e lista todos.
- Na pergunta sobre remover o Git e o GitHub CLI, apertar Enter agora mantém os dois.
- O plano do desfazer ficou agrupado (Terminal, perfil e arquivos), e os textos longos quebram em linhas
  que cabem na tela.
- Responder não em "Começar?" mostra que nada foi mudado.
- A pergunta sobre o Git diz que o delta mostra também os conflitos de merge.
- Sugestões de comando em cinza mais claro, para dar para ler sobre o fundo grafite.
- A pasta inicial dos perfis Projetos e Trabalho só é definida na primeira instalação. Quem trocou
  a pasta não perde a mudança ao atualizar, e a pasta antiga não é criada de novo.

### Removido

- `ip -Publico`, que consultava o endereço num site de terceiros (api.ipify.org). O `ip` continua
  mostrando os endereços da máquina.

### Corrigido

- O antivírus (visto no Bitdefender) podia bloquear o perfil com "This script contains malicious
  content", e o Terminal abria sem nada do Terminimal. O perfil deixou de usar
  `Invoke-Expression` (no Oh My Posh e no zoxide) e de acessar a internet, os padrões que os
  antivírus mais associam a ataques com PowerShell.
- `jsonclip` mudava o conteúdo: datas passavam para o fuso da máquina e uma lista de um item só perdia os
  colchetes. Agora só os espaços e as quebras de linha mudam.
- O instalador movia backups antigos e cancelava a limpeza da desinstalação antes do "Começar?". Agora,
  ao instalar, nada muda antes da confirmação.
- Sem internet, o instalador tentava baixar a fonte e cada módulo mesmo assim. Agora avisa e segue.
- O resumo do desinstalador dava as opções do Git como pendentes para quem já usava o delta antes.
- Pasta de dados em uso aparecia como apagada; agora o desinstalador diz que ela sai no próximo login.
- O backup semanal inclui o `settings.json` do Terminal Preview e não deixa para trás um ZIP pela metade.
- `deb64` com um texto inválido mostra o que fazer, em vez do erro em inglês. `mkcd` aceita colchetes no
  nome da pasta.
- O aviso de perfil lento diz qual parte demorou.
- Os guias em PDF mostram o título certo na aba do leitor.
- Com um Git anterior ao 2.35, o estilo de conflito `zdiff3` fazia o merge parar com erro. Agora essa opção só
  entra a partir do 2.35.
- Um programa já instalado numa versão mais nova aparecia como erro na instalação.
- O `settings.json` novo é conferido antes de entrar no lugar do seu, e não depois.
- O menu dizia que Desfazer volta à última instalação; ele volta para antes da primeira.

### Segurança

- O conteúdo das abas não fica mais gravado em texto puro na pasta do Windows Terminal. O instalador
  apaga o que as versões anteriores deixaram lá.
- Um nome ou caminho com aspa curva (como em D’Ávila) podia virar código no `local.ps1`, na limpeza do
  próximo login e no teste do perfil. Todos passam por um escape só, que cobre as cinco aspas aceitas.
- A fonte baixada direto do Nerd Fonts vem de uma versão fixa (3.5.1), com o SHA-256 conferido. Antes vinha
  da mais recente, sem conferência.
- O nome e o e-mail do Git não vão mais para o log. Logs das versões anteriores podem ter os dois: apague a
  pasta `scripts\logs` antes de mandar a pasta do Terminimal para alguém.
- A tarefa semanal e a limpeza do próximo login rodam com `RemoteSigned`, e não mais com `Bypass`. A
  tarefa de quem já instalou é ajustada; o dia e a hora não mudam.
- O desinstalador não entra em links: de uma junção ou link simbólico sai só o link.
- O `testar.bat` não roda um `pwsh.exe` que esteja na própria pasta.

## [1.1.0] - 2026-12-22

Primeira versão publicada no GitHub.

### Adicionado

- `desinstalar.bat`: tira tudo o que o Terminimal muda (modo `tudo`) ou só a configuração (modo
  `config`), com uma cópia em ZIP antes de apagar. Devolve o perfil que havia antes, deixa em paz
  um `settings.json` sem o Terminimal, tira o PowerShell 7 da Microsoft Store e deixa para o
  próximo login o que está em uso.
- `verificar.bat`: segundo check no PC, sem mudar nada, com relatório em Markdown e JSON. Também
  roda o instalador e o desinstalador numa pasta temporária, no Windows PowerShell 5.1 e no 7.
- Guias para quem nunca usou um terminal: `docs/como-instalar.md` e `docs/como-desinstalar.md`,
  que vão em PDF no ZIP.
- Kit de identidade visual, inventário, revisão e matriz de QA em `docs/`.
- Repositório no padrão dos outros projetos: README em inglês e em português, licença MIT, guias
  de contribuição e de segurança, formulários de issue, Dependabot e release feita pelo GitHub a
  partir da tag, com `SHA256SUMS.txt` e atestado de origem.

### Alterado

- O projeto passa a se chamar **Terminimal** (antes, Terminal Grafite). Grafite continua sendo o
  nome da paleta e do esquema de cores.
- Atualização a partir da 1.0.0: os atalhos antigos saem do `settings.json` e os backups mudam
  para `%LOCALAPPDATA%\Terminimal` sem perder o desfazer.
- Plano e resumo mais curtos: os programas aparecem numa linha quando estão todos instalados.
- Aviso de conta quando o instalador roda como administrador, e o modo restrito do PowerShell
  (AppLocker ou WDAC) detectado no começo, com mensagem clara.
- Uma chamada a menos ao PowerShell 7 no resumo; o `settings.json` só é gravado quando muda.
- Código comum num lugar só: `scripts/lib/comandos.ps1`, a pasta de módulos e a versão na
  biblioteca.

### Corrigido

- Depois que o próprio Windows Terminal regravava o `settings.json` (ao achar o perfil do Git
  Bash, por exemplo), o instalador e a verificação acusavam o Terminal como pendente para sempre.
  Agora os atalhos ficam na ordem em que estão e os valores padrão que o Terminal acrescenta são
  mantidos.
- Pastas com apóstrofo no caminho: o perfil passa a ser reconhecido.
- A política de scripts do PowerShell 7 era lida com o Bypass que o `.bat` passa ao processo, e
  uma política que bloqueia o perfil nunca aparecia. A política de antes também fica guardada,
  para o desinstalador devolver.
- O `verificar.bat` dependia da pasta `tests`, que não vai no ZIP.
- A data do próximo backup aparecia no formato americano num Windows em inglês.

## 1.0.0 - 2026-12-21

Primeira versão, com o nome Terminal Grafite. Não foi publicada no GitHub.

### Adicionado

- Instalador de um clique (`instalar.bat`) com os modos completa, essencial, config,
  diagnostico e desfazer.
- Programas pelo winget, com nova tentativa e orientação para cada tipo de erro.
- GeistMono Nerd Font pelo Oh My Posh, com download direto do Nerd Fonts como reserva.
- Módulos do PowerShell 7 instalados no lugar certo, mesmo quando o instalador roda no 5.1.
- Funciona aberto de uma aba do PowerShell 7: o Windows PowerShell não herda a pasta de módulos
  do 7 (que escondia comandos como `Get-FileHash` e `Get-ScheduledTask`).
- Junção com o `settings.json` do Windows Terminal que mantém perfis, esquemas e atalhos do
  usuário, aceita comentários e troca um arquivo quebrado por um novo, guardando o antigo.
- Backup antes de qualquer mudança e desfazer que volta para antes da primeira instalação.
- Backup automático semanal da configuração (tarefa agendada, sem perfil e sem admin).
- Testes Pester 5 (arquivos, funções e instalador de ponta a ponta) e CI no GitHub Actions com
  Windows PowerShell 5.1 e PowerShell 7.

[Não lançado]: https://github.com/guilhermehenn/terminimal/compare/v1.2.0...HEAD
[1.2.0]: https://github.com/guilhermehenn/terminimal/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/guilhermehenn/terminimal/releases/tag/v1.1.0
