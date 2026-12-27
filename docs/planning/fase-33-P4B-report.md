# Fase 33 · P4B · Relatório

**Executor:** Claude Opus, a pedido do utilizador. **Data:** 2026-12-27. **Estado:** aprovado; portão confirmado no telemóvel a 2026-12-27 (secção 8).

## 0. Commit base
```
$ git rev-parse HEAD
90d1e0cda707f58b0eef29e2f48ea6f50de7a08b
$ git status --porcelain
 M docs/planning/notas.md
```
A P4A está no `main`, com "Build APK" e "Deploy web" com sucesso. A única alteração por commitar eram as duas notas do portão da P4A, pedidas pelo utilizador.

## 1. Ficheiros
Da lista:
- `lib/features/painel/folha_orcamento.dart` (novo): `abrirFolhaOrcamento` e `FolhaOrcamento`.
- `lib/features/painel/previsao_fecho.dart`: `lerPrevisao`, `aspetoPrevisao`, `LinhaEstadoPrevisao` e `emEuros`, extraídos do cartão.
- `lib/features/painel/orcamento_cartao.dart`: `editarOrcamento` e `OrcamentoVazio` extraídos; título com seta.
- `lib/features/painel/graficos_painel.dart`: `aoTocarAnel` no `HeroiPainel`.
- `lib/features/painel/painel_page.dart`: as duas entradas ligadas à folha.
- `test/painel/folha_orcamento_test.dart` (novo) e `test/graficos_painel_test.dart`.

Documentação: `fase-33.md`, `ESTADO.md`, `mapa.md` e `notas.md`.

## 2. Comandos
```
$ dart format --set-exit-if-changed lib test
Formatted 204 files (0 changed) in 1.48 seconds.
$ flutter analyze
No issues found! (ran in 12.8s)
$ flutter test --reporter compact --total-shards 2 --shard-index 0 / 1
04:33 +592 ~1: All other tests passed!
04:26 +551: All tests passed!
$ graphify update .
[graphify watch] Rebuilt: 4179 nodes, 6101 edges, 210 communities
$ flutter build apk --release --dart-define-from-file=env/local.json   (a partir de C:\)
√ Built build\app\outputs\flutter-apk\app-release.apk (138.1MB)
```
1143 testes passaram. O teste saltado já existia (precisa do Supabase local).

## 3. Critérios e testes
| Critério | Resultado |
|---|---|
| Dentro, quase no limite, ultrapassado, só com categorias e sem orçamento | cumprido |
| Os três estados da previsão; sem base e com erro não aparece nada | cumprido |
| "Importar talão" fecha a folha e abre os atalhos | cumprido |
| Editar atualiza a folha aberta | cumprido |
| Tocar no anel e no título do cartão abre a folha; 48 px de toque | cumprido |
| Folha a 400 px e diálogo até 480 px a 1000 px | cumprido |
| Recuar fecha só a folha | cumprido |
| 360×640 a 100 %, 125 % e 200 %, com a escala do Android: sem transbordos, sem palavras partidas e texto dentro do anel | cumprido |
| `test/painel/previsao_*_test.dart` e `test/painel_orcamento_test.dart` sem alterações | cumprido |
| `previsao_logica.dart`, `lib/data/` e `lib/domain/` sem alterações | cumprido |
| Ver no Chrome | não cumprido (secção 6) |
| Instalação no telemóvel, por cima (`adb install -r`) | cumprido ("Success") |

## 4. Testes que mudaram
Nenhum teste existente mudou. `graficos_painel_test.dart` ganhou um: com `aoTocarAnel`, o anel e a seta são um só botão.

## 5. Neutros quentes
Não se aplica: a P4B não muda cores. O coral não entra na folha.

## 6. Desvios, limitações e dúvidas
- **Tamanho do anel:** o plano dizia `escala.scale(190)`. No Android 14 ou mais recente isso fica em 190 com qualquer letra. O anel tem 190 px no mínimo e cresce conforme o texto medido.
- **Textos que o plano não definia:** ultrapassado, por baixo do anel, "gastos X € de Y €"; acima de 80 %, "disponíveis de X € · quase no limite", para o âmbar não ser o único sinal.
- **Cartão "Orçamento":** com letra grande, "Ultrapassado" passa para baixo do título, para os dois caberem.
- **Sem orçamento:** a folha só mostra este estado se o orçamento for apagado com ela aberta. Sem orçamento, o Painel mostra o cartão com os mesmos botões e não abre a folha (D16).
- **Chrome não verificado.** As capturas são de testes, com dados fictícios. O quadrado no lugar de "≈" é dos testes, que só carregam a letra da app.
- **Corrigido durante o bloco:** para o leitor de ecrã, o botão do título fundia-se com o resto do cartão. O teste apanhou-o.

## 7. Fora do âmbito (só listado)
- No Painel a 200 %, a percentagem com três algarismos ("117 %") encosta ao traço do anel do cabeçalho, que tem tamanho fixo. Registado em `notas.md`.

## 8. Prova no telemóvel (2026-12-27)
- **Passou** a 100 %, 125 % e 200 %, em claro e escuro (abrir, recuar, valores, previsão, botões, editar e o estado ultrapassado).
- **Só provado nos testes:** o estado "sem orçamento" e os limites por categoria.
