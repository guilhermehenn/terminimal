<p align="center">
  <img src="docs/marca/faixa-readme.png" alt="terminimal: the yellow symbol and the name in a terminal font, on a graphite background" width="100%">
</p>

[![CI](https://github.com/guilhermehenn/terminimal/actions/workflows/ci.yml/badge.svg)](https://github.com/guilhermehenn/terminimal/actions/workflows/ci.yml)
[![Latest version](https://img.shields.io/github/v/release/guilhermehenn/terminimal?label=version&color=FFD60A)](https://github.com/guilhermehenn/terminimal/releases/latest)
[![Windows 11](https://img.shields.io/badge/Windows-11-0078D4)](#requirements)
[![PowerShell 5.1 and 7](https://img.shields.io/badge/PowerShell-5.1%20%7C%207-5391FE)](#requirements)
[![MIT license](https://img.shields.io/badge/license-MIT-1C1C1E)](LICENSE)

# Terminimal: Windows 11 terminal setup in one click

**English** · [Português](README.pt-BR.md)

**Terminimal** sets up the Windows 11 terminal in one click: Windows Terminal with the **Grafite**
color scheme, PowerShell 7 with an Oh My Posh prompt, the GeistMono Nerd Font, command
suggestions, shortcuts, command-line tools and a weekly backup of the configuration. The
interface is in Brazilian Portuguese.

The installer shows what it is going to do, asks every question up front and then runs on its
own. Before changing any file it keeps a copy, and `instalar.bat -Modo desfazer` puts everything
back if you don't like the result. To remove everything from the computer, there is
`desinstalar.bat`.

[**Download Terminimal**](https://github.com/guilhermehenn/terminimal/releases/latest/download/terminimal.zip) · [All versions](https://github.com/guilhermehenn/terminimal/releases) · [What changed (in Portuguese)](CHANGELOG.md)

> [!IMPORTANT]
> The scripts are not signed, so Windows may warn you the first time. Before extracting,
> right-click `terminimal.zip` › **Properties** › tick **Unblock** › **OK**. To check the download,
> compare its SHA-256 (`(Get-FileHash terminimal.zip).Hash`) with `SHA256SUMS.txt` on the release
> page.

<p align="center">
  <img src="docs/marca/tela.png" alt="Windows Terminal set up by Terminimal: welcome card, a port test, a file listing with icons and Git status, the prompt with the branch name, suggestions from the history and the scrollbar" width="820">
  <br><sub>Illustration with sample data.</sub>
</p>

## Get started

1. Download **[`terminimal.zip`](https://github.com/guilhermehenn/terminimal/releases/latest/download/terminimal.zip)**,
   unblock it (see above) and extract it: right-click › **Extract All** › **Extract**.
2. In the `terminimal` folder, double-click **`instalar.bat`**.
3. Choose **Completa** (full, the default), answer the questions and confirm.
4. At the end, close every Terminal window and open it again.

Some programs ask for Windows' confirmation during the install: click **Yes**. Anything that
depends on you (your name and e-mail in Git, for example) shows up at the end, with the command
to fix it.

Step-by-step guides for people who never used a terminal, in Portuguese:
[Como instalar](docs/como-instalar.md) and [Como desinstalar](docs/como-desinstalar.md). Both go
in the ZIP as PDF.

## What you get

The commands work in PowerShell 7 tabs. `z`, `lg`, `ll`, `la` and `lt` need their tools, which the full mode installs
(`z` also comes with `essencial`).

| Command | What it does |
|---|---|
| `z <part of the name>`, `zi` | Jumps to a folder you have used before, or lets you pick one from a list. |
| `..`, `...`, `mkcd <folder>` | Goes up one or two folders; creates a folder and enters it. |
| `ll`, `la`, `lt` | Lists files with icons and Git status; with hidden files; as a tree. |
| `g`, `lg` | `git` and `lazygit`. |
| `segue <file>` | Follows a log and colors errors and warnings. |
| `hist <text>` | Searches the whole command history. |
| `testa <server> <port>`, `portas`, `ip`, `dns <name>` | Tests a port, lists the ports this computer listens on, shows its addresses, resolves a name. |
| `jsonclip` | Formats the JSON in the clipboard. |
| `b64`, `deb64`, `epoch`, `uuid` | Encodes and decodes Base64, converts a Unix time into a date, creates a UUID. |
| `which <command>`, `config`, `backup-terminal` | Shows where a command comes from, opens the configuration folder, makes a backup now. |

| Shortcut | What it does |
|---|---|
| `Ctrl+Shift+Z` | Zooms the current pane in and out. |
| `Ctrl+Up`, `Ctrl+Down` | Jumps to the previous or the next command on the screen. |
| `Ctrl+Shift+S` | Saves the text on the screen to a file. |
| `Alt+Shift++`, `Alt+Shift+-` | Splits the pane to the right or down. |
| `Ctrl+Shift+L` | Opens a tab with a ready-made layout of panes. |
| `Ctrl+T`, `Ctrl+R` | Searches files, or the command history, with fzf. |
| `Tab`, `Up`, `Down` | Opens the menu of options; searches the history for what you have already typed. |

## Modes

| Mode | What it does |
|---|---|
| `completa` | Installs what is missing, configures and checks. **Recommended.** |
| `essencial` | The same, without the extra tools (bat, ripgrep, fd, eza, delta, lazygit, jq, fastfetch, GitHub CLI). |
| `config` | Configuration only: theme, profile and Terminal. Installs no programs. |
| `diagnostico` | Only checks what is there and what is missing. Changes nothing. |
| `desfazer` | Puts the Terminal, the profile and the files back as they were before the install. The programs stay. |

Without `-Modo`, the installer shows a menu.

## Options

```
instalar.bat [-Modo <mode>] [-Sim] [-Detalhes] [-SemCor] [-SemGit]
             [-SemBackupAutomatico] [-Nome <name>] [-Ajuda]
```

| Option | What for |
|---|---|
| `-Sim` | Answers "yes" to everything and skips the menu (runs the full mode). |
| `-Detalhes` | Shows the full output of every command (it always goes to the log). |
| `-SemCor` | No colors. The `NO_COLOR` variable does the same. |
| `-SemGit` | Leaves the Git configuration alone. |
| `-SemBackupAutomatico` | Doesn't create the weekly backup task. |
| `-Nome <name>` | Name on the welcome card (default: your Windows user). |
| `-Ajuda` | Shows the help. |

Exit codes: `0` success, `1` failure, `2` unknown option.

## What changes on the computer

| What | Where |
|---|---|
| Programs | Windows Terminal, PowerShell 7, Oh My Posh, Git, zoxide, fzf and, in the full mode, the extra tools. All through `winget`. |
| Font | GeistMono Nerd Font, for your user only. |
| PowerShell 7 modules | Terminal-Icons, PSFzf and CompletionPredictor, for your user only. |
| Configuration | `%USERPROFILE%\.config\terminal\` (profile in parts, prompt theme, backup). Your own tweaks go in `local.ps1` in the same folder; the installer never overwrites it. |
| PowerShell 7 profile | `$PROFILE` gets one line that loads `perfil.ps1`. If it already had something, that is kept in `perfil-anterior.ps1`. |
| Windows Terminal | `settings.json` gets the scheme, the theme, the font, an always-visible scrollbar, the profiles and the shortcuts. Terminal always starts fresh, as Windows does by default, and old tab contents saved on disk are deleted. Your other profiles, schemes and shortcuts stay; only a shortcut that used the same keys as a new one goes. |
| Git (if you agree) | Diffs and merge conflicts with `delta`, in the Terminal colors. Conflicts also show the original version (`zdiff3`), on Git 2.35 or later. |
| Automatic backup (if you agree) | A scheduled task, "Backup do Terminal", every Monday at 9 a.m., with a ZIP in `Documents\Backups\Terminal` (keeps the 10 most recent). |
| Folders | `%USERPROFILE%\Projetos` and `%USERPROFILE%\Trabalho`, used by the profiles with the same names. If you change a profile's folder, yours stays. |

What the installer **never** does: ask for a password, store personal data or tokens, change the
execution policy without asking (and only for your user), turn on Windows `sudo` (it tells you
where to do it) or install anything from outside `winget`, the PowerShell Gallery and the official
Nerd Fonts repository. The font comes from there only when Oh My Posh can't install it, pinned to one
version and checked against its SHA-256. The installer's commands run with your user's permissions:
when a program needs an administrator, Windows itself asks.

Each install's backups are in `%LOCALAPPDATA%\Terminimal\backups\`. Everything in this table comes
out with `desinstalar.bat`. The full list, file by file, is in the
[inventory](docs/inventario.md) (in Portuguese).

## Troubleshooting

| Symptom | What to do |
|---|---|
| "A pasta scripts não está ao lado deste arquivo" | Extract the whole ZIP and run `instalar.bat` from the extracted folder. |
| Windows warns that the file came from the internet | It is the standard warning for downloaded files. Click **Run**. To avoid it, unblock the ZIP before extracting (see the note at the top). |
| winget was not found | Install **App Installer** from the Microsoft Store and run it again. |
| A program did not install | The installer shows why and what to do. Run it again later: what is already done is kept. |
| Icons show as squares | Restart the computer. If the squares are still there, run the full mode again. |
| The prompt did not change | Make sure the tab is **PowerShell 7** (not Windows PowerShell 5.1). Run `instalar.bat -Modo diagnostico`. |
| "running scripts is disabled" | The execution policy blocks the profile. Run the installer again and accept allowing local scripts. |
| "This script contains malicious content" or "O antivírus bloqueou…" | It is an antivirus false positive. Don't turn the antivirus off: follow the [antivirus guide](docs/antivirus.md) (in Portuguese), which has what to send to your IT team. |
| I want it back the way it was | `instalar.bat -Modo desfazer` |
| I want everything off the computer | `desinstalar.bat` (see below) |

Every run writes a log in `scripts\logs\`, with each command and its full output. Your account name
shows up in the paths: check a log before posting it.

## Uninstall

Double-click **`desinstalar.bat`** and choose what to remove. Before deleting anything, it keeps a
copy of what is going away in a ZIP in `Documents\Backups\Terminal`
(`antes-de-desinstalar_<date>.zip`, with a `LEIA-ME.txt` that says where each file came from).

| Mode | What comes out |
|---|---|
| `tudo` | The configuration (below), the programs Terminimal installed, the font and the modules. Git and GitHub CLI come out only if you confirm. **Default.** |
| `config` | The configuration only: the Terminal's look and shortcuts (`settings.json` goes back to the Windows default), the `$PROFILE` line, the `.config\terminal` folder, the installer's backups, the weekly task, the delta options in Git and the `Projetos` and `Trabalho` folders if they are empty. |

```
desinstalar.bat [-Modo <mode>] [-Sim] [-ManterGit] [-Detalhes] [-SemCor] [-Ajuda]
```

Programs you already had stay. That record exists since 1.2.0: if the first install was an earlier
version, the uninstaller says so and lists them all for you to check.

Windows Terminal stays, because it is part of Windows 11, and so do the automatic backup ZIPs. If
the installer had kept a previous PowerShell profile, it goes back in place. A `settings.json`
with nothing from Terminimal is not touched. Files in use (the font open in the Terminal, a loaded
module) go away at the next sign-in; if Terminimal is installed again before that, this cleanup is
cancelled. At the end, the uninstaller asks you to restart the computer.

## Second check

After installing, double-click **`verificar.bat`**. It checks the real install without changing
anything (Terminal, profile, font, modules, each program, Git, the backup task and a test backup
on a copy) and runs the installer and the uninstaller in a temporary folder, on Windows PowerShell
5.1 and PowerShell 7. At the end, it writes a report in `relatorios\verificacao_<date>.md`.

```
verificar.bat [-Rapido] [-Detalhes] [-SemCor] [-Ajuda]
```

`-Rapido` checks only the real install. Exit codes: `0` all good (warnings don't count), `1` some
check failed, `2` unknown option.

## Tests

Double-click **`testar.bat`**. It runs the tests on Windows PowerShell 5.1 and, if present, on
PowerShell 7, and writes the results to `tests\resultado-ps51.*` and `tests\resultado-ps7.*`.
Pester 5 is installed for your user the first time.

| File | What it checks |
|---|---|
| `tests\Arquivos.Tests.ps1` | Encoding (UTF-8 with BOM and CRLF in the `.ps1` files, ASCII in the `.bat` files), syntax, nothing that only exists in PowerShell 7, dead code, valid JSON and, if installed, PSScriptAnalyzer. |
| `tests\Terminimal.Tests.ps1` | The library functions: JSON with comments, the merge with `settings.json` (keeps what is yours, doesn't duplicate, is idempotent, accepts the file as the Terminal rewrites it), winget codes, profile, backup, undo and uninstall helpers. |
| `tests\Instalar.Tests.ps1` | The installer end to end in a test folder: options and exit codes, install from scratch, a second run with no changes, a file with comments, a broken file, a previous profile, undo and diagnosis. |
| `tests\Perfil.Tests.ps1` | The profile in a new PowerShell 7, with a fake Oh My Posh and a fake zoxide: every part, one part blocked by the antivirus, a prompt without `Invoke-Expression` and a path with accents. |
| `tests\Desinstalar.Tests.ps1` | The uninstaller end to end in a test folder: nothing to remove, the ZIP copy, someone else's `settings.json` kept, the previous profile restored, modules and font, a file in use and installing again. |

The end-to-end tests use the `TERMINIMAL_SANDBOX` variable: with it, everything goes to a
temporary folder and nothing in Windows is touched.

On GitHub, `.github/workflows/ci.yml` runs the tests on Windows PowerShell 5.1 and PowerShell 7
and tries the installer (help, a real diagnosis, configuration, a second run, undo) and the
uninstaller on every push.

## Structure

```
instalar.bat            double-click shortcut (calls scripts\instalar.ps1)
desinstalar.bat         removes everything (calls scripts\desinstalar.ps1)
verificar.bat           second check on the PC (calls scripts\verificar.ps1)
testar.bat              runs the tests
config\                 what goes to %USERPROFILE%\.config\terminal
  perfil.ps1            PowerShell 7 profile: loads the parts below
  perfil-visual.ps1     colors, suggestions, prompt and welcome card
  perfil-comandos.ps1   navigation, listing, logs, history and backup
  perfil-rede.ps1       testa, portas, ip and dns
  perfil-dados.ps1      jsonclip, b64, deb64, epoch and uuid
  grafite.omp.json      Oh My Posh theme
  backup.ps1            ZIP backup (used by the scheduled task)
  terminal.json         Windows Terminal template (scheme, theme, profiles, shortcuts)
scripts\
  instalar.ps1          the installer
  desinstalar.ps1       the uninstaller
  verificar.ps1         the second check
  lib\ui.ps1            the terminal interface (banner, steps, questions, summary)
  lib\terminimal.ps1    functions with no screen (tested on their own)
  lib\comandos.ps1      runs programs with a spinner and a log (installer and uninstaller)
tests\                  Pester tests and sample files
docs\                   guides (Markdown and PDF), antivirus, inventory, review, QA matrix and brand
.github\                CI, release, issue forms, Dependabot and the PDF generator
```

### What goes in the release ZIP

`terminimal.zip` (and the identical copy with the version in its name, `terminimal-1.2.0.zip`) is
built by GitHub from the tag, by `.github/workflows/release.yml`. Inside the `terminimal` folder:
the three `.bat` files, `scripts\`, `config\`, `LEIA-ME.txt`, `LICENSE` and the two PDF guides.
Tests, CI and technical docs stay in the repository. Before publishing, the workflow extracts the
ZIP on Windows and runs the installer and the uninstaller in a test folder; then it publishes with
`SHA256SUMS.txt` and a provenance attestation
(`gh attestation verify terminimal-1.2.0.zip -R guilhermehenn/terminimal`).

The `.ps1` files are UTF-8 with BOM and CRLF and run on Windows PowerShell 5.1 and PowerShell 7;
the `.bat` files are ASCII only. `.gitattributes` takes care of line endings.

## Updating from 1.1.0

Download the new ZIP, run `instalar.bat` and choose **Configuração** (it installs no programs). Then
close every Terminal window and open it again. If Terminal was closed during the update, the first
launch may still bring the old tabs back; from the second one on, it starts fresh.

## Coming from 1.0.0 (Terminal Grafite, the old name)

Run `instalar.bat` as usual. On the first run it swaps the old Terminal shortcuts for the
new ones (same keys) and moves the backups to `%LOCALAPPDATA%\Terminimal`. `-Modo desfazer` still
goes back to before the first install.

## Requirements

Windows 11 (almost everything works on Windows 10) and internet to download the programs. No need
to run it as administrator: Windows asks for confirmation when a program needs it.

## Contributing

Problems and ideas go in the [issues](https://github.com/guilhermehenn/terminimal/issues), through
the forms. Before sending code, read [CONTRIBUTING.md](CONTRIBUTING.md). Security issues go
privately: see [SECURITY.md](SECURITY.md).

## License

[MIT](LICENSE). © 2026 Guilherme Henn.
