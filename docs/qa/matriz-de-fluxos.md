# Matriz de fluxos · QA do Terminimal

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

**Conferido depois:** os testes da 1.1.0 passaram no GitHub, no Windows PowerShell 5.1 e no 7, e a
release foi publicada em 22/12/2026.

## Rodada 4 · 1.2.0

Três problemas relatados no uso: Terminal sem barra de rolagem, sessão restaurada ao abrir e perfil
bloqueado por um antivírus (visto no Bitdefender).

| Fluxo | Cobertura | Rodada 4 |
|---|---|---|
| Barra de rolagem: do zero e com `hidden` de antes | Automático + Verificação | testes novos |
| Abrir do zero, com os quatro valores que o Terminal aceita | Automático + Verificação | 4 testes novos |
| Atualizar o `settings.json` real da 1.1.0: só muda a barra e a abertura | Automático + simulação em Python | teste novo; simulação ok |
| Conteúdo de abas no disco é apagado; outros `.txt` da pasta ficam | Automático | testes novos |
| Conteúdo de abas de administrador (arquivo com proteção a mais) | Manual | a rodar no PC |
| Pasta do perfil Projetos trocada pelo usuário | Automático + simulação em Python | testes novos; simulação ok |
| Perfil: todas as partes e todos os comandos | Automático + Verificação | teste novo |
| Uma parte bloqueada pelo antivírus (simulada) não derruba as outras | Automático | teste novo |
| Parte com erro de sintaxe aparece como erro, não como antivírus | Automático | teste novo |
| `perfil.ps1` que não abre é acusado | Automático | teste novo |
| Prompt do Oh My Posh sem `Invoke-Expression`, inclusive com acento no caminho | Automático (programa de mentira) | 3 testes novos |
| `z`, `zi` e registro das pastas no zoxide | Automático (programa de mentira) | 2 testes novos |
| Nenhum comando do perfil executa texto como código ou acessa a internet | Automático | teste novo |
| Máquina com o antivírus: abrir o Terminal com a 1.2.0 | Manual | a rodar |

### Achados da rodada 4

| # | Quem | Achado | Correção |
|---|---|---|---|
| 1 | Windows | O valor `visible` da barra de rolagem recolhe a barra para um traço; só `always` a mantém inteira | `scrollbarState: always` |
| 2 | Windows | O Terminal regrava `persistedWindowLayout` como `persistedLayoutAndContent`; procurar só o nome antigo não corrigiria quem já instalou | O valor passa a ser imposto, qualquer que seja o de antes |
| 3 | Cybersegurança | A restauração gravava o conteúdo das abas em texto puro (`buffer_*.txt` e `elevated_*.txt`), o que pode incluir senhas e dados de clientes | Restauração desligada; o instalador apaga os arquivos |
| 4 | Cybersegurança | O perfil juntava num arquivo só `Invoke-Expression`, consulta a um site de IP, Base64, área de transferência e portas de rede. Somados, parecem um ataque | Sem `Invoke-Expression` e sem site externo; o resto separado por assunto |
| 5 | Suporte | Com o perfil bloqueado, a pessoa via só um erro em inglês, e o diagnóstico mandava reinstalar | Aviso com o nome do arquivo e o próximo passo; `docs/antivirus.md` |
| 6 | QA 1 | Quem trocou a pasta do perfil Projetos perdia a mudança a cada atualização | A pasta só é definida em perfis novos |
| 7 | QA 2 | O comando de teste com `try` em volta faria um erro sem importância parar o perfil no meio | Leitura do último erro, sem `try` |
| 8 | QA 3 | Com acento no nome do usuário, o Oh My Posh escreve o caminho de outro jeito | O perfil acha o script pela pasta de cache; teste novo |

O Bitdefender não informa qual trecho causou o bloqueio, e ele não foi testado aqui. A confirmação sai
do teste numa máquina com ele.

## Rodada 5 · Revisão completa da 1.2.0

