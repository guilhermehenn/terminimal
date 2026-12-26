# Terminimal 1.2.0 · O que mudou

A 1.2.0 resolve três problemas relatados no uso da 1.1.0: a falta da barra de rolagem, a sessão
restaurada ao abrir o Terminal e o perfil bloqueado por um antivírus (visto no Bitdefender).

| Pedido | Causa | O que mudou |
|---|---|---|
| Não há barra de rolagem | O Terminimal escondia a barra (`scrollbarState: hidden`) | Barra sempre visível |
| O Terminal reabre do mesmo ponto | O Terminimal ligava a restauração da sessão | Abre numa aba nova e limpa, como no padrão do Windows |
| Bitdefender bloqueia o `perfil.ps1` | O arquivo reunia vários padrões comuns em ataques com PowerShell | Os piores saíram; o resto foi separado em partes, e um bloqueio não derruba tudo |

**Falta confirmar com o antivírus.** O Bitdefender não informa qual trecho causou o bloqueio, e ele não foi
testado aqui. A 1.2.0 tira os padrões mais prováveis. Se ainda houver bloqueio, o diagnóstico diz
qual arquivo, e o caminho é a liberação pelo TI ([guia do antivírus](antivirus.md)).

## 1. Barra de rolagem

O Windows Terminal aceita três valores. O padrão, `visible`, recolhe a barra para um traço fino até o
mouse chegar perto. O escolhido foi `always`, que a mantém inteira.

## 2. Fechar e abrir

- O Terminal passa a usar `defaultProfile`, o padrão do Windows: uma aba nova do PowerShell 7, na pasta
  do usuário.
- O valor é imposto na atualização. O próprio Terminal tinha trocado o nome do valor antigo
  (`persistedWindowLayout` virou `persistedLayoutAndContent`), e procurar só o nome antigo não
  corrigiria quem já instalou.
- A restauração gravava o texto das abas no disco, sem proteção, o que podia incluir senhas e dados de
  clientes. O instalador apaga esses arquivos (`buffer_*.txt` e `elevated_*.txt`, na pasta do Terminal).
  Os de abas de administrador podem exigir que ele rode numa aba **PowerShell · admin**.
- O histórico de comandos (seta para cima) continua, como no padrão do Windows.

## 3. Bitdefender

Antes de rodar um script, o PowerShell pede uma análise ao antivírus, que compara o texto inteiro do
arquivo com padrões suspeitos. O `perfil.ps1` da 1.1.0 juntava todos estes:

| O que havia no arquivo | Para que servia | Na 1.2.0 |
|---|---|---|
| `Invoke-Expression` no Oh My Posh | Ligar o prompt | Saiu. O perfil chama direto o script que o Oh My Posh grava |
| `Invoke-Expression` no zoxide | Ligar os comandos `z` e `zi` | Saiu. `z` e `zi` são escritos no próprio perfil |
| Consulta a `api.ipify.org` | `ip -Publico` | Saiu, com a opção. O `ip` continua |
| Portas e conexões de rede | `testa`, `portas`, `ip`, `dns` | Ficam em `perfil-rede.ps1` |
| Base64 e área de transferência | `b64`, `deb64`, `jsonclip`, `uuid` | Ficam em `perfil-dados.ps1` |
| Leitura e filtro do histórico | `hist` e comandos com espaço na frente | Ficam em `perfil-comandos.ps1` |
| Cores, sugestões e cartão | Visual | Ficam em `perfil-visual.ps1` |

O `perfil.ps1` agora só prepara o básico e carrega as quatro partes, uma por vez. Nada foi ofuscado nem
escondido do antivírus: o código continua legível, e cada arquivo é analisado por inteiro.

Quando há bloqueio, o Terminal mostra uma linha com o nome do arquivo. O instalador, o diagnóstico e o
`verificar.bat` dizem o que fazer, em vez de mandar reinstalar.

## 4. Revisão completa antes da publicação

Design, código, segurança e arquivos do projeto foram revistos de novo sobre a 1.2.0. O que apareceu foi
corrigido nesta mesma versão, e cada erro que dá para simular ganhou um teste.

### Segurança

| Gravidade | Achado | Correção |
|---|---|---|
| Média | Um nome ou caminho com aspa curva (D’Ávila) fechava o texto e o resto virava código no `local.ps1`, na limpeza do próximo login e no teste do perfil | Um escape só (`ConvertTo-TerminimalLiteral`), com as cinco aspas que o PowerShell aceita |
| Média | A fonte vinha da versão mais recente do Nerd Fonts, sem conferência | Versão fixa (3.5.1) com o SHA-256 conferido; arquivo diferente é descartado |
| Média | O nome e o e-mail do Git iam para o log que as pessoas mandam para pedir ajuda | O script só pergunta se existem; os valores não passam pelo log |
| Média | A tarefa semanal e a limpeza do próximo login rodavam com `Bypass` e janela oculta, um padrão que antivírus de empresa costuma vigiar | `RemoteSigned`, que basta para um arquivo local. A tarefa de quem já instalou é ajustada |
| Média | O desinstalador dependia de como cada versão do `Remove-Item` trata links | Apaga sem entrar em links |
| Baixa | O `testar.bat` podia rodar um `pwsh.exe` da própria pasta | O `cmd` não procura mais na pasta atual |

