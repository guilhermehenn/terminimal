# Matriz de fluxos · QA do Terminimal 1.1.0

Cinco frentes de QA, cada uma com os fluxos possíveis e onde cada fluxo é coberto. "Automático"
são os testes do `testar.bat` (rodam no Windows PowerShell 5.1 e no PowerShell 7 e no CI);
"Verificação" é o `verificar.bat`, que roda no PC de verdade; "Manual" é o que depende de uma
situação que não dá para criar num teste (sem internet, empresa com bloqueio, outro Windows).

## QA 1 · Entrada e opções

| Fluxo | Cobertura | Rodada 1 |
|---|---|---|
| Dois cliques no `instalar.bat` | Manual (menu) | ok |
| `instalar.bat` aberto do Windows PowerShell 5.1 | Automático (repassa opções e código) | lacuna → teste novo |
| `instalar.bat` aberto do PowerShell 7 | Automático + Verificação (pasta de módulos do 7) | ok |
| `instalar.ps1` direto, no 5.1 e no 7 | Automático (todos os testes de ponta a ponta) | ok |
| `-Ajuda` · opção desconhecida · modo que não existe | Automático + Verificação | ok |
| Modo com acento (`diagnóstico`) | Automático | lacuna → teste novo |
| `-Sim` sem `-Modo` (vai para Completa) | Automático | lacuna → teste novo |
| `-Detalhes`, `-SemCor`, saída num arquivo | Automático | lacuna → teste novo |
| ZIP aberto sem extrair | Manual (o `.bat` avisa) | ok |
| Ctrl+C no meio | Manual | ok (código 130) |

## QA 2 · Modos

| Fluxo | Cobertura | Rodada 1 |
|---|---|---|
| Completa numa máquina já pronta | PC real (rodada em 21/12) | ok, 8 s |
| Completa e Essencial na pasta de teste | Automático + Verificação | lacuna → teste novo |
| Só configuração, do zero e de novo (sem mudanças) | Automático + Verificação | ok |
| Diagnóstico: máquina limpa, instalada, aberto do PowerShell 7 | Automático + Verificação | ok |
| Desfazer: uma vez, duas vezes, depois de várias instalações | Automático + Verificação | ok |
| Menu interativo e "Sair" | Manual | ok |

## QA 3 · Windows Terminal

| Fluxo | Cobertura | Rodada 1 |
|---|---|---|
| Sem `settings.json` | Automático | ok |
| `settings.json` vazio | Automático | lacuna → teste novo |
| `settings.json` quebrado | Automático | ok |
| Com comentários, vírgulas sobrando e BOM | Automático | BOM: lacuna → teste novo |
| Formato antigo (`profiles` como lista) e `profiles` sem lista | Automático | sem lista: lacuna → teste novo |
| GUID do PowerShell 7 gerado diferente | Automático | ok |
| Atalhos do usuário com as mesmas teclas | Automático | ok |
| Ids da 1.0.0 (`User.Grafite.*`) e do guia | Automático + Verificação | novo na 1.1.0 → testes |
| Arquivo regravado pelo Terminal (ordem, `"icon": null`) | Automático | ok |
| Terminal Preview ou sem pacote | Manual | ok (mesma junção) |

## QA 4 · Perfil, backup e desfazer

| Fluxo | Cobertura | Rodada 1 |
|---|---|---|
| `$PROFILE` inexistente, vazio, com outro conteúdo, já ligado | Automático + Verificação | ok |
| `-Nome` com apóstrofo; `local.ps1` que já existe | Automático | existente: lacuna → teste novo |
| Backups da 1.0.0 em outra pasta | Automático | novo na 1.1.0 → testes |
| Diagnóstico não mexe nos backups antigos | Automático | novo → teste |
| Desfazer devolve o arquivo idêntico e tira o que foi criado | Automático + Verificação | ok |
| Tarefa de backup: existia ou não; resultado da última execução | Verificação | ok |
| Backup de verdade (ZIP com o perfil) | Verificação (numa cópia) | ok |

## QA 5 · Ambiente Windows