Design, código, segurança e arquivos do projeto, revistos antes da publicação. Os achados e as
correções estão em [revisao-1.2.md](../revisao-1.2.md#4-revisão-completa-antes-da-publicação).

| Fluxo | Quem | Cobertura | Rodada 5 |
|---|---|---|---|
| Nome e caminho com aspas curvas, cifrão e crase não viram código | QA 1 | Automático | 9 testes novos |
| Fonte com versão fixa e SHA-256 conferido | QA 1 | Automático (o código) + hash conferido no arquivo real | teste novo; hash ok |
| Nome e e-mail do Git fora do log | QA 1 | Automático | teste novo |
| Tarefa semanal e limpeza do próximo login sem `Bypass` | QA 1 | Automático (o código e o `backup.ps1` com `RemoteSigned`) | testes novos |
| Tarefa de quem já instalou é ajustada sem mudar dia e hora | QA 1 | Manual | a rodar no PC |
| Link dentro da pasta de configuração: o destino fica | QA 2 | Automático | 2 testes novos |
| Programas que já existiam ficam; sem registro, avisa e lista todos | QA 2 | Automático (a regra); a remoção pelo winget é manual | testes novos; a rodar no PC |
| Plano do desinstalador fala de tudo o que sai | QA 2 | Automático | teste novo |
| Pastas lembradas pelo zoxide vão para a cópia em ZIP | QA 2 | Automático | teste novo |
| Desfazer: plano agrupado | QA 2 | Automático | teste novo |
| Sem internet: avisa e segue | QA 2 | Manual | a rodar no PC |
| Linhas do plano em 78 colunas | QA 3 | Automático (textos fixos) + telas desenhadas em Python | teste novo; telas ok |
| `jsonclip` não muda data, número, acento nem lista de um item | QA 3 | Automático | 2 testes novos |
| `deb64` com texto inválido | QA 3 | Automático | teste novo |
| Backup com o Terminal Preview | QA 3 | Automático | teste novo |

### Check final por área

| Quem | O que conferiu | Resultado |
|---|---|---|
| CTO | Risco de atualizar a partir da 1.1.0, volta atrás e dependências externas | ok: a atualização muda só o previsto; o Pester fica na versão 5 |
| Gerente de Produto | O desinstalar cumpre o que promete e nada muda antes da confirmação | ok, com a remoção seletiva a confirmar num PC |
| Especialista em Windows | Tarefa agendada, RunOnce, links, política de execução, Terminal Preview | ok no código; tarefa ajustada a confirmar no PC |
| Engenheiro de Software | Sintaxe, variáveis, parâmetros, código morto, Windows PowerShell 5.1 | ok |
| Designer | Alinhamento, largura e contraste | ok: 78 colunas; sugestão de comando de 2,8 para 4,1 |
| UX/UI | Textos do plano, perguntas, padrão seguro no Enter, mensagens de saída | ok |
| Cybersegurança | Texto que vira código, downloads, dados pessoais em log, permissões, workflows | ok; assinatura de código fica para uma versão futura |
| Suporte | Relatório com versão, mensagens com próximo passo, guia do antivírus | ok |
| QA 1 | Entrada, opções e segurança | ok no que roda aqui; testes no Windows a rodar |
| QA 2 | Instalar, atualizar, desfazer e desinstalar | ok no que roda aqui; testes no Windows a rodar |
| QA 3 | Perfil, comandos, telas e backup | ok no que roda aqui; testes no Windows a rodar |

"No que roda aqui" quer dizer análise de sintaxe e de variáveis, simulações em Python e leitura do
código. Os testes do Pester rodam no `testar.bat` e no CI.

## Rodada 6 · Última revisão antes da publicação

Comparação com o que está publicado (1.1.0) e uma passada por área, agora também com dados, APIs, marketing e
buscadores. Os achados e as correções estão em
[revisao-1.2.md](../revisao-1.2.md#última-revisão-no-dia-da-publicação).

| Fluxo | Quem | Cobertura | Rodada 6 |
|---|---|---|---|
| Oito códigos do winget que caíam em "erro" | QA 1 | Automático + tabela oficial da Microsoft | 8 casos novos; tabela ok |
| Cada resultado do winget tem uma dica com próximo passo | QA 1 | Automático | 2 resultados novos |
| Programa que já existia ou cuja instalação falhou não entra no registro do desinstalador | QA 4 | Automático (o registro); com o winget é manual | teste novo; a rodar no PC |
| Git anterior ao 2.35 não recebe `zdiff3` | QA 2 | Automático (a regra) | 5 casos novos |
| `settings.json` novo lido de volta antes de gravar | QA 2 | Automático (o código) | teste novo |
| Atualizar da 1.1.0 e atualizar de novo | QA 3 | Automático + simulação em Python | sem mudança desde a rodada 5 |
| Desfazer e desinstalar | QA 4 | Automático; a remoção pelo winget é manual | textos corrigidos; a rodar no PC |
| README, guias, links, imagens e os dois ZIPs | QA 5 | Conferência por script | ok |

### Check final por área

| Quem | O que conferiu | Resultado |
|---|---|---|
| CTO | Risco, dependências externas e volta atrás | ok: atualizar muda só o previsto, e a 1.1.0 continua disponível |
| Gerente de Produto | O que a pessoa ganha está claro antes de baixar | corrigido: comandos, atalhos e ilustração no README |
| Gerente de Marketing | Mensagem da versão e textos de divulgação | ok: só promessas que o código cumpre |
| Engenheiro de Software | Git antigo, gravação do `settings.json`, código morto | corrigido |
| Engenheiro Frontend | Perfil, prompt, tema e as telas em 78 colunas | ok |
| Designer | Alinhamento do resumo, ilustração e paleta | corrigido o alinhamento |
| UX/UI | Perguntas, menu e nomes das ações | corrigidos Desfazer e a pergunta do Git |
| Especialista em APIs | winget, Oh My Posh, PowerShell Gallery e Nerd Fonts | corrigidos os códigos de saída do winget |
| Engenheiro de Dados | Junção do `settings.json`, idempotência, JSON e acentos | corrigida a ordem de conferir e gravar |
| DBA | Backup, retenção, volta atrás e registro do que foi instalado (não há banco de dados) | corrigido: o programa só entra no registro depois de instalado |
| GitHub e deploy | Workflows, regras, ações fixadas, release imutável, atestado | ok |
| Windows (MVP) | Tarefa agendada, política de execução, Terminal Preview, Windows 10 | ok no código; a confirmar no PC |
| Cybersegurança | Downloads, logs, permissões e o que os documentos públicos revelam | ok |
| SEO | Título, descrição, tópicos, texto alternativo e links | corrigido: título de primeiro nível e imagem descrita |
| 5 QAs | As linhas da tabela acima | ok no que roda aqui; testes no Windows a rodar |

"No que roda aqui" tem o mesmo sentido da rodada 5.
