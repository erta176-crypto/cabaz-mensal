# Fase 22 · Comparar: uma linha, um nó para o TalkBack

**Estado:** concluída (fecho confirmado pelo utilizador a 2026-12-01). Plano aprovado pelo utilizador a 2026-12-01. Vem do portão do P2 da comparação de preços: "se o TalkBack ler as linhas do Comparar aos pedaços, correção pequena com `MergeSemantics`". O revisor verificou a 2026-12-01, com um teste temporário que mostrou a árvore de semântica, que **cada linha já é um só nó**. O `MergeSemantics` não muda nada. O utilizador escolheu: **sem mudar o ecrã, só um teste que guarda este comportamento**, e fechar o ponto. Blocos A → B. O A é do executor e o B do revisor e do utilizador.

**Modelo executor (bloco A):** DeepSeek V4.1 Flash 1017. Só acrescenta testes a 1 ficheiro, numa só camada, sem dados, rede nem peças partilhadas.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`. Se o working tree não estiver limpo, PARAR e registar no relatório.

## Pré-requisito 0
Nenhum. A Fase 21 ficou concluída a 2026-12-01 (`b3bc24b`).

## 0. Contexto (confirmado a 2026-12-01, main `b3bc24b`)
- O ecrã Comparar é `lib/features/comparar/comparar_page.dart`. Cada oferta é desenhada por `_linhaOferta` (linha 140). É um `InkWell` (linha 201) com:
  - à esquerda, o nome (`Text`) e o subtítulo (`Text.rich`, com um `WidgetSpan` de ícone antes de "Mais barata");
  - à direita, o preço da escala (`precoEscala`) e, se for diferente, o preço pago (`formatarCent(oferta.precoCent)`).
- O `InkWell` só tem `onTap` nas minhas ofertas (com `artigo`). As ofertas online não se tocam (`onTap: null`).
- O que o revisor viu na árvore de semântica (pesquisa "banana" e "atum", com os dados de `test/comparar_page_test.dart`). Cada linha é um nó só, com o texto todo separado por mudanças de linha:
  - "Banana" (minha, tocável, ação `tap`): `Banana` / `Pingo Doce · em <data> · ` / ` Mais barata` / `1,19 €/kg`;
  - "Banana Bio" (online, sem ação `tap`): `Banana Bio` / `Pingo Doce · online · hoje · +25 %` / `1,49 €/kg`;
  - "Atum Posta em Óleo" (online, com preço pago): `Atum Posta em Óleo` / `... · Promoção até 30/11` / `11,65 €/kg` / `0,99 €`.
- Os testes do ecrã estão em `test/comparar_page_test.dart`:
  - o helper `abrir` (linha 141) e o helper `pesquisar` (linha 182);
  - o último teste acaba na linha 336 e o `main` fecha na linha 337;
  - o `testWidgets` já liga a semântica por omissão (`semanticsEnabled: true`), por isso não é preciso `ensureSemantics`.
- Nos preços, o espaço antes do € é um espaço não separável. Os textos esperados têm de sair de `formatarCent` e `formatarPorMedida`, como nos testes que já existem (linhas 251 a 255).

## 1. Ficheiros afetados
- `test/comparar_page_test.dart`: acrescentar os testes do T2 no fim do `main`. Não mexer nos testes que já existem.
- `docs/planning/fase-22.md` (este ficheiro) e `docs/ESTADO.md`: marcar o bloco A (ver T4).

**Não mexer em `lib/`.** Esta fase não muda a app.

## 2. Blocos

### A · Teste da semântica das linhas [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-22-A-report.md`. Falta a revisão (bloco B).
**Tarefas**
1. **T1.** Ler o `AGENTS.md` (Segurança, Código e Comandos de validação), este plano por completo e depois os ficheiros da secção 0, nas linhas indicadas. Antes de qualquer grep, usar o graphify (`graphify explain "CompararPage"`).
2. **T2.** Em `test/comparar_page_test.dart`, antes do `}` final do `main`, acrescentar um `group('semântica das linhas (TalkBack)', ...)` com estes 2 testes. Usar os helpers `abrir` e `pesquisar` e o `tester.getSemantics(finder)`, que devolve o nó de semântica a que o texto pertence:
   - **"banana": cada linha é um só nó, com o nome, o subtítulo e o preço:**
     - `final minha = tester.getSemantics(find.text('Banana'));`
     - `minha.label` contém `'Banana'`, `'Mais barata'` e `formatarPorMedida(119, TipoMedida.g)`;
     - o nó do preço é o mesmo nó: `tester.getSemantics(find.text(formatarPorMedida(119, TipoMedida.g))).id` é igual a `minha.id`;
     - a linha minha tem a ação de tocar: `minha.getSemanticsData().hasAction(SemanticsAction.tap)` é `true`;
     - `final online = tester.getSemantics(find.text('Banana Bio'));`
     - `online.label` contém `'online · hoje'`, `'+25 %'` e `formatarPorMedida(149, TipoMedida.g)`;
     - a linha online não tem a ação de tocar: `online.getSemanticsData().hasAction(SemanticsAction.tap)` é `false`;
     - os nós das duas linhas são diferentes: `online.id` é diferente de `minha.id`.
   - **"atum": o preço pago fica no mesmo nó da linha:**
     - `final no = tester.getSemantics(find.text('Atum Posta em Óleo'));`
     - `no.label` contém `'Promoção até 30/11'`, `formatarPorMedida(1165, TipoMedida.g)` e `formatarCent(99)`;
     - `tester.getSemantics(find.text(formatarCent(99))).id` é igual a `no.id`.
   - Acrescentar `import 'package:flutter/semantics.dart';` logo a seguir a `import 'package:flutter/material.dart';` (linha 13). Os imports atuais não trazem o `SemanticsAction`. É do próprio Flutter, não é dependência nova. Não acrescentar outros imports sem registar porquê.
   - Os testes têm de passar **sem mudar `lib/`**. Se algum falhar, PARAR: não mudar o ecrã nem enfraquecer o teste; colar a falha no relatório.
