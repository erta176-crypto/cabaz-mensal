# Fase 27b · Desconto no "Mais caro" e contraste do modo escuro

**Estado:** CONCLUÍDA a 2026-12-07 (portão confirmado pelo utilizador). Aprovada a 2026-12-07. Respostas do utilizador: **A em Q1 e Q2** (secção 2). Vem das duas notas do portão da Fase 27 (`notas.md`). Blocos A → B → B-fix → C, um por conversa (o B-fix foi acrescentado na revisão do B, a 2026-12-07, com a resposta A do utilizador). **Sem migração, sem RPC, sem pacotes e sem permissões.**

**Executor:** DeepSeek V4.1 Flash (A e B). Se um bloco falhar a revisão, repete-se com GLM 5.3. **Revisor:** Claude Opus.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`; se o working tree não estiver limpo, PARAR e registar no relatório.

**Objetivo:**
1. Uma linha com desconto compara o **preço pago** (não o de etiqueta) com o mais baixo dos 6 meses, e o texto diz "com desconto".
2. No modo escuro, os cartões e a parte vazia das barras distinguem-se do fundo.

## Pré-requisito 0
Nenhum.

## 0. O que existe (confirmado a 2026-12-07, main `94462c9`)

### Desconto (nota 2)
- A análise compara `linha.precoUnitCent` (preço de etiqueta, antes do desconto) na escala da linha (`lib/features/historico/analise_talao.dart:112`, `:125`, `:145`, `:159`). A base são os `registos_preco`, que também guardam o preço antes do desconto (`importar_taloes.dart:391`).
- `LinhaCompra` tem `quantidade` (nula nos artigos ao peso), `pesoG`, `descontoCent` e `pagoCent` (`lib/domain/modelos.dart:358-376`). O `descontoCent` inclui a parte do desconto da compra repartida pela linha (`importar_taloes.dart:38-50`).
- Caso visto no portão (Lidl, 06/12/2026): "Tomate cherry pera 500 g", 1 un a 2,49 € com −0,70 € (pagos 1,79 €). A app mostra "Mais caro +11 % · mais baixo: 4,50 €/kg no Lidl a 19 set. 2026", mas o pago dá 3,58 €/kg, abaixo do mais baixo.
- Textos dos estados: `_linhaTalao` e `_textoCaro` em `lib/features/historico/detalhe_compra.dart`.
- Não confirmei quantas linhas mudam de estado com esta regra (a ligação ao Supabase não está disponível nesta sessão). Em todo o histórico, 637 de 2149 linhas têm desconto (2026-12-06).

### Contraste no modo escuro (nota 1)
Medido com as cores de `lib/core/tema.dart` (fórmula WCAG):

| Par (modo escuro) | Contraste hoje |
|---|---|
| Texto principal `E4E7EC` / fundo `111418` | 14,90:1 |
| Texto secundário `A9B1BD` / fundo | 8,54:1 |
| Texto secundário / cartão `1A1F27` | 7,65:1 |
| Vermelho `F2B8B5` e verde `6DD58C` / cartão | 9,69:1 e 9,10:1 |
| **Cartão `1A1F27` / fundo `111418`** | **1,12:1** |
| **Pista `2E3642` / cartão** | **1,36:1** |

- O texto já passa o nível AAA (≥ 7:1). O que quase não se vê são os **limites**: o cartão contra o fundo e a parte vazia das barras.
- Causa: a decisão 0016 diz "cartões sem contorno; a sombra de elevação 1 marca o limite". No escuro, a sombra é preta sobre um fundo quase preto e não se vê.
- `cardTheme` em `tema.dart:372-380` (`side` sem contorno). A pista escura é `Cores.contornoEscuro` (`tema.dart:63`, `:145`), que também é `divisorSuave`, `surfaceContainerHighest` e `outlineVariant`.
- `test/tema_test.dart:102-109` exige `forma.side == BorderSide.none` nos dois temas, e `:111-115` exige barras ≥ 3:1 sobre a pista.
- A `pista` é usada em 5 ficheiros: `tema.dart`, `grafico_meses.dart`, `detalhe_compra.dart`, `graficos_painel.dart` e `orcamento_cartao.dart`.

## 1. Decisões (registar no bloco A, na decisão 0023, e no bloco B, numa decisão nova 0024)

- **D1 · Preço da linha com desconto.** Se `linha.descontoCent > 0`, o preço que se compara é o **pago por unidade**, na mesma escala da D2 da decisão 0023:
  - artigo `kg` com `pesoG > 0`: `(pagoCent × 1000 / pesoG).round()` (€/kg);
  - artigo `un` com `quantidade > 0`: `pagoUnidade = (pagoCent / quantidade).round()`; com medida, `precoPorMilCent(pagoUnidade, medida)`; sem medida, `pagoUnidade`;
  - noutro caso (sem `pesoG`, sem `quantidade` ou 0): fica o preço de etiqueta, como hoje, e a linha **não** conta como "com desconto".
- **D2 · A base não muda:** os registos de preço (preço de etiqueta) dos 183 dias anteriores, como na decisão 0023. O desconto só mexe no preço da própria linha.
- **D3 · Estado e percentagem:** as regras da D5 da decisão 0023, aplicadas ao preço da D1.
- **D4 · Textos** (só quando a linha conta como "com desconto"):
  - `bom`: "Bom preço com desconto · o mais baixo em 6 meses";
  - `perto`: "Perto do mais baixo com desconto (+N %)";
  - `caro`: "Mais caro +N % com desconto · mais baixo: <preço> no <loja> a <data>".
  - Sem desconto, os textos ficam como estão.
- **D5 · Contraste do modo escuro** (Q2; só no escuro, o claro não muda):
  - cartões com contorno de 1 px na cor nova `Cores.contornoCartaoEscuro = Color(0xFF4A5462)` (2,41:1 com o fundo, 2,16:1 com o cartão);
  - pista escura nova `Cores.pistaEscura = Color(0xFF3A4350)` (1,65:1 com o cartão), só na `pista` de `CoresCabaz.escuro`. A `Cores.contornoEscuro` não muda (continua nos divisores e no `outlineVariant`);
  - as barras continuam ≥ 3:1 sobre a pista nova: verde 5,50:1, vermelho 5,86:1, âmbar 5,48:1.

## 2. Perguntas respondidas (2026-12-07: A em Q1 e Q2)
As decisões D1 a D5 já seguem as respostas A. O executor não as muda.

**Q1 · Desconto e "Mais caro"**
- Opção A — Comparar o preço pago e dizer "com desconto" no texto (D1 a D4). Vantagem: diz se pagaste bem, que é o que interessa; o tomate passa a "Bom preço com desconto". Desvantagem: a base continua a ser preço de etiqueta, por isso uma linha com desconto fica um pouco favorecida face às compras antigas.
- Opção B — Manter o preço de etiqueta e acrescentar uma segunda linha "Com o desconto: 3,58 €/kg". Vantagem: não muda o estado. Desvantagem: o tomate continua a dizer "Mais caro", e a linha fica mais longa.
- **Recomendação: A.**

**Q2 · Onde dar mais contraste no modo escuro**
- Opção A — Contorno de 1 px em todos os cartões e pista mais clara, só no tema escuro (D5). Vantagem: corrige a causa (a sombra não se vê no escuro) em todos os ecrãs de uma vez. Desvantagem: muda o aspeto de todos os cartões no escuro e acrescenta uma exceção à decisão 0016 ("sem contorno") só para o escuro.
- Opção B — Cartões mais claros no escuro (`252C36`, 1,31:1 com o fundo), sem contorno. Vantagem: fica igual à decisão 0016. Desvantagem: ganha pouco (de 1,12 para 1,31) e o texto secundário desce de 7,65 para 6,51:1.
- Opção C — Só no detalhe da compra (contorno no cartão do resumo e pista mais clara na barra). Vantagem: não mexe nos outros ecrãs. Desvantagem: os outros cartões do escuro continuam com o mesmo problema.
- **Recomendação: A.**

## 3. Blocos

### A · Desconto na análise do talão [x]
**Modelo:** DeepSeek V4.1 Flash — 2 ficheiros de código e os seus testes; sem peças partilhadas.

**Ficheiros:**
- `lib/features/historico/analise_talao.dart`;
- `test/analise_talao_test.dart`;
- `lib/features/historico/detalhe_compra.dart` (só os textos da D4);
- `test/detalhe_compra_test.dart`;
- `docs/decisions/0023-analise-do-talao.md` (secção nova "Alteração da Fase 27b" com D1 a D4 e Q1);
- `docs/planning/fase-27b.md` (marcar o bloco).

**Tarefas:**
1. **Primeiro o teste que falha** (`test/analise_talao_test.dart`): o caso do tomate, com dados fictícios. Artigo `un` "Tomate cherry 500 g"; registos de 225 e 230 cêntimos (500 g → 450 e 460 €/kg); linha com `quantidade: 1`, `precoUnitCent: 249`, `descontoCent: 70`, `pagoCent: 179`. Esperado: `bom`, `precoEscalaCent` 358, `comDesconto` true. Correr e mostrar no relatório que falha antes da alteração.
2. Em `AnaliseLinha`, campo novo `final bool comDesconto` (por omissão `false`).
3. Em `_analisarLinha`, aplicar a D1 ao preço da linha, depois de decidida a escala e a medida. A base (D2) não muda.
4. Mais testes:
   - artigo `kg` com desconto: `pesoG: 1562`, `pagoCent: 173` → 111 €/kg, `comDesconto` true;
   - artigo `un` com `quantidade: 2` e desconto: o pago divide por 2;
   - artigo `un` com desconto e `quantidade: null`: fica o preço de etiqueta e `comDesconto` false;
   - sem desconto: igual a hoje (os testes que já existem continuam verdes sem mudanças).
5. Em `detalhe_compra.dart`, os textos da D4 quando `analise.comDesconto`. Teste de widget com uma linha com desconto que mostra "Bom preço com desconto · o mais baixo em 6 meses".
6. Atualizar a decisão 0023.

**Critérios de aceitação:** o teste do tomate falhava antes e passa depois; os testes antigos não mudaram; os três comandos passam sem avisos.

### B · Contraste do modo escuro [x]
**Modelo:** DeepSeek V4.1 Flash — o tema e o seu teste. Se falhar a revisão, GLM 5.3.

**Impacto:** `tema.dart` muda o aspeto de todos os cartões e barras no modo escuro (Painel, Histórico, Lista, Artigos, Comparar, Definições, detalhe). O claro não muda.

**Ficheiros:**
- `lib/core/tema.dart`;
- `test/tema_test.dart`;
- novo `docs/decisions/0024-contraste-modo-escuro.md` (D5 e Q2; diz que acrescenta uma exceção à decisão 0016 só no escuro);
- `docs/decisions/0016-aspeto-heroi-com-cor.md` (uma linha no fim: "No escuro, os cartões têm contorno: ver 0024");
- `docs/planning/fase-27b.md` (marcar o bloco).

**Tarefas:**
1. Em `Cores`: `contornoCartaoEscuro = Color(0xFF4A5462)` e `pistaEscura = Color(0xFF3A4350)`.
2. `CoresCabaz.escuro`: `pista: Cores.pistaEscura`.
3. `cardTheme`: no escuro, `side: BorderSide(color: Cores.contornoCartaoEscuro)` (1 px); no claro, `BorderSide.none` como hoje. Ver como `construirTema` sabe o brilho antes de escrever; não inventar parâmetros.
4. `test/tema_test.dart`:
   - o teste `:102-109` passa a exigir `BorderSide.none` no claro e o contorno de 1 px na cor nova no escuro (é a mudança pedida, não um enfraquecimento);
   - teste novo: no escuro, contorno do cartão / fundo ≥ 2,4:1 e pista / cartão ≥ 1,6:1;
   - o teste das barras sobre a pista (`:111-115`) continua igual e tem de passar.
5. Correr todos os testes: algum teste de widget que compare a cor da pista no escuro pode ter de ser revisto; se acontecer, PARAR e registar no relatório antes de mexer.

**Critérios de aceitação:** os contrastes da D5 nos testes; o claro sem mudanças; os três comandos passam sem avisos.

### B-fix · Contorno nos cartões que não usam o `cardTheme` [x]
**Modelo:** DeepSeek V4.1 Flash — 2 ficheiros de UI, os seus 2 testes e 1 decisão; uma só camada, sem peças partilhadas.

**Commit base:** o commit deste plano, a seguir ao bloco B (`533808f`). Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`; se o working tree não estiver limpo, PARAR e registar no relatório.

