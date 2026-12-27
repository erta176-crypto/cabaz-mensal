# Fase 33 · P4A · Relatório

**Executor:** Claude Opus, a pedido do utilizador. **Data:** 2026-12-27. **Estado:** aprovado; portão confirmado no telemóvel a 2026-12-27, em claro e escuro, e o Painel também a 125 % e a 200 %.

## 0. Commit base
```
$ git rev-parse HEAD
1916258f4dba0e149baebd61511317fe58150295
$ git status --porcelain
(vazio)
```
Pré-requisito 0 cumprido: a limpeza de dados (`1e1470c`) e a correção dos três cartões (`1916258`) estão no `main`, com "Build APK" e "Deploy web" com sucesso.

## 1. Ficheiros
Da lista:
- `lib/core/tema.dart`: tokens do coral, quatro campos novos em `CoresCabaz` e superfícies novas.
- `lib/features/shell/barra_inferior.dart`: "+" em `realce` e `sobreRealce`.
- `lib/features/estatisticas/grafico_meses.dart`: mês atual em coral, com "este mês, até hoje".
- `lib/features/painel/painel_page.dart`: contexto do `_seccao` em `realceTexto`.
- `test/tema_test.dart`, `test/graficos_test.dart`, `test/painel_page_test.dart`, `test/barra_inferior_test.dart`.
- `docs/decisions/0030-toque-quente-coral-areia.md` (novo), nota em 0011, 0022 e 0024, `fase-33.md`, `ESTADO.md` e `mapa.md`.

Fora da lista:
- `test/palavras.dart`: função `todasPartidas`, para procurar palavras partidas no ecrã inteiro.
- `docs/planning/fase-33-P3-report.md`: só o nome do bloco seguinte, que passou de P4 a P4A.

## 2. Comandos
```
$ dart format --set-exit-if-changed lib test
Formatted 202 files (0 changed) in 1.79 seconds.
$ flutter analyze
No issues found! (ran in 12.1s)
$ flutter test --reporter compact --total-shards 2 --shard-index 0 / 1
+576 ~1: All other tests passed!
+537: All tests passed!
$ graphify update .
[graphify watch] Rebuilt: 4117 nodes, 5981 edges, 203 communities
Code graph updated.
$ flutter build apk --release --dart-define-from-file=env/local.json   (a partir de C:\)
√ Built build\app\outputs\flutter-apk\app-release.apk (138.0MB)
$ flutter build web --release --base-href / --dart-define-from-file=env/local.json
√ Built (pasta temporária, fora do repositório)
$ adb shell pm list packages | grep cabaz      (antes)
package:pt.cabazmensal.app
$ adb install -r build/app/outputs/flutter-apk/app-release.apk
Performing Streamed Install
Success
$ adb shell pm list packages | grep cabaz      (depois)
package:pt.cabazmensal.app
```
A suite correu em duas metades em paralelo: 1113 testes passaram. O teste saltado já existia (precisa do Supabase local). A data da primeira instalação manteve-se, o que confirma que a app foi atualizada e não reinstalada.

## 3. Critérios e testes
| Critério | Resultado |
|---|---|
| Quatro campos novos em `CoresCabaz`, com `copyWith`, `lerp`, `==` e `hashCode` | cumprido |
| "+" em coral nos dois temas; o resto da barra igual | cumprido |
| Mês atual em coral, negrito e com "este mês, até hoje"; os outros meses sem o texto | cumprido |
| Contexto das secções em `realceTexto` | cumprido |
| Contraste de texto ≥ 4,5:1 nos dois temas | cumprido |
| Barras contra a pista ≥ 3:1, nas duas pontas do gradiente | cumprido |
| Painel e `GraficoMeses` a 360 px, letra a 100 %, 125 % e 200 % com escala não linear, sem transbordos nem palavras partidas | cumprido |
| `test/painel/` sem alterações | cumprido |
| Decisão 0030 e notas em 0011, 0022 e 0024 | cumprido |
| Capturas dos cinco ecrãs, claro e escuro, abaixo e acima de 800 px | cumprido em testes, com dados fictícios (o menu acima de 800 px é fixo e aparece nas capturas dos outros ecrãs) |
| Ver no Chrome | **não cumprido** (secção 6) |
| Instalação por cima | cumprido |