| Fluxo | Cobertura | Rodada 1 |
|---|---|---|
| Pasta com espaço, acento, apóstrofo e `&` | Automático + Verificação | **falha** → corrigido |
| PowerShell 7 da Microsoft Store ou do instalador | Verificação (`Find-TerminimalPwsh`) | ok |
| Documentos no OneDrive | Verificação (`$PROFILE` vem do próprio pwsh) | ok |
| Política Restricted / definida por GPO | Manual (o instalador pergunta ou avisa) | ok |
| Modo restrito (AppLocker/WDAC) | Manual | novo: aviso claro e código 1 |
| Rodando como administrador | Manual | novo: avisa de qual conta é a configuração |
| Sem internet, sem winget, Windows 10, ARM64 | Manual | ok (avisos com o que fazer) |

## Achados da rodada 1

| # | Frente | Achado | Correção |
|---|---|---|---|
| 1 | QA 5 | Numa pasta com apóstrofo, o instalador não reconhecia a linha do `$PROFILE` e o diagnóstico acusava pendência para sempre | Novo reconhecimento (aspas duplas, simples ou sem aspas) + 2 testes |
| 2 | QA 1 | Modo com acento, `-Sim` sem modo, `-Detalhes` e `-SemCor` sem teste | 4 testes novos |
| 3 | QA 2 | Completa e Essencial sem teste na pasta de teste | Teste novo para os dois |
| 4 | QA 3 | `settings.json` vazio, com BOM e `profiles` sem lista sem teste | 3 testes novos |
| 5 | QA 4 | `-Nome` com `local.ps1` existente sem teste | Teste novo |
| 6 | QA 1 | Código de saída do `.bat` sem teste | Teste novo |
| 7 | Eng. | Renomear quebraria quem tem a 1.0.0: atalhos e backups em nomes antigos | Migração automática + testes |

## Rodada 2

Rodou no PC físico (Windows 11 Pro 26H2, PowerShell 5.1.26100 e 7.7.1) em 21/12/2026.

| Etapa | Resultado | Achado |
|---|---|---|
| `testar.bat`, 1ª vez | 166 de 167 nas duas versões | O teste de código morto pedia 3 menções por função; bastam 2 (a definição e um uso). Corrigido no teste. |
| `testar.bat`, 2ª vez | 167 de 167 nas duas versões | — |
| `instalar.bat`, Completa | Terminal pronto em 11 s | Atalhos `User.Grafite.*` trocados e backups da 1.0.0 movidos para `%LOCALAPPDATA%\Terminimal`. |
| `verificar.bat` | 62 ok, 0 avisos, 0 falhas, em 23 s | A próxima execução do backup aparecia no formato americano (`12/28/2026 9:00:00 AM`) num Windows com formato regional em inglês. Agora é sempre `28/12/2026 às 09:00`. |

Resultado: aprovado.

## Rodada 3 · Desinstalador e release

Os cinco QAs refizeram a matriz para o desinstalador e para a release (o ZIP que o usuário final
baixa). Cada fluxo novo ganhou um teste ou uma checagem na verificação.

