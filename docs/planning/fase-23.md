# Fase 23 · Três correções pequenas do `notas.md`

**Estado:** concluída (portão confirmado pelo utilizador a 2026-12-01). Plano aprovado pelo utilizador a 2026-12-01. O utilizador escolheu três pontos do `notas.md`:
- o gráfico do preço que perde um dia na mudança para a hora de verão;
- o emoji da categoria "Laticínios";
- a mensagem do PDF sem texto.

Blocos A → B. O A é do executor. O B é do revisor e do utilizador.

**Modelo executor (bloco A):** DeepSeek V4.1 Flash 1017. São 3 correções de poucas linhas, cada uma num ficheiro de `lib/` com o seu teste (6 ficheiros). Não mexe em dados, rede, servidor nem peças partilhadas.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`. Se o working tree não estiver limpo, PARAR e registar no relatório.

## Pré-requisito 0
Nenhum. A Fase 22 ficou concluída a 2026-12-01 (`461b8d5`).

## 0. Contexto (confirmado a 2026-12-01, main `461b8d5`)

### C1 · Gráfico do preço perde um dia na hora de verão
- Em `lib/features/estatisticas/grafico_preco.dart`, linha 62, a posição de cada ponto é:
  `double x(RegistoPreco r) => r.data.difference(inicio).inDays.toDouble();`
- `RegistoPreco.data` vem de `DateTime.parse('AAAA-MM-DD')` (`lib/domain/modelos.dart`, linha 191). É a meia-noite **na hora local**.
- Em Portugal, a hora muda a 29/03/2026. Entre 28/03 e 30/03 passam só 47 horas, e `inDays` dá **1** em vez de **2**. Na mudança de outubro passam 49 horas e `inDays` acerta.
- O fuso desta máquina é `GMT Standard Time` (Lisboa/Londres, com hora de verão). Por isso, o teste do erro falha aqui antes da correção. No CI (UTC) o código antigo não falha, mas o novo passa em qualquer fuso.
- O projeto já conta dias assim, em UTC:
  - `lib/import/taloes/importar_taloes.dart`, linhas 255 a 259;
  - `lib/features/comparar/comparar_logica.dart`, linha 135.
- Testes do gráfico: `test/graficos_test.dart`, `group('GraficoPreco', ...)`, da linha 251 ao fim do ficheiro (291 linhas). Os helpers `_mostrar` (linha 13), `_lojas` (linha 23) e `_registo` (linha 28) já existem. O teste da linha 267 mostra como ler os dados: `t.widget<LineChart>(find.byType(LineChart)).data`.

### C2 · Emoji da categoria "Laticínios"
- Em `lib/export/texto_lista.dart`, linha 36, a lista `_emojis` tem `(['lactic', 'leite', 'ovos', 'queijo', 'iogurt'], '🥛')`.
- O nome normalizado de "Laticínios" é "laticinios", que não contém "lactic". Por isso, `emojiCategoria('Laticínios')` dá `'🛍️'`.
- As cores já têm `'latic'` (`lib/features/estatisticas/cores.dart`, linha 83).
- Teste: `test/importar_ficheiros_test.dart`, `test('emoji por categoria (🛍️ sem correspondência)', ...)`, linhas 447 a 455.

### C3 · PDF sem texto
- `lib/import/taloes/ler_pdfs.dart`, função `lerPdfs` (linhas 15 a 32). Põe o texto de cada PDF em `lidos`. Só um `FormatException` vai para `ilegiveis`, com o motivo `'PDF ilegível'`.
- `textoDoPdf` (`lib/import/taloes/texto_pdf.dart`) escreve uma linha por página, com o texto da página ou `''`. Um PDF digitalizado como imagem não tem texto, por isso dá só mudanças de linha.
- Esse texto vazio segue para `lerTaloes` (`lib/import/taloes/importar_taloes.dart`, linha 136). Lá, `lerTalao` devolve `null` e o motivo fica `'Formato de talão não reconhecido'`.
- O motivo aparece na pré-visualização como `'<ficheiro>: <motivo>'` (`lib/features/importar_exportar/previsualizacao_taloes.dart`, linha 323).
- Teste: `test/taloes/ler_pdfs_test.dart`, com um só teste.
- Hipótese, não confirmada com um PDF real: o `pdfrx` devolve texto vazio (ou nulo) numa página só com imagem. A regra "texto só com espaços" apanha os dois casos.

## 1. Impacto
- `GraficoPreco` só é usado em `lib/features/artigos/ver_artigo.dart` (linha 118), no ecrã Ver artigo. A correção só muda a posição dos pontos no eixo horizontal. A dica, a legenda e a semântica ficam iguais.
- `emojiCategoria` é usado em `lib/export/texto_lista.dart` (lista em texto para o WhatsApp e o PDF) e em `coresCategoria` (`lib/features/estatisticas/cores.dart`, linhas 97 e 105). Os ecrãs com cartões de categoria passam também a mostrar 🥛 para "Laticínios". É o que se quer.
- `lerPdfs` só é usado em `lib/features/importar_exportar/importar_exportar_page.dart` (linha 279). As fotografias não passam por aqui: um OCR vazio continua com "Formato de talão não reconhecido" (fora do âmbito).

## 2. Ficheiros afetados
- `lib/features/estatisticas/grafico_preco.dart`: só a função local `x` (linha 62).
- `lib/export/texto_lista.dart`: só a entrada do 🥛 em `_emojis` (linha 36).
- `lib/import/taloes/ler_pdfs.dart`: `lerPdfs` e o comentário da linha 1.
- `test/graficos_test.dart`: um teste novo no `group('GraficoPreco', ...)`.
- `test/importar_ficheiros_test.dart`: uma linha nova no teste do emoji.
- `test/taloes/ler_pdfs_test.dart`: um teste novo.
- Documentação (T6): este ficheiro, `docs/ESTADO.md` e `docs/planning/notas.md`.

## 3. Blocos

### A · As três correções, cada uma com o seu teste [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-23-A-report.md`. Revisto e no commit `29985a0`.
**Tarefas**
1. **T1.** Ler o `AGENTS.md` (Segurança, Código e Comandos de validação), este plano por completo e depois os ficheiros da secção 0, nas linhas indicadas. Antes de qualquer grep, usar o graphify (`graphify explain "GraficoPreco"`, `graphify explain "emojiCategoria"` e `graphify explain "lerPdfs"`).
2. **T2 · Primeiro os testes, a falhar.** Escrever os 3 testes do T3 a T5 **antes** de mudar `lib/`. Correr `flutter test test/graficos_test.dart test/importar_ficheiros_test.dart test/taloes/ler_pdfs_test.dart --reporter compact` e colar a falha no relatório. Os 3 testes novos têm de falhar. Se algum passar já, PARAR e registar.
3. **T3 · C1, gráfico do preço.**
   - Teste, em `test/graficos_test.dart`, no fim do `group('GraficoPreco', ...)`:
     - nome: `'mudança para a hora de verão: os dias contam certo'`;
     - registos de uma só loja: `_registo('r1', 'l1', DateTime(2026, 3, 28), 199)` e `_registo('r2', 'l1', DateTime(2026, 3, 30), 209)`;
     - esperar `dados.lineBarsData.single.spots.map((s) => s.x)` igual a `[0, 2]`.
   - Correção, em `grafico_preco.dart`, linha 62: contar os dias entre as datas em UTC, com o ano, o mês e o dia de cada uma. Usar o mesmo padrão de `importar_taloes.dart` (linhas 255 a 259):
     ```dart
     double x(RegistoPreco r) => DateTime.utc(r.data.year, r.data.month, r.data.day)
         .difference(DateTime.utc(inicio.year, inicio.month, inicio.day))
         .inDays
         .toDouble();
     ```
     Deixar o `dart format` partir as linhas. Não mudar mais nada no ficheiro.