**Pré-requisito 0 (vem da revisão do B):** o bloco B pôs o contorno de 1 px no `cardTheme`, mas há dois cartões que não passam por ele e ficam sem contorno no escuro:
- os grupos por mês do Histórico: `lib/features/historico/historico_page.dart`, o `DecoratedSliver` com `BoxDecoration` (cerca da linha 357), sem `border`;
- os 3 cartões KPI do Painel ("Compras", "Média por compra", "Poupança"): `lib/features/painel/painel_page.dart`, a função local `cartao` dentro de `_kpis` (cerca da linha 193), cujo `Card(shape: RoundedRectangleBorder(...))` substitui a forma do tema e apaga o contorno.

**Impacto:** só estes dois ecrãs, e só no escuro. `Cores.contornoCartaoEscuro` já existe em `lib/core/tema.dart` (bloco B), que os dois ficheiros já importam. O `tema.dart` não muda.

**Ficheiros:**
- `lib/features/historico/historico_page.dart`;
- `lib/features/painel/painel_page.dart`;
- `test/historico_page_test.dart`;
- `test/painel_page_test.dart`;
- `docs/decisions/0024-contraste-modo-escuro.md` (acrescentar os dois sítios);
- `docs/planning/fase-27b.md` (marcar o bloco).

**Tarefas:**
1. **Primeiro os testes que falham:**
   - nos helpers `abrir` de `test/historico_page_test.dart` (linha 136) e de `test/painel_page_test.dart` (linha 92), parâmetro opcional novo `Brightness brilho = Brightness.light`, usado em `construirTema(brilho, fontesGoogle: false)`. Por omissão fica igual a hoje; os testes que já existem não mudam;
   - Histórico, teste novo: com `brilho: Brightness.dark`, a `decoration` do primeiro `DecoratedSliver` é um `BoxDecoration` com `border` igual a `Border.all(color: Cores.contornoCartaoEscuro)`; com o claro, `border` é `null`;
   - Painel, teste novo: com `brilho: Brightness.dark`, o `Card` antepassado do texto "Média por compra" tem `shape` `RoundedRectangleBorder` com `side` igual a `const BorderSide(color: Cores.contornoCartaoEscuro)` e `borderRadius` `BorderRadius.circular(CoresCabaz.raioKpi)`; com o claro, `side` é `BorderSide.none`;
   - correr os dois ficheiros e mostrar no relatório que os testes do escuro falham antes da alteração.