Contrastes medidos:

| Par | Claro | Escuro |
|---|---|---|
| ícone / "+" | 4,56 | 4,56 |
| `realceTexto` / cartão | 5,24 | 8,46 |
| `realceTexto` / fundo | 4,94 | 9,53 |
| `realceBarra` / pista | 3,61 (ponta 3,11) | 5,03 |

## 4. Testes que mudaram
| Teste | Antes | Depois |
|---|---|---|
| `tema_test`, "paleta azul do plano", `c.fundo` | `#F2F5FA` | `#F9F4EA` |
| `tema_test`, "paleta azul do plano", `c.divisorSuave` | `#EEF1F5` | `#F5F0E7` |
| `tema_test`, "fundo dos ecrãs e cartões distintos", contorno escuro | `#4A5462` | `#5E564D` |
| `graficos_test`, "o mês atual tem outra cor…" | `gradienteBarra(esquema.primary)` | `gradienteBarra(CoresCabaz.claro.realceBarra)` |

Com as cores novas e os testes antigos falhavam só estes três testes.

## 5. Neutros quentes escolhidos
| Token | Antes | Luminância | Depois | Luminância |
|---|---|---|---|---|
| `divisorSuave` (claro) | `#EEF1F5` | 0,8768 | `#F5F0E7` | 0,8750 |
| `contorno` (claro) | `#DDE3EA` | 0,7625 | `#E9E1D5` | 0,7598 |
| `surfaceContainer` (claro) | `#F6F8FC` | 0,9376 | `#FBF8F1` | 0,9399 |
| `surfaceContainerHigh` (claro) | `#EEF2F8` | 0,8846 | `#F8F1E5` | 0,8852 |
| `contornoEscuro` | `#2E3642` | 0,0361 | `#3B342E` | 0,0358 |
| `surfaceContainerLowest` (escuro) | `#0C0F13` | 0,0047 | `#110E0C` | 0,0046 |
| `surfaceContainer` (escuro) | `#1E242C` | 0,0172 | `#27231E` | 0,0173 |
| `surfaceContainerHigh` (escuro) | `#252C36` | 0,0246 | `#302B25` | 0,0249 |

Todas as diferenças ficam abaixo de 0,01.

## 6. Limitações, dúvidas e desvios
- **Cartões sobre a areia (1,06:1):** nas capturas continuam a ver-se. No claro é a sombra que os separa, sobretudo em baixo; o bordo de cima é o mais discreto. No escuro separa-os o contorno que já existia. O utilizador confirmou no telemóvel: ficam só com a sombra, sem contorno.
- **Chrome não verificado:** o `flutter run -d chrome` não foi corrido, porque abre um perfil sem sessão. A versão web compilou, mas o Chrome ligado ao assistente não chegou ao servidor local e a captura num Chrome sem janela saiu em branco, sem se saber a causa.
- **`realceTexto` na areia:** mede 4,94:1; o plano dizia 4,99. Passa o mínimo de 4,5.
- **Coral contra a barra azul:** 2,11:1 no claro e 2,31:1 no escuro. O "+" distingue-se pelo ícone branco e pelo recorte da barra.
- **Semântica do mês atual:** mantém o ano, como nas outras linhas ("dezembro 2026, este mês até hoje: 123,45 €").
- **Neutros ainda azulados:** `outline`, `inverseSurface`, `onSurfaceVariant` e `categoriaNeutroFundo` não estavam na lista e não mudaram.
- Os quadrados no lugar dos emojis das categorias são dos testes, que só carregam a letra da app.

## 7. Fora do âmbito (só listado)
- No Painel, os cartões das secções estão encostados uns aos outros, sem espaço entre eles. Já era assim.
- No Histórico, a inicial da loja fica justa no quadrado; a 200 % corta-se (já registado).
