# Fase 20 · "Gasto por mês" em lista legível

**Estado:** concluída (portão confirmado pelo utilizador a 2026-12-01). Plano aprovado pelo utilizador a 2026-12-01. Pedido do utilizador a 2026-12-01: o gráfico "Gasto por mês" do Painel está confuso (rótulos dos meses sobrepostos, barras coladas) e o utilizador tem dislexia. Escolheu a **opção B**: trocar o gráfico de barras verticais por uma lista de meses com barras horizontais. Blocos A → B. O A é do executor e o B (portão) do revisor e do utilizador.

**Modelo executor (bloco A):** DeepSeek V4.1 Flash 1017. Toca em 2 ficheiros de código, numa só camada (UI), sem dados, rede nem peças partilhadas.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`. Se o working tree não estiver limpo, PARAR e registar no relatório.

## Pré-requisito 0
Nenhum. O P2 ficou concluído e publicado a 2026-12-01 (`add1f7a`).

## 0. Contexto (confirmado a 2026-12-01, main `add1f7a`)
- O Painel (`lib/features/painel/painel_page.dart:394-396`) mostra a secção "Gasto por mês" quando `meses.length > 1`:
  ```dart
  if (meses.length > 1)
    _seccao('Gasto por mês', GraficoMeses(meses: meses)),
  ```
  O `meses` vem de `mesesCompletos(...)` (`lib/domain/estatisticas.dart:187`). É um `List<TotalMes>` (`TotalMes(mes, totalCent, nCompras)`, `lib/domain/estatisticas.dart:48`), com **todos** os meses do período, do mais antigo para o mais recente, incluindo os meses sem compras (`totalCent == 0`). Em "Todo o histórico" são hoje 30 meses (julho de 2024 a dezembro de 2026).
- `_seccao` (`painel_page.dart:444`) já põe o `Card`, o título "Gasto por mês" e o espaçamento. **Não mexer no `painel_page.dart`.**
- O `GraficoMeses` está em `lib/features/estatisticas/grafico_meses.dart`: um `BarChart` do `fl_chart`, com um rótulo por mês e barras de largura fixa 14. Estes são os problemas vistos no telemóvel:
  - com 30 meses, os rótulos sobrepõem-se ("ago.set.out.") e as barras colam-se;
  - o ano ("'24") fica cortado com a letra grande (`reservedSize: 36`);
  - os valores só aparecem num tooltip, ao tocar.
- O modelo visual a seguir é o "Por categoria" do mesmo Painel: `LinhasCategoria` (`lib/features/painel/graficos_painel.dart:310`). Cada linha tem o nome à esquerda, o valor à direita a negrito com algarismos tabulares, e por baixo uma barra fina (`LinearProgressIndicator`) proporcional ao maior valor. A pista dessa barra é `CoresCabaz.of(context).pista` (`lib/core/tema.dart`).
- O `GraficoMeses` só é usado no `painel_page.dart:396`. O `fl_chart` continua a ser usado pelo `GraficoPreco` (Ver artigo), por isso a dependência fica. O `MiniGraficoMeses` do Histórico (`lib/features/historico/grafico_historico.dart`) é outro widget e fica **fora do âmbito**.
- Teste atual: `test/graficos_test.dart:154`, `'GraficoMeses: BarChart e Semantics com os 3 valores'`. Espera um `BarChart` e um único `Semantics` com todos os meses. Tem de ser substituído, porque o comportamento muda por decisão do utilizador (ver T3). O helper `_mostrar` está em `test/graficos_test.dart:13`.
- Regras de UI do `AGENTS.md`:
  - o texto nunca encolhe (decisão 0016): nada de `FittedBox`, `withClampedTextScaling`, `textScaleFactor` nem `maxLines`/`ellipsis` no mês ou no valor;
  - áreas de toque ≥ 48 px;
  - semântica nos controlos;
  - verificar em claro e escuro.

## 1. Decisões (registar em `docs/decisions/0021-gasto-por-mes-em-lista.md` no bloco A)
- **D1.** A secção "Gasto por mês" do Painel passa a ser uma lista, com uma linha por mês. O gráfico de barras verticais sai.
- **D2.** A ordem é do mais recente para o mais antigo: o mês atual fica no topo.
- **D3.** O mês escreve-se por extenso, com o ano e sem abreviaturas nem pontos, com `DateFormat('MMMM y', 'pt_PT')` (já existe como `_mesLongo`). Por exemplo, "dezembro 2026".
- **D4.** Cada linha tem:
  - o mês à esquerda;
  - o valor à direita (`formatarCent`, negrito `w600`, algarismos tabulares);
  - por baixo, uma barra horizontal proporcional ao maior mês, como nas categorias: `LinearProgressIndicator` com `minHeight: 8`, cor `colorScheme.secondary` (a cor das barras atuais) e fundo `CoresCabaz.of(context).pista`.

  Os meses sem compras mostram "0,00 €" e a barra vazia. O texto pode passar a duas linhas com a letra grande, mas não encolhe nem é cortado.
- **D5.** Mostram-se no máximo os 12 meses mais recentes. Se houver mais, aparece por baixo um botão de texto que alterna entre os dois estados:
  - "Ver os N meses" (N = total), que mostra todos;
  - "Ver só os últimos 12", que volta ao estado inicial.

  É estado local do widget (`StatefulWidget`), sem provider. Com 12 meses ou menos, não há botão.
- **D6.** Acessibilidade:
  - cada linha é um só nó de semântica, com o rótulo "dezembro 2026: 312,40 €" (`Semantics(label: ..., excludeSemantics: true)`), e não é tocável;
  - o botão é um `TextButton`, com área de toque ≥ 48 px (a do Material);
  - o `Semantics` global com todos os meses sai.
- **D7.** O nome `GraficoMeses` e o ficheiro mantêm-se, para o `painel_page.dart` não mudar. Atualizar só o comentário `///` da classe. O ficheiro deixa de importar o `fl_chart`.

