# Fase 33 · P2C · Relatório

**Executor:** Claude Opus, a pedido do utilizador. **Data:** 2026-12-23. **Estado:** aprovado; portão confirmado no telemóvel a 2026-12-27.

## 0. Commit base
`66bedad` (P2B, já publicado).

## 1. Ficheiros
Novos:
- `lib/core/medir_texto.dart`: mede texto com a letra e os espaçamentos do ecrã.
- `lib/core/valor_destaque.dart`: valor com euros grandes e cêntimos pequenos; o leitor de ecrã lê o valor inteiro.
- `lib/features/shell/menu_lateral.dart`: linha, título de grupo e estado da sincronização.
- `lib/features/shell/resumo_menu.dart`: gasto do mês, orçamento e barra.
- `test/menu_lateral_test.dart`, `test/valor_destaque_test.dart` e `test/palavras.dart` (deteta palavras partidas).

Alterados:
- `lib/features/shell/shell.dart`: menu em três grupos, cabeçalho que rola com o menu, título da página em linha própria quando a palavra mais comprida não cabe ao lado dos botões.
- `lib/features/shell/barra_inferior.dart`: usa `medirTexto`.
- `lib/features/shell/faixa_sync.dart`: texto do estado partilhado com o menu.
- `lib/core/router.dart`: liga o resumo e o estado ao menu.
- `lib/features/historico/historico_page.dart`: valores por baixo do nome quando a letra é grande e o nome não cabe.
- `test/shell_test.dart`, `test/historico_page_test.dart`.
- Documentação: plano, `ESTADO.md`, `mapa.md` e `notas.md`.

## 2. Comandos
```
$ dart format --set-exit-if-changed lib test
(0 alterações; código de saída 0)
$ flutter analyze
No issues found!
$ flutter test --reporter compact
03:13 +1061 ~1: All other tests passed!
$ graphify update .
Code graph updated.
$ flutter build apk --release --dart-define-from-file=env/local.json
√ Built build\app\outputs\flutter-apk\app-release.apk (138.0MB)
```
O teste saltado já existia.

## 3. Critérios
| Critério | Resultado |
|---|---|
| Menu a 100 %, 125 % e 200 %, claro e escuro, sem texto cortado | cumprido |
| Menu no ecrã largo, com "Importar talão" e sem resumo | cumprido |
| "Comparar preços" a 200 % sem palavras partidas | cumprido |
| Histórico a 200 % com loja e local inteiros | cumprido |
| Histórico a 100 % e 125 % sem mudança | cumprido: capturas iguais às da P2B, píxel a píxel, também a 130 % |

O teste novo do Histórico a 200 % falha no código da P2B e passa neste.
As capturas são de testes, com dados fictícios. Não foi visto no Chrome. O portão no telemóvel (letra a 125 % e a 200 %) confirmou o menu, "Comparar preços" e o Histórico.

## 4. Testes que mudaram
- `test/shell_test.dart`: procura `ItemMenu` em vez de `NavigationDrawerDestination`, porque o menu tem linhas próprias.
- `test/historico_page_test.dart`: só testes novos.

## 5. Limitações
- A 125 %, um local comprido no Histórico continua a acabar em "…", como antes. Não mudou, porque o aspeto a 125 % tinha de ficar igual.

## 6. Visto fora do âmbito (não corrigido)
- Em Artigos, "Novo artigo" tapa parte das linhas ao rolar e fica sobre a lista com o teclado aberto (em `notas.md`).
- No Histórico a 200 %, a inicial da loja fica cortada dentro do quadrado colorido (`LogoLoja`, tamanho fixo). Já acontecia na P2B.