### Desinstalador e instalador

| Achado | Correção |
|---|---|
| O modo Tudo tirava também programas que a pessoa já tinha (Git, jq, PowerShell 7) | Cada instalação anota o que instalou; o resto fica. Sem o registro, avisa e lista todos |
| Na pergunta do Git, Enter removia | Enter mantém |
| O plano não falava de abas antigas, pastas vazias e dados do zoxide, que eram apagados | Estão no plano; as pastas lembradas pelo zoxide vão para a cópia |
| O instalador mexia em backups antigos antes do "Começar?" | Ao instalar, nada muda antes da confirmação |
| Sem internet, tentava cada download até desistir | Avisa e segue |
| O resumo dava como pendente o Git de quem já usava o delta | O resumo usa o registro lido no começo |

### Comandos e telas

| Achado | Correção |
|---|---|
| `jsonclip` mudava datas para o fuso da máquina e tirava os colchetes de lista com um item | Só mudam os espaços e as quebras de linha |
| Linhas do plano passavam da tela (o desfazer chegava a mais de 130 colunas) | Quebra em 78 colunas; o desfazer agrupa por assunto |
| O diagnóstico dizia que ia instalar coisas | Textos próprios para o diagnóstico |
| Responder não em "Começar?" fechava sem dizer nada | "Nada foi mudado." |
| O caminho do relatório passava da borda da caixa, e o relatório não dizia a versão | Só o nome do arquivo na caixa; versão do Terminimal e do Windows no relatório |
| O aviso de perfil lento mandava rodar algo que não ajudava | Diz qual parte demorou |
| Sugestão de comando com contraste 2,8 sobre o fundo | Contraste 4,1 |

### Última revisão, no dia da publicação

| Área | Achado | Correção |
|---|---|---|
| APIs | Oito códigos de saída do winget apareciam como "erro", sem o próximo passo | Cada um tem um resultado e uma dica, conferidos com a tabela oficial da Microsoft |
| Engenharia | `zdiff3` num Git anterior ao 2.35 faz o merge parar | A opção só entra a partir do 2.35 |
| Dados | O registro dos programas instalados era gravado antes da instalação. Se o winget respondia "já instalado" ou a pessoa cancelava, o desinstalador podia tirar depois um programa que não era do Terminimal | Cada programa é anotado só depois de instalado de fato |
| Dados | O `settings.json` novo só era conferido depois de gravado | É lido de volta antes; se não der, o arquivo da pessoa fica |
| UX | O menu dizia que Desfazer volta à última instalação | Diz "antes da primeira instalação", que é o que ele faz |
| UX | A pergunta do Git não falava dos conflitos de merge | Pergunta, plano, guias e README dizem |
| Design | "Windows Terminal" passava da coluna no resumo | Alinhado com as outras linhas |
| Produto e marketing | O README não mostrava o resultado nem os comandos | Ilustração, lista de comandos e de atalhos; os principais no `LEIA-ME.txt` |
| SEO | O README não tinha título de primeiro nível, e a imagem do resultado não existia | Título com o assunto da página e texto alternativo na imagem |

## Outras correções

- **Pasta trocada fica.** Quem mudou a pasta do perfil Projetos ou Trabalho perdia a mudança a cada
  atualização, e a pasta antiga era criada de novo. Agora a pasta só é definida em perfis novos.
- **Acento no nome do usuário.** O Oh My Posh escreve o caminho de outro jeito quando há acento
  (`C:\Users\João`). O perfil trata esse caso.
- **`verificar.bat`** confere também a barra, a abertura, o conteúdo de abas no disco e o antivírus.

## O que foi conferido

- A junção com um `settings.json` real da 1.1.0 muda só duas chaves (a barra e a abertura) e, repetida,
  não muda mais nada. Conferido por uma simulação em Python.
- Codificação, sintaxe básica, código morto, links, versão e workflows do GitHub: sem problemas.
- Sintaxe de todos os `.ps1` com a gramática do PowerShell, variáveis e parâmetros de cada função, e as
  telas do plano desenhadas em 78 colunas: sem problemas.
- O SHA-256 da fonte é igual ao publicado pelo Nerd Fonts e ao do arquivo baixado.
- Os testes novos cobrem as três correções e a revisão, com Oh My Posh, zoxide e bloqueio de antivírus
  simulados. **Eles ainda não rodaram no Windows:** rodam no `testar.bat` e no pull request, antes da
  publicação.

## O que falta

1. `testar.bat` no PC e as quatro verificações verdes no pull request.
2. Atualizar com `instalar.bat`, opção Configuração, e abrir o Terminal duas vezes.
3. Numa máquina com o antivírus, rodar `instalar.bat -Modo diagnostico` e ver se ele ainda acusa algo.
4. Numa máquina que não faz falta, conferir o que os testes não alcançam: a fonte baixada direto, a tarefa
   ajustada para `RemoteSigned` e o desinstalador deixando os programas que já existiam.
