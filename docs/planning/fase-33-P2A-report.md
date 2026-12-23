# Fase 33 · P2A · Relatório

**Executor:** Claude Opus, a pedido do utilizador. **Data:** 2026-12-23. **Estado:** feito; sem commit, à espera de o utilizador ver.

## 0. Commit base
`d130a62fdf2d05cdc020304e58b18522ffff4b09`, com a árvore limpa.

## 1. Ficheiros
**Novos:** `lib/features/shell/barra_inferior.dart` (`BarraInferior`, `BotaoMais`), `lib/features/shell/entalhe_barra.dart` (`EntalheBarra`), `test/barra_inferior_test.dart`.

**Alterados:**
- `lib/core/tema.dart`: `barraInferior` (`#0B3E9C` no claro, `#0B3A8C` no escuro) e `raioBarra`; saiu o `navigationBarTheme`, sem uso.
- `lib/features/shell/shell.dart`: barra, "+", `folgaMais`, título fixo nos ecrãs sem barra; saiu `botaoImportarTalao`.
- `painel_page.dart` e `historico_page.dart`: só saiu a linha `botao:`.
- `test/shell_test.dart`, `test/folha_preco_visto_test.dart`, `test/tema_test.dart`.
- Documentação: `mapa.md`, `ESTADO.md`, plano e decisão 0016.

## 2. Comandos
```
$ dart format --set-exit-if-changed lib test
Formatted 193 files (0 changed) in 1.14 seconds.
$ flutter analyze
No issues found! (ran in 19.2s)
$ flutter test --reporter compact
02:43 +1001 ~1: 1 skipped test.
02:43 +1001 ~1: All other tests passed!
$ graphify update .
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated.
```
O teste saltado não é desta fase: não foi acrescentado nenhum `skip`.

## 3. Critérios
| Critério | Resultado |
|---|---|
| D1 · cor, forma e ativo com pílula e ícone preenchido | cumprido |
| D2 · entalhe sem bicos (menos de 6° entre pontos a 0,5 px) | cumprido |
| D3 · "+" com todas as opções, pela mesma ordem (5 no Android, 3 fora) | cumprido |
| D4 · sem "+" em ecrã largo, sem barra e com teclado | cumprido |
| D5 · ordem de leitura, `selected` e 48 px | cumprido |
| Q3 · nomes pela largura medida; nome ao manter premido e no leitor de ecrã | cumprido |
| D6 · `folgaMais` 36 só com o "+" à vista | valor cumprido; os ecrãs usam-no no P2B |
| D7 · nenhum uso de `botaoImportarTalao` | cumprido |
| D18 · voltar sempre à vista (800 e 360 px de altura) | cumprido |
| Contraste dos tokens novos ≥ 4,5:1 | cumprido |
| Testes da Fase 32 sem alterações | cumprido |

**Capturas:** Painel e um ecrã sem barra a 360 px, claro e escuro, 100 % e 200 %, com dados fictícios. Feitas num teste temporário, já apagado; ficam fora do repositório.

## 4. Testes existentes que mudaram
- `shell_test.dart`: `NavigationBar` → `BarraInferior`; os destinos tocam-se pelo nome acessível (a 400 px, na letra de teste, a barra só mostra ícones); a posição de "Importar talão" passou à do "+", nos quatro ecrãs; "o '+' central deixou de existir" passou a verificar que existe (0029); o contorno passou a cor e forma; `/comparar` entrou no teste de voltar.
- `folha_preco_visto_test.dart`: só o arranque do teste do atalho.

## 5. Limitações
- **Entre o P2A e o P2B há coisas tapadas pelo "+":** o rodapé da Lista, o botão de Artigos em ecrãs estreitos e o fundo das folhas da Lista e do Painel. É o âmbito do P2B: não publicar antes.
- O bloco não foi visto na web nem no telemóvel; fica para o portão.

## 6. Visto fora do âmbito
- A 360 px com letra a 200 %, o título "Comparar preços" parte a meio da palavra ("Compara / r"). Já acontecia; agora o título está sempre à vista.
- Também a 200 %, o "€" do total do Painel fica sozinho na linha de baixo. O P3 (`ValorDestaque`) trata disso.