4. **T4 · C2, emoji "Laticínios".**
   - Teste: no teste do emoji em `test/importar_ficheiros_test.dart`, juntar a linha `expect(emojiCategoria('Laticínios'), '🥛');` a seguir à linha 448.
   - Correção, em `texto_lista.dart`, linha 36: pôr `'latic'` à frente de `'lactic'`. Fica `(['latic', 'lactic', 'leite', 'ovos', 'queijo', 'iogurt'], '🥛')`. Não mudar a ordem das entradas de `_emojis`.
5. **T5 · C3, PDF sem texto.**
   - Teste novo em `test/taloes/ler_pdfs_test.dart`:
     - nome: `'um PDF sem texto (imagem) fica à parte com o motivo certo'`;
     - 2 ficheiros: `a.pdf`, cujo leitor devolve `'\n\n'` (2 páginas sem texto), e `b.pdf`, cujo leitor devolve `'texto 2'`;
     - esperar `r.lidos` só com `('b.pdf', 'texto 2')`;
     - esperar `r.ilegiveis.single.ficheiro` igual a `'a.pdf'`;
     - esperar `r.ilegiveis.single.motivo` igual a `'PDF sem texto (é uma imagem digitalizada)'`.
   - Correção, em `lerPdfs`:
     - depois de ler o texto, se `texto.trim().isEmpty`, juntar `NaoReconhecido(f.nome, 'PDF sem texto (é uma imagem digitalizada)')` a `ilegiveis`;
     - senão, juntar a `lidos` como até agora;
     - o `FormatException` continua a dar `'PDF ilegível'`;
     - na linha 1, o comentário passa a: `/// Lê vários PDFs de talões; os que não abrem ou não têm texto ficam como não reconhecidos.` (se passar dos 80 caracteres, partir em 2 linhas `///`).
