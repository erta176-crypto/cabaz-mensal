# Fase 33 · P3 · Relatório

**Executor:** Claude Opus, a pedido do utilizador. **Data:** 2026-12-27. **Estado:** aprovado; portão confirmado no telemóvel a 2026-12-27.

## 0. Commit base
`fe2deef` (P2C, publicado; "Build APK" e "Deploy web" com sucesso), com a árvore limpa.

## 1. Ficheiros
- `lib/features/painel/painel_page.dart`: `contextoPeriodo` e `_seccao` com o título em dois níveis.
- `lib/features/painel/graficos_painel.dart`: total do herói em `ValorDestaque`; percentagem por loja (`percentagemDe`).
- `lib/features/estatisticas/grafico_meses.dart`: barras com cantos redondos e gradiente; mês atual em destaque. Continua em lista (decisão 0021).
- `lib/core/tema.dart`: `gradienteBarra`.
- `lib/core/medir_texto.dart` (fora da lista): `larguraMaior` e `NomeEValores`, usados pelas lojas e pelos meses.
- `lib/core/valor_destaque.dart` (fora da lista): passou a um só `Text` (ver Desvios).
- Testes: `painel_page_test.dart`, `graficos_painel_test.dart`, `graficos_test.dart`, `tema_test.dart`, `valor_destaque_test.dart`, `menu_lateral_test.dart` e `palavras.dart`.
- Documentação: plano, `ESTADO.md` e `mapa.md`.

## 2. Comandos
```
$ dart format --set-exit-if-changed lib test
Formatted 201 files (0 changed)
$ flutter analyze
No issues found!
$ flutter test --reporter compact --total-shards 2 --shard-index 0 / 1
+560 ~1: All other tests passed!
+520: All tests passed!
$ graphify update .
Code graph updated.
$ flutter build apk --release --dart-define-from-file=env/local.json   (a partir de C:\)
√ Built build\app\outputs\flutter-apk\app-release.apk
```
A suite correu em duas metades ao mesmo tempo: 1080 testes passaram. O teste saltado já existia.

## 3. Critérios
| Critério | Resultado |
|---|---|
| Cêntimos pequenos no total do herói | cumprido |
| Período por cima do título nas quatro secções, a mudar com o filtro (10 casos da tabela D11) | cumprido |
| Percentagem por loja: 1 e várias lojas, soma 99 e 101, "<1 %" | cumprido |
| "Gasto por mês" em lista, com o mês atual em destaque pela cor e pelo negrito | cumprido |
| As duas pontas do gradiente contra a pista ≥ 3:1, nos dois temas | cumprido |
| 360 px com letra a 200 % sem transbordos | cumprido |
| Testes da Fase 32 (`test/painel/`) e `painel_orcamento_test.dart` sem alterações | cumprido |
| Lógica da previsão sem alterações | cumprido |

As capturas são de testes, a 360 px, com dados fictícios. Não foi visto no Chrome. O portão no telemóvel (letra a 125 % e a 200 %, claro e escuro) confirmou o Painel.

## 4. Testes que mudaram
- `graficos_painel_test.dart`: "Lidl: 123,45 €" passou a "Lidl: 123,45 €, 100 %", como previsto.
- `valor_destaque_test.dart`: o valor é procurado inteiro, em vez de juntar as duas partes; novo caso com letra ×2.
- `menu_lateral_test.dart` e `palavras.dart`: leem também textos com partes; o menu verifica ainda o total.
- Os testes do total do herói não precisaram de mudar.

## 5. Desvios ao plano
- **`ValorDestaque`:** quatro testes da Fase 32 procuram o total como um só texto e não podem mudar. O componente tinha dois textos; agora é um, com os cêntimos dentro. No menu, já aprovado, os cêntimos ficaram 1 px mais abaixo; o resto do menu ficou igual.
- **Linhas iguais:** a 200 %, cada linha decidia sozinha se o valor passava para baixo e a lista ficava misturada. Agora, se uma não couber, passam todas (como no Histórico).

## 6. Limitações
- "Por loja": a 360 px a legenda fica por baixo do anel, também a 100 %. Vem do limite de 200 previsto no plano.
- Nas capturas, "≈" e os emojis das categorias aparecem como quadrados: os testes só carregam a letra da app.

## 7. Visto fora do âmbito (não corrigido)
- No Histórico a 200 %, a inicial da loja continua cortada no quadrado (em `notas.md`).
