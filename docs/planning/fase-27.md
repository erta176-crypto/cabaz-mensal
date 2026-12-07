# Fase 27 · Análise do talão no detalhe da compra

**Estado:** concluída (portão confirmado pelo utilizador a 2026-12-07). Plano aprovado a 2026-12-07. Respostas do utilizador: **A em Q1, Q2, Q3, Q4 e Q5** (secção 2). Vem do [`roteiro-ideias-supersave.md`](roteiro-ideias-supersave.md) (ideia 1). Blocos A → B → C, um por conversa. **Sem migração, sem RPC, sem pacote e sem permissões novas.**

**Executor:** DeepSeek V4.1 Flash (A e B). Se o B falhar a revisão, repete-se com GLM 5.3. **Revisor:** Claude Opus.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`; se o working tree não estiver limpo, PARAR e registar no relatório.

**Objetivo:** no detalhe de uma compra, cada artigo mostra se o preço foi bom em comparação com os preços dos 6 meses anteriores ("Bom preço · o mais baixo em 6 meses" ou "Mais caro +N % · mais baixo: …"), e um cartão de resumo diz em quantos artigos o preço foi bom e quanto se poupou em descontos. Um filtro "Mostrar" deixa ver só os de bom preço ou só os mais caros.

## Pré-requisito 0
Nenhum. Não há bugs que bloqueiem esta fase.

## 0. O que existe (confirmado a 2026-12-06, main `f1056af`)

### Dados
- `registos_preco` (`supabase/migrations/20261015000000_fase0.sql:69-79`, mais `apagado_em` e `texto` de fases seguintes): `artigo_id`, `loja_id`, `data` (date), `preco_cent`, `origem` (`talao`, `manual`, `lista`), `texto`. **Não tem `compra_id`**: não se sabe de que compra veio um registo.
- O `preco_cent` de um registo de talão é o preço unitário da linha **antes do desconto** (`'preco_cent': l.linha.precoUnitCent`, `lib/import/taloes/importar_taloes.dart:391`; `x.precoUnit`, `lib/import/analisar_compras.dart:184`). Nos artigos ao peso é o preço por kg (decisão 0018).
- Os registos dos talões eliminados **ficam** e contam no preço atual e na evolução (decisão do utilizador na Fase 15; `docs/planning/notas.md`).
- `linhas_compra.desconto_cent` existe (`fase0.sql:119`). Em nenhuma das 164 compras ativas a `poupanca_cent` difere da soma dos descontos das linhas.

### Dart
- `DetalheCompra` (`lib/features/historico/detalhe_compra.dart:49`) é um `ConsumerWidget` usado no ecrã estreito (`DetalheCompraPage`, `:197`) e no painel do Histórico largo. Mostra loja, data, total, "Poupança: X" (`:79-80`), origem, avisos e as linhas por ordem alfabética (`:131-132`), cada uma com quantidade ou peso, preço unitário (`:135-145`), valor pago e o desconto "-X €" a azul (`:169-173`). Tocar numa linha abre o `DialogoVerArtigo`.
- As linhas vêm do servidor: `linhasCompraProvider(compraId)` (`lib/data/providers.dart:307`, só com rede).
- Os registos de preço de um artigo vêm da cache (funciona sem rede): `registosPrecoProvider(artigoId)` (`lib/data/providers.dart:268`) → `observarRegistos` (`lib/data/local/repositorios_locais.dart:254-261`), sem apagados e por `data` e `criado_em` crescentes. `RegistoPreco` não tem `criadoEm` (`lib/domain/modelos.dart:166-183`).
- `LinhaCompra` (`lib/domain/modelos.dart:358-376`): `artigoId`, `textoOriginal`, `quantidade`, `pesoG`, `precoUnitCent`, `brutoCent`, `descontoCent`, `pagoCent`.
- Escala e tamanho:
  - `medidaDoRegisto(registo, embalagens, nomeDoArtigo)` (`lib/domain/medida.dart:95`): definido à mão → texto do talão → nome do artigo → null;
  - `precoPorMilCent(precoCent, medida)` (`medida.dart:68`);
  - `enum Escala { kg, litro, unidade }` (`lib/features/comparar/comparar_logica.dart:12`), usado assim em `comparar_logica.dart:124-133`.
- Formatos: `formatarCent`, `formatarData`, `formatarPorMedida(precoCent, tipo)` → "3,98 €/kg" (`lib/core/formatos.dart:16,25,38`).
- Cores: `CoresCabaz.ok` ("dentro do limite, poupança", `lib/core/tema.dart:96`) e `colorScheme.error`.
- Testes do detalhe: `test/detalhe_compra_test.dart` (substitui `estatisticasRepositoryProvider`, `lojasProvider` e `artigosProvider`, `:111-115`).

### Números reais (SQL só de leitura, 2026-12-06)
- Linhas das compras dos últimos 6 meses: 783 (50 compras; 43 no Lidl).
- Com ≥ 2 registos do mesmo artigo nos 6 meses antes da compra: **488 (62 %)**; com ≥ 1: 582; com ≥ 3: 414.
- Dessas 488, contra o preço mais baixo da base: 390 igual ou abaixo, 29 até 5 % acima, 69 mais de 5 % acima, 4 a mais do dobro (provavelmente embalagens diferentes; ver D2).
- Contra o último preço: 44 acima, 62 abaixo.

SQL usado (só leitura; não vai para `supabase/verificacao/` porque não há migração):
```sql
-- base de cada linha: registos do mesmo artigo, não apagados, 6 meses antes da compra
select count(*) filter (where n >= 2) base,
       count(*) filter (where n >= 2 and p <= mn) igual_ou_abaixo_min,
       count(*) filter (where n >= 2 and p > mn and p <= mn * 1.05) ate_5pct,
       count(*) filter (where n >= 2 and p > mn * 1.05) mais_5pct