2. Histórico: no `BoxDecoration` do `DecoratedSliver`, acrescentar `border: tema.brightness == Brightness.dark ? Border.all(color: Cores.contornoCartaoEscuro) : null`. A cor, o raio e as sombras não mudam.
3. Painel: no `RoundedRectangleBorder` da função `cartao`, acrescentar `side: tema.brightness == Brightness.dark ? const BorderSide(color: Cores.contornoCartaoEscuro) : BorderSide.none`. O raio (`raioKpi`) não muda. `tema` já existe no início de `_kpis`.
4. Decisão 0024: na secção "Decisão", uma alínea a dizer que o mesmo contorno se aplica aos grupos por mês do Histórico e aos cartões KPI do Painel, porque não usam o `cardTheme`. Na secção "Testes", uma linha com os dois testes novos.

**Critérios de aceitação:**
- os dois testes do escuro falhavam antes e passam depois;
- no claro, nada muda: os testes que já existem passam sem mudanças, e os testes novos confirmam `null` ou `BorderSide.none` no claro;
- só os 6 ficheiros da lista mudaram;
- os três comandos passam sem avisos.

**Relatório:** `docs/planning/fase-27b-bfix-report.md`, no formato da secção 6.

### C · Revisão e portão [x]
**Revisor e utilizador.**
1. Revisor: diff, os três comandos, builds da web e do APK release, `adb install -r` por cima (confirmar antes e depois que `pt.cabazmensal.app` está instalado).
2. Utilizador: no telemóvel e no Chrome, em modo escuro: Painel, Histórico, detalhe da compra de 06/12 (o tomate deve dizer "Bom preço com desconto") e Lista. Confirmar o portão.

