# Mudanças

Todas as mudanças relevantes do Terminimal ficam registradas aqui. O formato segue o
[Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/), e as versões seguem o
[Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [Não lançado]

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

[Não lançado]: https://github.com/guilhermehenn/terminimal/compare/v1.1.0...HEAD
[1.1.0]: https://github.com/guilhermehenn/terminimal/releases/tag/v1.1.0
