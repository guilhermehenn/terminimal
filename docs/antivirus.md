# Terminimal · Quando o antivírus bloqueia o perfil

O PowerShell mostra um erro como este ao abrir o Terminal, ou o instalador avisa **O antivírus
bloqueou**:

```
ParserError: C:\Users\voce\.config\terminal\perfil.ps1:1
This script contains malicious content and has been blocked by your antivirus software.
```

Antes de rodar um script, o PowerShell pede uma análise ao antivírus do computador (o recurso se chama
AMSI). O antivírus compara o texto do script com padrões comuns em ataques, sem saber para que ele
serve. É um alarme falso, mas quem decide liberar é quem cuida do antivírus.

## O que fazer

1. **Atualize para a 1.2.0 ou mais nova.** Ela tirou do perfil os padrões que mais causam esse
   bloqueio. Baixe o ZIP, rode o `instalar.bat` e escolha **Configuração**.
2. **Veja o que ainda está bloqueado.** Rode `instalar.bat -Modo diagnostico`. Ele diz o nome de cada
   arquivo barrado. Desde a 1.2.0, só os comandos daquele arquivo ficam de fora; o resto funciona.
3. **Peça a análise.** Num computador da empresa, mande esta página ao suporte de TI. No seu
   computador, avise o fabricante do antivírus (abaixo).

Não desligue o antivírus nem tente contornar o bloqueio. Num computador da empresa, liberar ou não é
decisão do TI. Se a resposta for não, apague o arquivo bloqueado em `%USERPROFILE%\.config\terminal`:
o aviso some e o resto do perfil continua.

| Se bloquear | Você fica sem |
|---|---|
| `perfil-visual.ps1` | Cores, sugestões, prompt e cartão de boas-vindas |
| `perfil-comandos.ps1` | `mkcd`, `which`, `config`, `ll`, `la`, `lt`, `segue`, `hist` e `backup-terminal` |
| `perfil-rede.ps1` | `testa`, `portas`, `ip` e `dns` |
| `perfil-dados.ps1` | `jsonclip`, `b64`, `deb64`, `epoch` e `uuid` |
| `script do Oh My Posh` | Só o prompt colorido. Esse script é do Oh My Posh, não do Terminimal |

## Para o suporte de TI

O Terminimal é um projeto de código aberto (licença MIT) que configura o Windows Terminal e o
PowerShell 7 só para o usuário atual.

- **Arquivos:** `%USERPROFILE%\.config\terminal\*.ps1`, em texto legível, sem ofuscação. O código de
  cada um está em [config/](https://github.com/guilhermehenn/terminimal/tree/main/config).
- **Origem:** cada versão é montada pelo GitHub a partir do código público, com `SHA256SUMS.txt` e
  atestado de origem. Para conferir:
  `gh attestation verify terminimal.zip -R guilhermehenn/terminimal`.
- **O que o perfil não faz:** não acessa a internet sozinho, não baixa nem executa código recebido como
  texto, não pede nem guarda senhas e não roda como administrador.
- **O que pode chamar a atenção:** o perfil roda a cada abertura do PowerShell 7 (é uma linha no
  `$PROFILE`); `testa` e `portas` consultam conexões de rede quando a pessoa digita o comando; `b64` e
  `deb64` codificam e decodificam Base64; `jsonclip` e `uuid` usam a área de transferência; `hist`
  procura no histórico de comandos do próprio usuário.
- **Fora do perfil:** o instalador usa o `winget` e grava logs em `scripts\logs`. Se a pessoa aceitar,
  cria a tarefa semanal "Backup do Terminal", que roda o `backup.ps1` no Windows PowerShell com
  `-ExecutionPolicy RemoteSigned` e janela oculta, como usuário comum. O desinstalador só deixa um
  comando para o próximo login (RunOnce do usuário) quando algum arquivo estava em uso. A lista completa do que muda está no
  [inventário](inventario.md).

Se a política permitir, libere os arquivos bloqueados pelo hash, e não a pasta inteira: assim, uma
mudança neles volta a ser analisada. Para listar os hashes no computador:

```powershell
Get-FileHash $HOME\.config\terminal\*.ps1
```

## Avisar o Bitdefender de um alarme falso

O formulário fica em [bitdefender.com/submit](https://www.bitdefender.com/submit/) e, para os produtos
de empresa, em [bitdefender.com/business/submit](https://www.bitdefender.com/business/submit/).
Escolha **False Positive**, anexe o arquivo bloqueado e informe:

- o produto e a versão do Bitdefender;
- o nome da detecção, como aparece nas notificações ou no console;
- uma captura de tela do bloqueio;
- o endereço do projeto: `https://github.com/guilhermehenn/terminimal`.

Outros antivírus têm um formulário parecido; procure por "false positive" no site do fabricante.
