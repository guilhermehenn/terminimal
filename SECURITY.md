# Security policy · Política de segurança

[English](#english) · [Português](#português)

## English

### Supported versions

| Version | Gets security fixes |
| --- | --- |
| 1.1.x | Yes |
| Earlier | No |

### Reporting a vulnerability

Please don't open a public issue. Use **Security › Report a vulnerability** in this repository
(private vulnerability reporting). Tell us what happens, how to reproduce it, the Terminimal
version and the Windows version.

You'll get a first answer within 7 days. A confirmed vulnerability gets a fix and a new version,
and whoever reported it is credited in the release notes, if they want.

### What counts as a vulnerability

- Terminimal changing something that is not in `docs/inventario.md`, or the uninstaller deleting
  anything outside its list, or following a link out of it.
- Running anything as administrator without Windows asking, or changing the execution policy
  without asking or beyond the current user.
- Downloading or running anything from outside winget, the PowerShell Gallery and the official
  Nerd Fonts repository.
- A crafted file, folder or profile name making Terminimal run another command.
- A password, token or other secret showing up in a log, a backup or a report.

## Português

### Versões que recebem correções

| Versão | Recebe correções de segurança |
| --- | --- |
| 1.1.x | Sim |
| Anteriores | Não |

### Como avisar sobre uma falha

Não abra uma issue pública. Use **Security › Report a vulnerability** neste repositório (relato
privado de vulnerabilidade). Conte o que acontece, como reproduzir, a versão do Terminimal e a do
Windows.

A resposta inicial sai em até 7 dias. Uma falha confirmada ganha correção e uma versão nova, e
quem avisou recebe o crédito na nota da versão, se quiser.

### O que conta como falha de segurança

- O Terminimal mudar algo que não está no `docs/inventario.md`, ou o desinstalador apagar algo
  fora da lista dele, ou seguir um link para fora dela.
- Rodar algo como administrador sem o Windows perguntar, ou mudar a política de execução sem
  perguntar ou além do usuário atual.
- Baixar ou rodar algo de fora do winget, da PowerShell Gallery e do repositório oficial do Nerd
  Fonts.
- Um nome de arquivo, pasta ou perfil preparado fazer o Terminimal executar outro comando.
- Uma senha, um token ou outro segredo aparecer num log, num backup ou num relatório.