## 4. Restrições (para o executor)
- Ler `AGENTS.md`, este ficheiro (secções 0, 1 e o bloco atual) e `docs/ESTADO.md`; depois só os ficheiros e as linhas indicados. `graphify explain`/`query` antes de pesquisar.
- Fazer só o bloco atual e só nos ficheiros listados. Proibido alterar ficheiros fora da lista, salvo se for indispensável para os critérios de aceitação (justificar no relatório).
- Não mudar D1 a D5 nem as respostas Q1 e Q2.
- Proibido: pacotes novos, mudanças no `pubspec.yaml`, migrações, `git commit`/`push`/`reset`, mudar de branch, qualquer comando com `-d <telemóvel>`, ids ou valores reais do utilizador no repositório.
- Não inventar APIs. Se um símbolo, campo ou linha não estiver como este plano diz, PARAR e registar.

## 5. Verificação (em cada bloco)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```

## 6. Relatório obrigatório
Escrever `docs/planning/fase-27b-<bloco>-report.md` com:
0. commit base (`git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. ficheiros alterados (e porquê, se fora da lista);
2. comandos executados com a saída real colada (não resumir "passou"), incluindo a falha do teste do tomate antes da alteração (bloco A);
3. critérios de aceitação: cumprido / não cumprido, um a um;
4. limitações, dúvidas e desvios ao plano;
5. bugs encontrados fora do âmbito (não corrigir, só registar).