## 2. Ficheiros afetados
- `lib/features/estatisticas/grafico_meses.dart`: reescrever a classe `GraficoMeses` (D1 a D7). Remover `_mesCurto`, `_ano` e o import do `fl_chart`, que deixam de ser usados.
- `test/graficos_test.dart`: substituir o teste da linha 154 pelos testes de T3. Não mexer nos outros testes do ficheiro.
- `docs/decisions/0021-gasto-por-mes-em-lista.md`: novo, com D1 a D7, o porquê (dislexia e rótulos sobrepostos) e a alternativa recusada (opção A: barras verticais arrumadas).
- `docs/architecture/mapa.md:58`: trocar "`GraficoMeses` e `GraficoPreco` com `fl_chart`" por "`GraficoMeses` (lista dos meses com barras horizontais, decisão 0021) e `GraficoPreco` com `fl_chart`".
- `docs/ESTADO.md` e este ficheiro: marcar o bloco A (ver T5).

## 3. Blocos

### A · Lista dos meses [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-20-A-report.md`. Revisto e aprovado pelo revisor no mesmo dia: format sem alterações, analyze sem problemas, 775 testes a passar e 1 saltado (já o estava). O desvio do T3 está certo (dos 14 meses, os 12 mais recentes vão de março de 2025 a fevereiro de 2026; o plano dizia fevereiro de 2025 por engano). Falta o portão (bloco B).
**Tarefas**
1. **T1.** Ler o `AGENTS.md` (Segurança, Código e UI/UX), este plano por completo e depois os ficheiros da secção 0, nas linhas indicadas. Antes de qualquer grep, usar o graphify (`graphify explain "GraficoMeses"`, `graphify explain "LinhasCategoria"`).
2. **T2.** Reescrever o `GraficoMeses` em `lib/features/estatisticas/grafico_meses.dart`:
   - `StatefulWidget` com `final List<TotalMes> meses` (o construtor fica igual: `const GraficoMeses({super.key, required this.meses})`) e um `bool _todos = false` no estado;
   - a ordem invertida (D2) e, se `!_todos`, só os primeiros 12 depois de inverter (D5);
   - o maior valor calculado sobre **todos** os meses (não só os visíveis), para as barras não mudarem de escala ao carregar no botão; se o maior for 0, as barras ficam vazias (`value: 0`);
   - as linhas: `Column(crossAxisAlignment: CrossAxisAlignment.stretch)`. Em cada linha, `Padding(vertical: 6)`, uma `Row` com `Expanded(Text(mês))`, `SizedBox(width: 8)` e `Text(valor)`, e por baixo `SizedBox(height: 6)` e a barra (`ClipRRect` com raio 4 + `LinearProgressIndicator`), tudo dentro do `Semantics` da D6. Seguir o estilo de `LinhasCategoria`; não reutilizar o `_LinhaTocavel`, que é privado e tocável;
   - o botão (D5) no fim, alinhado à esquerda (`Align(alignment: AlignmentDirectional.centerStart, child: TextButton(...))`), com `setState`;
   - os algarismos tabulares: `const _tabular = [FontFeature.tabularFigures()];` neste ficheiro (o de `graficos_painel.dart` é privado; não o tornar público);
   - nada de `FittedBox`, `withClampedTextScaling`, `maxLines` nem `overflow` (decisão 0016);
   - comentário `///` da classe atualizado; código em inglês ou português como o resto do ficheiro, comentários em pt-PT.
