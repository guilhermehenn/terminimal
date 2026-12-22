# Revisão da 1.1.0

Revisão feita em 21/12/2026 sobre a 1.0.0, com o projeto rebatizado de Terminimal.
O nome antigo era Terminal Grafite.
O resultado dos testes de QA está em `qa/matriz-de-fluxos.md` e o inventário completo em
`inventario.md`.

## Design e UX/UI

| Achado | Decisão |
|---|---|
| O nome do projeto e o nome do esquema de cores eram o mesmo, e isso confundia nas telas ("sem o Grafite") | O produto passa a se chamar **Terminimal**. **Grafite** continua sendo o nome da paleta e do esquema do Terminal |
| O plano e o resumo listavam os 6 programas um por linha, mesmo com tudo instalado | Uma linha "Programas" quando está tudo certo; só o que falta aparece sozinho |
| Nomes que não cabiam nas colunas quebravam o alinhamento | Regra no guia de interface: encurtar o nome, nunca a coluna |
| A dica do sudo vinha depois da caixa final | Vem antes; a caixa é sempre a última coisa na tela |
| Faltava uma identidade para o GitHub e para os documentos | Kit de identidade visual: símbolo `›_`, logotipo, paleta com contraste medido, tipografia, regras da interface, imagem social |
| Ícones dos perfis do Terminal | Mantidos os do sistema: as pessoas reconhecem o ícone do PowerShell e do Git Bash |

## Engenharia e Windows 11

| Achado | Decisão |
|---|---|
| Funções, ids de atalho, variáveis e a pasta de dados com o nome antigo | Tudo renomeado (`*-Terminimal*`, `User.Terminimal.*`, `TERMINIMAL_SANDBOX`, `%LOCALAPPDATA%\Terminimal`) |
| Quem tem a 1.0.0 ficaria com atalhos duplicados e backups perdidos | Migração: ids antigos saem do `settings.json` e os backups mudam de pasta na primeira execução (o diagnóstico não mexe) |
| Função sem uso na biblioteca | Removida; um teste novo falha se alguma função ficar sem uso |
| Funções sem descrição | Toda função tem uma linha dizendo o que faz (base do inventário) |
| O resumo final perguntava de novo ao PowerShell 7 o que ele já tinha respondido | A resposta é reaproveitada quando nada foi instalado (meio segundo a menos) |
| `settings.json` era regravado mesmo sem mudança, e o Terminal recarregava à toa | Só grava quando há diferença de conteúdo |
| Com AppLocker ou WDAC o PowerShell roda em modo restrito e o instalador quebraria no meio | Detectado no começo, com mensagem clara e código 1 |
| Rodar como administrador com outra conta configura o perfil errado | Aviso no plano dizendo de qual conta é a configuração |
| A verificação também é aberta a partir do PowerShell 7 | Mesma correção da pasta de módulos do instalador |

Itens avaliados e mantidos: a biblioteca `ui.ps1` (padrão compartilhado entre projetos), saída
com `Write-Host` (é interface, não dados), `Set-StrictMode -Version Latest`, `-ExecutionPolicy
Bypass` só no processo do instalador e a tarefa de backup sem privilégio de administrador.

## QA

Cinco frentes (entrada e opções, modos, Windows Terminal, perfil e backup, ambiente Windows)
mapearam 40 fluxos. A rodada 1 achou 1 falha (pasta com apóstrofo) e 9 lacunas de teste; todas
foram corrigidas ou cobertas. Na rodada 2, no PC físico, o `testar.bat` passou 167 de 167 no
5.1 e no 7, e o `verificar.bat` deu 62 ok, 0 avisos e 0 falhas. Os dois ajustes dessa rodada
(contagem do teste de código morto e formato da data do backup) estão em `docs\qa\matriz-de-fluxos.md`.

## Desinstalador, inventário e release

Segunda revisão, no mesmo dia, para entregar o desinstalador, o inventário completo e a release
separada do repositório. O inventário (`inventario.md`) lista cada mudança no computador e como
ela sai. Os achados da engenharia e dos QAs estão na rodada 3 da matriz.

| Decisão | Por quê |
|---|---|
| Um `desinstalar.bat` em vez de só um guia de remoção manual | Remover à mão passa por registro, Agendador de Tarefas, `settings.json` e 14 programas: é fácil errar. O guia manual fica como plano B |
| Modo Tudo como padrão; Git e GitHub CLI só com confirmação | É o que "desinstalar" quer dizer para um leigo, mas o Git costuma ser usado por outros programas |
| O Windows Terminal fica | Faz parte do Windows 11; o `settings.json` volta ao padrão |
| `settings.json` apagado em vez de "limpo" item por item | O Terminal recria o padrão sozinho; limpar item por item deixaria restos do guia antigo e de versões anteriores. A cópia fica no ZIP, e o desfazer continua existindo para quem quer voltar ao que tinha |
| Cópia em ZIP antes de apagar, na mesma pasta dos backups automáticos | Um lugar só para o leigo procurar, e nada é apagado sem cópia |
| Reiniciar no fim do modo Tudo | A fonte e os módulos em uso só saem assim, e os programas tirados do PATH somem de todas as janelas |
| Guias em Claude Docs, Markdown e PDF | Docs para ler e comentar, Markdown para o GitHub, PDF dentro da release para quem baixa |