3. **T3.** Correr a verificação (secção 3) e o `graphify update .`.
4. **T4.** Documentação:
   - neste ficheiro, marcar "A · Teste da semântica das linhas [x] (data)" e escrever uma linha de estado;
   - em `docs/ESTADO.md`, pôr na "Fase atual": "Fase 22 · bloco A feito; a seguir a revisão (bloco B)".

**Restrições**
- Inspecionar o código existente antes de alterar qualquer ficheiro.
- Proibido alterar ficheiros fora da secção 1, salvo se for indispensável para os critérios de aceitação. Se acontecer, justificar no relatório. Em particular, não mexer em nada em `lib/`.
- Proibido adicionar ou atualizar dependências (`pubspec.yaml`) e alterar a configuração de build.
- Proibido inventar APIs, métodos ou opções. Na dúvida, parar e registar.
- Cumprir a secção "Segurança" do `AGENTS.md`: nada de `flutter run`, `flutter install` nem `flutter test` com `-d`; sem `git commit`, `push` nem `reset`.
- Se algo no código não bater certo com a secção 0, PARAR, não improvisar e registar no relatório.

**Critérios de aceitação**
1. Os 2 testes do T2 existem em `test/comparar_page_test.dart`, dentro do `group('semântica das linhas (TalkBack)', ...)`, e passam.
2. `git diff --stat` não mostra nenhum ficheiro em `lib/`.
3. Nenhum teste que já existia foi apagado, saltado nem enfraquecido.
4. `dart format`, `flutter analyze` (sem avisos) e `flutter test` passam (secção 3).
5. Este plano e o `ESTADO.md` estão atualizados (T4).

### B · Revisão e fecho [x] (2026-12-01; diff revisto, format, analyze e 792 testes a passar e 1 saltado; com a linha partida de propósito, os 2 testes falharam; o utilizador confirmou o fecho)
Do revisor e do utilizador; o executor não entra aqui.
- O revisor:
  - revê o diff e volta a correr os três comandos;
  - confirma que o teste apanha o erro: muda o ecrã de propósito, só na máquina, por exemplo pondo `Semantics(container: true, ...)` à volta do nome; vê o teste falhar e desfaz a mudança.
- A app não muda, por isso não há builds nem instalação no telemóvel.
- O utilizador confirma o fecho. Depois, o revisor:
  - tira o ponto do TalkBack do "Próximo" no `ESTADO.md`;
  - faz o commit e o push.

## 3. Verificação (bloco A)
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
graphify update .
```
Nunca comandos sobre o telemóvel.

## 4. Relatório obrigatório
Escrever `docs/planning/fase-22-A-report.md` com:
0. o commit base (saída de `git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. os ficheiros alterados e, se algum estiver fora da secção 1, porquê;
2. os comandos executados, com a **saída real** colada (as últimas linhas de cada um; não resumir com "passou");
3. os critérios de aceitação 1 a 5: cumprido ou não cumprido, um a um;
4. as limitações, dúvidas e desvios ao plano;
5. os bugs encontrados fora do âmbito (não corrigir, só registar).