3. **T3.** Em `test/graficos_test.dart`, substituir o teste da linha 154 por um `group('GraficoMeses', ...)` com estes testes:
   - **ordem e texto:** com agosto 2026 (1000), setembro 2026 (0) e outubro 2026 (12345), "outubro 2026" aparece acima de "agosto 2026" (comparar `t.getTopLeft(find.text(...)).dy`). Aparecem `formatarCent(12345)`, `formatarCent(0)` e `formatarCent(1000)`, não há `BarChart` (`findsNothing`) e não há botão "Ver os";
   - **semântica:** `find.bySemanticsLabel('outubro 2026: ${formatarCent(12345)}')` encontra um nó (e o mesmo para setembro, com 0);
   - **mais de 12 meses:** com 14 meses seguidos (janeiro 2025 a fevereiro 2026, valores diferentes de 0):
     - de início aparecem 12 linhas: "fevereiro 2026" sim, "fevereiro 2025" sim, "janeiro 2025" não;
     - aparece o botão "Ver os 14 meses";
     - ao tocar no botão, "janeiro 2025" aparece e o botão passa a "Ver só os últimos 12";
     - ao tocar de novo, "janeiro 2025" volta a não aparecer;
   - **exatamente 12 meses:** não há botão;
   - **letra grande num ecrã estreito:** com `t.view.physicalSize = const Size(320, 900)`, `t.view.devicePixelRatio = 1` (repor com `addTearDown(t.view.reset)`) e `textScaler: TextScaler.linear(2)` (por exemplo no `builder` do `MaterialApp`, com `MediaQuery.of(context).copyWith(textScaler: ...)`):
     - os 3 meses mostram-se sem exceções (`expect(t.takeException(), isNull)`);
     - o `Text` do valor de outubro não tem `maxLines` nem `overflow`.
   - Usar o helper `_mostrar` onde servir e os `TotalMes` como no teste antigo. Não apagar nem enfraquecer outros testes.
4. **T4.** Correr a verificação (secção 4) e o `graphify update .`.
5. **T5.** Documentação:
   - criar `docs/decisions/0021-gasto-por-mes-em-lista.md`;
   - mudar a linha 58 do `mapa.md` (secção 2);
   - neste ficheiro, marcar "A · Lista dos meses [x] (data)" e escrever uma linha de estado;
   - em `docs/ESTADO.md`, pôr na "Fase atual": "Fase 20 · bloco A feito; a seguir o portão (bloco B)".

