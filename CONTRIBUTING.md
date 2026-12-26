# Contributing · Como contribuir

[English](#english) · [Português](#português)

Everyone who takes part follows the [code of conduct](CODE_OF_CONDUCT.md). · Quem participa segue
o [código de conduta](CODE_OF_CONDUCT.md).

## English

Thanks for your interest. Terminimal changes people's terminal, profile and programs, so every
change goes through review and the tests.

### Before you start

- **Found a problem?** Open an issue with the **Problem** form and part of the log
  (`scripts\logs`).
- **Have an idea?** Open an issue with the **Idea** form before writing code, so we agree on the
  behavior before the work.
- **Found a security issue?** Don't open a public issue: see [SECURITY.md](SECURITY.md).

### Code rules

- **Windows PowerShell 5.1 and PowerShell 7.** Nothing that only exists in 7 (`??`, `?.`, `&&`,
  ternary). On dictionaries, use `.get_Keys()`, never `.Keys`.
- **`.ps1` files in UTF-8 with BOM and CRLF; `.bat` files in ASCII and CRLF.** `.editorconfig`
  and `.gitattributes` take care of it; the tests check it.
- **The interface goes through `scripts/lib/ui.ps1`**, the standard library for terminal scripts.
  Don't change it here. Logic with no screen goes in `scripts/lib/terminimal.ps1`, with tests.
- **Interface text in Brazilian Portuguese**, short sentences, active voice. Every warning and
  every error says what to do next.
- **Every change to the computer is in the inventory** (`docs/inventario.md`) and comes out with
  `desinstalar.bat`. Nothing is downloaded from outside winget, the PowerShell Gallery and the
  official Nerd Fonts repository.
- **Text that becomes code** (a path or a name written into a `.ps1`) goes through
  `ConvertTo-TerminimalLiteral`: PowerShell also takes curly quotes as quotes.
- **No secrets** in files, logs or tests: no passwords, tokens or personal data.

### Tests

Double-click `testar.bat`. It runs the Pester tests on Windows PowerShell 5.1 and PowerShell 7.
The end-to-end tests use the `TERMINIMAL_SANDBOX` variable, so nothing in Windows is touched.
Every fixed bug gets a test that fails before the fix and passes after it. Before opening the pull
request, also run `verificar.bat` on a PC with Terminimal installed.

If you change `docs/como-instalar.md` or `docs/como-desinstalar.md`, regenerate the PDFs in
`docs/guias/` with `python .github/scripts/guias_pdf.py` (it needs Python with the `markdown`
package and Chrome or Edge).

### Pull requests

- One change per pull request, with the why in the description.
- Commit messages in the [Conventional Commits](https://www.conventionalcommits.org/) format, in
  Portuguese: `fix(desinstalar): fonte em uso sai no próximo login`.
- Update `CHANGELOG.md` under "Não lançado" (Portuguese is fine; English works too).
- CI has to pass (tests on 5.1 and 7, and the installer and uninstaller in a test folder).
  Pull requests go in with a squash merge.

## Português

Obrigado pelo interesse. O Terminimal mexe no terminal, no perfil e nos programas das pessoas,
então toda mudança passa por revisão e pelos testes.

### Antes de começar

- **Achou um problema?** Abra uma issue com o formulário **Problema** e um trecho do log
  (`scripts\logs`).
- **Tem uma ideia?** Abra uma issue com o formulário **Ideia** antes de escrever código, para
  combinarmos o comportamento antes do trabalho.
- **Achou uma falha de segurança?** Não abra uma issue pública: veja o [SECURITY.md](SECURITY.md).

### Regras do código

- **Windows PowerShell 5.1 e PowerShell 7.** Nada que só existe no 7 (`??`, `?.`, `&&`,
  ternário). Em dicionários, use `.get_Keys()`, nunca `.Keys`.
- **`.ps1` em UTF-8 com BOM e CRLF; `.bat` em ASCII e CRLF.** O `.editorconfig` e o
  `.gitattributes` cuidam disso, e os testes conferem.
- **A interface passa pela `scripts/lib/ui.ps1`**, a biblioteca padrão dos scripts de terminal.
  Não mude ela aqui. Lógica sem tela vai em `scripts/lib/terminimal.ps1`, com testes.
- **Texto da interface em português do Brasil**, frases curtas, voz ativa. Todo aviso e todo erro
  diz o que fazer a seguir.
- **Toda mudança no computador está no inventário** (`docs/inventario.md`) e sai com o
  `desinstalar.bat`. Nada é baixado de fora do winget, da PowerShell Gallery e do repositório
  oficial do Nerd Fonts.
- **Texto que vira código** (um caminho ou um nome gravado num `.ps1`) passa pela
  `ConvertTo-TerminimalLiteral`: o PowerShell também aceita aspas curvas como aspas.
- **Nada de segredos** em arquivos, logs ou testes: nem senhas, nem tokens, nem dados pessoais.

### Testes

Dê dois cliques no `testar.bat`. Ele roda os testes do Pester no Windows PowerShell 5.1 e no
PowerShell 7. Os testes de ponta a ponta usam a variável `TERMINIMAL_SANDBOX`, e nada do Windows é
tocado. Todo erro corrigido ganha um teste que falha antes da correção e passa depois. Antes de
abrir o pull request, rode também o `verificar.bat` num PC com o Terminimal instalado.

Se mudar o `docs/como-instalar.md` ou o `docs/como-desinstalar.md`, gere de novo os PDFs de
`docs/guias/` com `python .github/scripts/guias_pdf.py` (precisa do Python com o pacote
`markdown` e do Chrome ou do Edge).

### Pull requests

- Uma mudança por pull request, com o porquê na descrição.
- Mensagens de commit no formato [Conventional Commits](https://www.conventionalcommits.org/),
  em português: `fix(desinstalar): fonte em uso sai no próximo login`.
- Atualize o `CHANGELOG.md` na seção "Não lançado".
- O CI tem de passar (testes no 5.1 e no 7, e o instalador e o desinstalador numa pasta de
  teste). O pull request entra com squash.