from (
  select l.preco_unit_cent p,
    (select min(r.preco_cent) from registos_preco r where r.apagado_em is null
       and r.artigo_id = l.artigo_id and r.data < c.data and r.data >= c.data - interval '6 months') mn,
    (select count(*) from registos_preco r where r.apagado_em is null
       and r.artigo_id = l.artigo_id and r.data < c.data and r.data >= c.data - interval '6 months') n
  from linhas_compra l join compras c on c.id = l.compra_id
  where c.apagado_em is null and c.data >= current_date - interval '6 months'
    and l.preco_unit_cent is not null
) x;
```
(O SQL não aplica a escala da D2; o Dart aplica.)

## 1. Decisões (registar em `docs/decisions/0023-analise-do-talao.md` no bloco A)

- **D1 · Base de uma linha.** Para uma linha do artigo *a* numa compra do dia *d*: os registos de preço de *a*, não apagados, de **qualquer loja e qualquer origem**, com dia de calendário em `[d − 183 dias, d)`. O dia *d* fica de fora, por isso a própria compra (e outras do mesmo dia) nunca contam. Os dias comparam-se em UTC (`DateTime.utc(ano, mês, dia)`), como no Comparar (bug da Fase 23). Os registos dos talões eliminados contam (não há `compra_id`; é a regra do Ver artigo).
- **D2 · Escala (nunca se misturam escalas; decisão 0018).**
  - Artigo `kg`: a linha precisa de `pesoG` e `precoUnitCent` (já é €/kg); a base são os `precoCent` dos registos (€/kg). Escala `kg`.
  - Artigo `un`: a linha precisa de `precoUnitCent`. A medida da linha é `medidaDoRegisto` de um `RegistoPreco` montado com a loja da compra, `texto = linha.textoOriginal` e `precoCent = linha.precoUnitCent`.
    - Com medida do tipo g ou ml: preço da linha e de cada registo em `precoPorMilCent`; a base fica só com os registos com medida **do mesmo tipo**. Escala `kg` (g) ou `litro` (ml).
    - Sem medida: a base fica só com os registos **sem** medida. Escala `unidade`.
  - Linha sem `artigoId`, sem `precoUnitCent`, ou artigo `kg` sem `pesoG`: estado `semBase`.
- **D3 · Mínimo.** A base precisa de **≥ 2 registos** depois da D2. Com menos, estado `semBase`: a linha não leva etiqueta nem barra (nunca "Bom preço").
- **D4 · Referência** (Q1). É o **preço mais baixo** da base na escala. Em empate, o registo mais recente (o último com esse preço na ordem de `observarRegistos`). A referência guarda preço, loja e data, para o texto.
- **D5 · Estado** (Q2), com `p` = preço da linha na escala e `r` = referência:
  - `bom`: `p ≤ r`;
  - `perto`: `p > r` e `p × 100 ≤ r × 105` (até 5 % acima, em inteiros);
  - `caro`: `p × 100 > r × 105`;
  - percentagem `N = ((p − r) × 100 / r).round()` (inteiro), só em `perto` e `caro`.
- **D6 · Textos de cada linha** (formatos de `lib/core/formatos.dart`):
  - `bom`: ícone `Icons.check_circle`, cor `CoresCabaz.ok`, "Bom preço · o mais baixo em 6 meses";
  - `perto`: ícone `Icons.trending_flat`, cor `onSurfaceVariant`, "Perto do mais baixo (+N %)";
  - `caro`: ícone `Icons.arrow_upward`, cor `colorScheme.error`, "Mais caro +N % · mais baixo: <preço> no <loja> a <data>". O preço vai na escala: `formatarCent` (unidade), "X €/kg" (`kg` de artigo ao peso: `formatarPorMedida(r, TipoMedida.g)`) ou `formatarPorMedida` (litro e kg de embalagem). Loja eliminada: "noutra loja";
  - `semBase`: nada.
  - Barra vertical de 4 px à esquerda só em `bom` (cor `ok`) e `caro` (cor `error`). A cor nunca é a única marca: há sempre ícone e texto.
- **D7 · Resumo** (cartão no topo, por baixo do total; Q5):
  - `M` = linhas com estado ≠ `semBase`; `B` = `bom`; `C` = `caro`;
  - `M ≥ 1`: "Bom preço em B de M artigos", com uma barra de progresso B/M (só visual: o texto já diz tudo) e, se `C ≥ 1`, "Mais caro em C";
  - `M = 0`: "Ainda sem preços anteriores para comparar.";
  - "Poupaste X em descontos" quando `compra.poupancaCent > 0` (substitui "Poupança: X" da linha 80).
- **D8 · Filtro "Mostrar"** (Q3): só aparece com `M ≥ 1`. Opções "Todos (N)", "Bom preço (B)", "Mais caro (C)". Por omissão "Todos". A ordem das linhas continua alfabética. A "Soma das linhas" conta **sempre** todas as linhas, com qualquer filtro.
- **D9 · Sem rede.** As linhas já precisam de rede (sem mudança). Os registos vêm da cache. Enquanto algum `registosPrecoProvider` ainda não tem valor, as linhas aparecem sem análise e o resumo não aparece (sem indicador extra).
- **D10 · O que não muda:** servidor, repositórios, `providers.dart`, cache, sincronização, cópia JSON, Comparar, Ver artigo. A lógica é pura (sem Flutter nem rede) e reutiliza `medidaDoRegisto`, `precoPorMilCent` e `Escala`.

## 2. Perguntas respondidas (2026-12-07: A em todas)
As decisões D1 a D10 já seguem as respostas A. O executor não as muda.

**Q1 · Contra que preço se compara?**
- Opção A — O mais baixo dos 6 meses anteriores, em qualquer loja. Vantagem: "Bom preço" quer dizer uma coisa clara; com os números atuais, 390 de 488 linhas (80 %) ficam "Bom preço". Desvantagem: um preço de promoção antigo faz parecer caro o preço normal.
- Opção B — O último preço desse artigo (qualquer loja). Vantagem: diz "subiu ou desceu desde a última vez" (44 subiram, 62 desceram). Desvantagem: não diz se foi bom, só se mudou.
- Opção C — A média dos 6 meses. Vantagem: suaviza promoções. Desvantagem: mais difícil de explicar numa linha.
- **Recomendação: A.** É a base mais fácil de dizer por extenso, e o texto da linha mostra-a.

**Q2 · A partir de quanto é "Mais caro"?**
- Opção A — Mais de 5 % acima do mais baixo (69 linhas, 14 %), com o estado "Perto do mais baixo" entre 0 e 5 % (29 linhas). Vantagem: diferenças de cêntimos não assustam. Desvantagem: três estados em vez de dois.
- Opção B — Qualquer cêntimo acima (98 linhas, 20 %). Vantagem: só dois estados. Desvantagem: muitos avisos por 1 ou 2 cêntimos.
- **Recomendação: A.**

**Q3 · Filtro das linhas**
- Opção A — Um menu "Mostrar" (Todos / Bom preço / Mais caro), como os filtros que já existem. Vantagem: chega rápido aos mais caros num talão grande. Desvantagem: um controlo a mais.
- Opção B — Sem filtro; o resumo diz quantos são. Vantagem: ecrã mais simples. Desvantagem: num talão de 30 linhas é preciso rolar para os achar.
- **Recomendação: A.**

**Q4 · Janela**
- Opção A — 6 meses (183 dias), como os preços "antigos" do Comparar (decisão 0020, Q3). Vantagem: coerente; 62 % das linhas com base. Desvantagem: artigos comprados 2 vezes por ano ficam sem base.
- Opção B — 12 meses. Vantagem: mais linhas com base. Desvantagem: compara com preços de antes da inflação recente.
- **Recomendação: A.**

**Q5 · Resumo da compra**
- Opção A — Frase "Bom preço em B de M artigos" com barra. Vantagem: lê-se por extenso, sem percentagens. Desvantagem: nenhuma relevante.
- Opção B — "Pontuação 80 %". Vantagem: curta. Desvantagem: percentagem sem base explícita (defeito que não queremos copiar).
- **Recomendação: A.**

## 3. Blocos

### A · Lógica da análise (Dart puro, sem UI) [x] (2026-12-07; revisto: format e analyze sem avisos, 824 testes verdes e 1 saltado, que já o estava; `AnaliseCompra.linhas` é uma lista na ordem das linhas, a alternativa prevista)
**Modelo:** DeepSeek V4.1 Flash — 1 ficheiro novo de lógica pura, 1 de teste e documentação; sem peças partilhadas.

**Ficheiros:**
- novo `lib/features/historico/analise_talao.dart`;
- novo `test/analise_talao_test.dart`;
- novo `docs/decisions/0023-analise-do-talao.md` (D1 a D10 e as respostas Q1 a Q5);
- `docs/architecture/mapa.md` (uma linha para o ficheiro novo).

**Tarefas:**
1. Em `analise_talao.dart`, sem importar Flutter:
   - `enum EstadoPreco { bom, perto, caro, semBase }`;
   - `class Referencia { precoEscalaCent, lojaId, data }` (imutável, `const`);
   - `class AnaliseLinha { estado, escala (Escala?), precoEscalaCent (int?), referencia (Referencia?), percentagem (int?) }`;
   - `class AnaliseCompra { Map<LinhaCompra, AnaliseLinha> porLinha; int comBase; int bons; int caros; }` — ou, se `LinhaCompra` não tiver `==`/`hashCode`, uma `List<AnaliseLinha>` na mesma ordem das linhas recebidas (escolher e dizer no relatório; **não** acrescentar `==` à `LinhaCompra`);
   - `AnaliseCompra analisarCompra({required CompraResumo compra, required List<LinhaCompra> linhas, required Map<String, Artigo> artigos, required Map<String, List<RegistoPreco>> registosPorArtigo})`, que aplica D1 a D5 à letra.
2. Importar `Escala` de `../comparar/comparar_logica.dart` e `medidaDoRegisto`, `precoPorMilCent`, `TipoMedida` de `../../domain/medida.dart`. Não duplicar estas funções.
3. Testes em `test/analise_talao_test.dart`, um por regra, com dados fictícios:
   - D1: registo do próprio dia não conta; registo a 183 dias conta e a 184 não; outra loja conta; registo apagado não chega (o provider já os tira; testar só que a lógica usa o que recebe);
   - D2: artigo `kg`; artigo `un` com medida no texto ("ARROZ 1KG") contra registos de 500 g (compara em €/kg); registos sem medida não entram na base de uma linha com medida, e vice-versa; linha sem `precoUnitCent` → `semBase`;
   - D3: 1 registo → `semBase`; 2 → tem estado;
   - D4: empate no mínimo → o mais recente;
   - D5: `p = r` → `bom`; `r = 100, p = 105` → `perto` com N = 5; `p = 106` → `caro` com N = 6; `p < r` → `bom`;
   - contagens `comBase`, `bons` e `caros`.

**Critérios de aceitação:** todos os testes novos passam; nenhum teste existente mudou; o ficheiro não importa `package:flutter`; os três comandos passam sem avisos.

### B · Detalhe da compra: resumo, marcas e filtro [x] (2026-12-07; revisto: format e analyze sem avisos, 831 testes verdes e 1 saltado, que já o estava. Correção do revisor, a pedido do utilizador: sem rede ou a carregar, a poupança deixava de aparecer; volta a aparecer como "Poupaste X em descontos", com teste que falhava antes)
**Modelo:** DeepSeek V4.1 Flash — 1 ficheiro de UI e o seu teste. Se falhar a revisão, GLM 5.3.

**Ficheiros:**
- `lib/features/historico/detalhe_compra.dart`;
- `test/detalhe_compra_test.dart`;
- `docs/planning/fase-27.md` (marcar o bloco) e `docs/ESTADO.md`.

**Tarefas:**
1. `DetalheCompra` passa a `ConsumerStatefulWidget` (estado do filtro). A API pública (`DetalheCompra({required compra})`) não muda.
2. Quando as linhas chegam: para cada `artigoId` distinto, `ref.watch(registosPrecoProvider(id))`. Se todos tiverem valor, chamar `analisarCompra`; senão, seguir sem análise (D9). Não criar providers novos nem mexer em `providers.dart`.
3. Cartão de resumo (D7) entre o total e a origem; trocar "Poupança: X" por "Poupaste X em descontos".
4. Filtro "Mostrar" (D8) com um `DropdownButton` (ou `DropdownMenu`) do Material com o rótulo "Mostrar", por cima das linhas. Sem chips.
5. Cada linha (D6): ícone + texto do estado no `subtitle`, por baixo do detalhe atual; barra de 4 px à esquerda em `bom` e `caro`. O desconto à direita fica como está.
6. Acessibilidade:
   - cada linha continua a ser **um só nó** de semântica, com o nome, o valor e o texto do estado (ver como a Fase 22 testou o Comparar);
   - a barra de progresso do resumo fica fora da semântica (`ExcludeSemantics`), porque o texto já diz B de M;
   - o texto nunca encolhe nem se corta (decisão 0016): nada de `maxLines`, `ellipsis` ou `FittedBox` nos textos novos; o texto do "Mais caro" pode ocupar 2 linhas;
   - contraste ≥ 4,5:1 do texto colorido nos dois temas (usar as cores do tema; se `ok` ou `error` não chegarem num dos temas, PARAR e registar);
   - o filtro com área de toque ≥ 48 px.
7. Testes de widget em `test/detalhe_compra_test.dart` (substituir `registosPrecoProvider` com registos fictícios; confirmar a assinatura do `overrideWith` das famílias no Riverpod 3.4.3, ou usar um `artigosRepositoryProvider` falso como em `test/ver_artigo_test.dart`):
   - mostra "Bom preço · o mais baixo em 6 meses" numa linha e "Mais caro +N % · mais baixo: …" noutra;
   - linha sem base sem etiqueta;
   - resumo "Bom preço em B de M artigos" e "Ainda sem preços anteriores para comparar." quando M = 0;
   - "Poupaste X em descontos";
   - o filtro "Mais caro" esconde as outras linhas e a "Soma das linhas" não muda;
   - semântica: a linha tem um só nó com nome, valor e estado;
   - tema escuro e largura ≥ 800 px renderizam sem overflow.

**Critérios de aceitação:** os testes antigos do detalhe continuam verdes sem serem enfraquecidos; os novos passam; os três comandos passam sem avisos; nenhum ficheiro fora da lista.

### C · Revisão e portão [x] (2026-12-07; build da web e APK release sem erros, APK instalado com `adb install -r` (a app continua instalada); SQL de verificação em `supabase/verificacao/fase27.sql`; o utilizador viu no Chrome e no telemóvel e confirmou o portão)
**Revisor e utilizador.**
1. Revisor: diff, os três comandos, e `flutter run -d chrome --dart-define-from-file=env/local.json` em claro e escuro, abaixo e acima de 800 px (Histórico largo e detalhe em ecrã próprio).
2. Revisor: escolher 2 compras reais (uma do Lidl recente e uma com artigos ao peso) e comparar 3 linhas de cada com o SQL da secção 0 (mesmo mínimo e mesmo estado, tendo em conta a escala).
3. Builds do portão (`AGENTS.md`): web release e APK release; o revisor ou o utilizador instala por cima com `adb install -r`. **Sem provas com `flutter test` no telemóvel.**
4. Utilizador: abrir 2 ou 3 compras no telemóvel, ler as etiquetas com o TalkBack num talão, e confirmar o portão.

## 4. Impacto
- Ficheiro alterado e partilhado: `detalhe_compra.dart` é usado por `DetalheCompraPage` e pelo Histórico largo (`historico_page.dart`). A API pública não muda.
- Nenhuma peça partilhada da lista do `AGENTS.md` muda (`providers.dart`, repositórios, base local, entidades, migrações).
- `analise_talao.dart` importa `comparar_logica.dart` (só o `enum Escala`).

## 5. Restrições (para o executor)
- Ler `AGENTS.md`, este ficheiro (secções 0, 1 e o bloco atual) e `docs/ESTADO.md`; depois só os ficheiros e as linhas indicados. `graphify explain`/`query` antes de pesquisar.
- Fazer só o bloco atual e só nos ficheiros listados. Proibido alterar ficheiros fora da lista, salvo se for indispensável para os critérios de aceitação (justificar no relatório).
- Não mudar D1 a D10 nem as respostas Q1 a Q5. Se uma parecer errada, dizer no relatório.
- Proibido: pacotes novos, mudanças no `pubspec.yaml`, migrações, `git commit`/`push`/`reset`, mudar de branch, qualquer comando com `-d <telemóvel>`, ids ou valores reais do utilizador no repositório.
- Não inventar APIs. Se um símbolo, campo ou linha não estiver como este plano diz, PARAR e registar.

## 6. Verificação (em cada bloco)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```

## 7. Relatório obrigatório
Escrever `docs/planning/fase-27-<bloco>-report.md` com:
0. commit base (`git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. ficheiros alterados (e porquê, se fora da lista);
2. comandos executados com a saída real colada (não resumir "passou");
3. critérios de aceitação: cumprido / não cumprido, um a um;
4. limitações, dúvidas e desvios ao plano;
5. bugs encontrados fora do âmbito (não corrigir, só registar).