**Restrições**
- Inspecionar o código existente antes de alterar qualquer ficheiro.
- Proibido alterar ficheiros fora da secção 2, salvo se for indispensável para os critérios de aceitação. Se acontecer, justificar no relatório. Em particular, não mexer em `painel_page.dart`, `graficos_painel.dart`, `grafico_historico.dart` nem `tema.dart`.
- Proibido adicionar ou atualizar dependências (`pubspec.yaml`) e alterar a configuração de build.
- Proibido inventar APIs, métodos ou opções. Na dúvida, parar e registar.
- Cumprir a secção "Segurança" do `AGENTS.md`: nada de `flutter run`, `flutter install` nem `flutter test` com `-d`; sem `git commit`, `push` nem `reset`.
- Se algo no código não bater certo com a secção 0, PARAR, não improvisar e registar no relatório.

**Critérios de aceitação**
1. O `grafico_meses.dart` não importa `package:fl_chart` e não tem `BarChart`, `FittedBox`, `withClampedTextScaling`, `maxLines` nem `overflow`.
2. Os meses aparecem do mais recente para o mais antigo, por extenso e com o ano ("outubro 2026"), com o valor à direita e uma barra por baixo.
3. Com mais de 12 meses, mostram-se 12 e o botão "Ver os N meses" alterna com "Ver só os últimos 12". Com 12 ou menos, não há botão.
4. Cada linha é um nó de semântica "mês ano: valor".
5. A 320 px de largura e com a letra a 200 %, não há exceções de layout.
6. O `painel_page.dart` não foi alterado (`git diff --stat` não o mostra).
7. Os testes de T3 existem e passam. Nenhum outro teste foi apagado, saltado nem enfraquecido.
8. `dart format`, `flutter analyze` (sem avisos) e `flutter test` passam (secção 4).
9. Existem a decisão 0021 e a linha nova no `mapa.md`, e o `ESTADO.md` e este plano estão atualizados.

### B · Portão [x] (2026-12-01; builds web e APK release sem erros, APK instalado com `adb install -r` com `pt.cabazmensal.app` instalado antes e depois; o utilizador confirmou o portão no telemóvel e na web)
Do revisor e do utilizador; o executor não entra aqui.
- O revisor:
  - revê o diff e volta a correr os três comandos;
  - faz os builds web e APK release (`AGENTS.md`, "Portão da fase");
  - instala o APK com `adb install -r`, verificando antes e depois que o `pt.cabazmensal.app` está instalado;
  - abre a web com `flutter run -d chrome --dart-define-from-file=env/local.json`.
- O utilizador vê no telemóvel e na web, em claro e escuro, abaixo e acima de 800 px e com a letra no máximo:
  - Painel com "Todo o histórico": 12 meses, de dezembro de 2026 para trás, e o botão "Ver os 30 meses", que mostra até julho de 2024 e volta atrás;
  - Painel com "Últimos 3 meses": 3 linhas, sem botão;
  - "Este mês": a secção não aparece, como hoje;
  - TalkBack: lê cada mês com o valor de uma vez.
- Depois da confirmação, o revisor atualiza os docs, faz o commit e o push.

## 4. Verificação (bloco A)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```
Nunca comandos sobre o telemóvel.

## 5. Relatório obrigatório
Escrever `docs/planning/fase-20-A-report.md` com:
0. o commit base (saída de `git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. os ficheiros alterados e, se algum estiver fora da secção 2, porquê;
2. os comandos executados, com a **saída real** colada (as últimas linhas de cada um; não resumir com "passou");
3. os critérios de aceitação 1 a 9: cumprido ou não cumprido, um a um;
4. as limitações, dúvidas e desvios ao plano;
5. os bugs encontrados fora do âmbito (não corrigir, só registar).