| Fluxo | Cobertura | Rodada 3 |
|---|---|---|
| `desinstalar.bat` com dois cliques, menu Tudo, Configuração e Sair | Manual (teste real no PC) | a rodar |
| `-Ajuda`, opção desconhecida, modo que não existe, modo com acento | Automático + Verificação | testes novos |
| `desinstalar.bat` repassa as opções e o código de saída | Automático + Verificação | teste novo |
| Computador sem o Terminimal: "Nada para remover", sem criar nada | Automático + Verificação | teste novo |
| Remove o que a instalação pôs e guarda a cópia em ZIP com `LEIA-ME.txt` | Automático + Verificação | teste novo |
| `settings.json` sem nada do Terminimal fica intacto | Automático | teste novo |
| Perfil anterior volta; perfil com outras linhas perde só a do Terminimal | Automático | 2 testes novos |
| Linha no perfil do Windows PowerShell 5.1 (do guia antigo) | Automático | teste novo |
| Modo tudo: módulos, fonte e dados dos programas saem; o resto fica | Automático | teste novo |
| Pastas Projetos e Trabalho: saem só se estiverem vazias | Automático | teste novo |
| Caminho com espaço, acento, apóstrofo e & | Automático + Verificação | teste novo |
| Rodar de novo: "Nada para remover" | Automático + Verificação | teste novo |
| Arquivo em uso sai no próximo login; reinstalar cancela a limpeza | Automático | teste novo |
| Instalar de novo depois de desinstalar | Automático + Verificação | teste novo |
| Programas pelo winget, PowerShell 7 da Microsoft Store, Git só com confirmação | Manual (teste real no PC) | a rodar |
| Tarefa agendada, opções do Git e política de scripts | Manual (teste real no PC) | a rodar |
| Aberto por uma aba do PowerShell 7 (que vai ser removido) | Manual | aviso no plano e no guia |
| Release: rodar de dentro do ZIP sem extrair | Manual (o `.bat` avisa) | ok |
| Release: `verificar.bat` sem a pasta `tests` | Automático (nenhum script usa `tests\`) | falha → corrigida |
| Release: arquivos baixados da internet (Desbloquear, avisos do Windows) | Manual + guias | coberto nos guias |
| Instalação num PC sem nada (depois de desinstalar), seguindo o guia | Manual (teste real no PC) | a rodar |

### Achados da rodada 3

| # | Quem | Achado | Correção |
|---|---|---|---|
| 1 | Eng. + Windows | Pelo `.bat`, o PowerShell 7 herda a política Bypass do processo (variável `PSExecutionPolicyPreference`); o instalador nunca via uma política Restricted de verdade | A consulta lê os escopos e ignora o do processo; teste novo |
| 2 | QA 5 | A política que o instalador muda não ficava guardada, e o desinstalador não teria como devolver | Fica no backup de cada instalação |
| 3 | QA 1 | O `verificar.bat` usava um arquivo de `tests\` e quebraria na release | Exemplo embutido no script; teste que falha se algum script usar `tests\` |
| 4 | Eng. | Código repetido: a correção da pasta de módulos em três scripts e as funções de comando só no instalador | Biblioteca: `Repair-TerminimalPastaModulos`, versão em `Get-TerminimalVersao` e `scripts\lib\comandos.ps1` |
| 5 | QA 4 | A fonte fica aberta pelo próprio Terminal e não pode ser apagada na hora | Limpeza no próximo login (RunOnce do usuário); o instalador cancela se for instalado de novo antes |
| 6 | Windows | O PowerShell 7 da Microsoft Store não sai pelo id do winget | Sai pelo próprio Windows (`Remove-AppxPackage`) |
| 7 | QA 2 | Aberto por uma aba do PowerShell 7, o desinstalador perde a janela quando o PowerShell 7 sai | PowerShell 7 é o último a sair; aviso no plano; o guia manda abrir pelo Explorador |
| 8 | UX | Leigos não sabem o que é "modo", ZIP bloqueado ou aviso do Windows | Guias de instalar e desinstalar com cada tela e cada aviso, em PDF na release |

### Resultado no PC físico (22/12/2026)

| Etapa | Resultado | Achado |
|---|---|---|
| `desinstalar.bat`, modo Tudo, pelo guia | Removido; o PC reiniciou | — |
| `instalar.bat`, Completa, pelo guia, a partir do ZIP | Terminal pronto em 1 min 37 s: 6 de 6 programas, 9 de 9 ferramentas | O resumo mostrou o Windows Terminal como **pendente** |
| `verificar.bat` a partir do ZIP | 66 ok, 1 aviso, 0 falhas, em 29 s; os 23 fluxos passaram, inclusive o desinstalador | O mesmo aviso: "Em dia com esta versão: há diferenças" |

**Achado 9 (Windows).** Num PC zerado, o Git traz o perfil do Git Bash. O Windows Terminal acha o
perfil novo e regrava o `settings.json` do jeito dele: muda a ordem dos atalhos e acrescenta
valores padrão (`iconStyle` e `experimental.rainbowFrame` no tema, `allowEmpty` e `inline` na
pasta do menu). A junção trocava esses objetos inteiros e punha os atalhos no fim, e o resultado
nunca batia com o arquivo: o Terminal ficava "pendente" para sempre. **Correção:** a junção passa a
ser por cima (as chaves do Terminimal mandam, as outras ficam) e os atalhos ficam onde já estavam.
O `settings.json` real desse PC virou o arquivo de teste `tests/dados/settings-regravado.json`, com
dois testes novos. Simulado em Python sobre esse arquivo: em dia e idempotente.

### O que falta

1. `testar.bat`, com os testes novos.
2. `verificar.bat` da versão corrigida: deve dar 0 avisos sem mudar nada, porque a junção nova
   reconhece o `settings.json` como o Terminal o deixou.