6. **T6 · Verificação e documentação.**
   - Correr a verificação (secção 4) e o `graphify update .`.
   - Neste ficheiro: marcar "A · … [x] (data)" e escrever uma linha de estado.
   - Em `docs/ESTADO.md`, pôr na "Fase atual": "Fase 23 · bloco A feito; a seguir a revisão (bloco B)".
   - Em `docs/planning/notas.md`, apagar os 3 pontos resolvidos:
     - "Talões: um PDF sem texto (digitalizado como imagem) …";
     - "Lista em texto (WhatsApp/PDF): `emojiCategoria` procura "lactic" …";
     - "Gráfico do preço (`grafico_preco.dart`): …".

**Restrições**
- Inspecionar o código existente antes de alterar qualquer ficheiro.
- Proibido alterar ficheiros fora da secção 2, salvo se for indispensável para os critérios de aceitação. Se acontecer, justificar no relatório.
- Proibido adicionar ou atualizar dependências (`pubspec.yaml`) e alterar a configuração de build.
- Proibido inventar APIs, métodos ou opções. Na dúvida, parar e registar.
- Não criar helpers partilhados nem mexer em `importar_taloes.dart`, `comparar_logica.dart` nem `cores.dart`. Cada correção fica no seu ficheiro.
- Nenhum teste que já existe é apagado, saltado ou enfraquecido.
- Cumprir a secção "Segurança" do `AGENTS.md`: nada de `flutter run`, `flutter install` nem `flutter test` com `-d`; sem `git commit`, `push` nem `reset`.
- Se algo no código não bater certo com a secção 0, PARAR, não improvisar e registar no relatório.

**Critérios de aceitação**
1. Os 3 testes novos (T3, T4 e T5) falharam antes da correção (saída colada no relatório) e passam depois.
2. `GraficoPreco` com registos a 28/03/2026 e 30/03/2026 põe os pontos em x = 0 e x = 2.
3. `emojiCategoria('Laticínios')` dá `'🥛'`. Os outros casos do teste do emoji não mudam.
4. Um PDF cujo texto só tem espaços ou mudanças de linha fica em `ilegiveis`, com o motivo `'PDF sem texto (é uma imagem digitalizada)'`. O teste antigo de `ler_pdfs_test.dart` continua a passar sem mudanças.
5. `git diff --stat` só mostra os ficheiros da secção 2.
6. `dart format`, `flutter analyze` (sem avisos) e `flutter test` passam (secção 4).
7. Este plano, o `ESTADO.md` e o `notas.md` estão atualizados (T6).

### B · Revisão e portão [x] (2026-12-01; diff revisto, format, analyze e 794 testes a passar e 1 saltado; sem as correções, os 3 testes novos falharam; builds web e APK release feitos; o utilizador confirmou o portão)
Do revisor e do utilizador; o executor não entra aqui.
- O revisor revê o diff e volta a correr os três comandos da secção 4.
- O revisor faz o build web e o build do APK release (comandos do portão no `AGENTS.md`).
- O utilizador instala o APK por cima, com `adb install -r` (nunca desinstalar primeiro), e confirma:
  1. a lista em texto (WhatsApp) mostra 🥛 numa categoria "Laticínios", se existir;
  2. importar um PDF digitalizado (sem texto) mostra "PDF sem texto (é uma imagem digitalizada)", se houver um à mão;
  3. o gráfico de um artigo com registos à volta de 29/03 não tem pontos fora do sítio (só se existir um caso destes nos dados).
- O utilizador confirma o portão. Depois, o revisor:
  - atualiza o `ESTADO.md`;
  - faz o commit e o push.

## 4. Verificação (bloco A)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```
Nunca comandos sobre o telemóvel.

## 5. Relatório obrigatório
Escrever `docs/planning/fase-23-A-report.md` com:
0. o commit base (saída de `git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. os ficheiros alterados e, se algum estiver fora da secção 2, porquê;
2. os comandos executados, com a **saída real** colada (as últimas linhas de cada um; não resumir com "passou"), incluindo a falha dos 3 testes do T2;
3. os critérios de aceitação 1 a 7: cumprido ou não cumprido, um a um;
4. as limitações, dúvidas e desvios ao plano;
5. os bugs encontrados fora do âmbito (não corrigir, só registar).
