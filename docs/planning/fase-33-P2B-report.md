# Fase 33 · P2B · Relatório

**Executor:** Claude Opus, a pedido do utilizador. **Data:** 2026-12-23. **Estado:** aprovado; portão confirmado no telemóvel a 2026-12-23.

## 0. Commit base
`301ddafdeb652e9f484d42c097cf96581a44e936`, com a árvore limpa.

## 1. Ficheiros
- `lib/features/shell/shell.dart`: `ShellScope.folgaDe`; margem do botão flutuante por cima do "+"; o botão volta também no fim da lista.
- `lista_page.dart`, `concluir_compra_page.dart`, `artigos_page.dart`, `detalhe_compra.dart`: margem de baixo com `folgaMais`.
- `lista_page.dart`, `folha_sugestao.dart`, `folha_texto_lista.dart`, `folha_detalhe.dart`: folhas com `useRootNavigator: true`.
- `folha_texto_lista.dart`, `adicionar_artigo.dart`, `folha_detalhe.dart`: margem da barra de gestos do sistema, que antes era tratada pela barra inferior.
- `adicionar_artigo.dart`: o erro ao criar aparece dentro da folha, com ícone e texto.
- Novo `test/folga_mais_test.dart` (28 testes).
- Documentação: plano, `ESTADO.md` e `mapa.md`.

## 2. Comandos
```
$ dart format --set-exit-if-changed lib test
(código de saída 0)
$ flutter analyze
No issues found! (ran in 18.7s)
$ flutter test --reporter compact
03:15 +1029 ~1: All other tests passed!
$ graphify update .
Code graph updated.
```
O teste saltado já existia. Contra o código da P2A, numa cópia à parte, 19 dos 28 testes novos falham.

Nenhum teste existente mudou, incluindo o "360×760 com letra 1,3" da Lista e os da Fase 32.

## 3. Critérios
| Critério | Resultado |
|---|---|
| Último elemento e botões livres e tocáveis nos 4 ecrãs, a 360 px, com letra a 100 % e 200 % | cumprido |
| "Gravar compra" e fim do detalhe da compra acima do "+" | cumprido |
| Folhas por cima da barra e do "+"; recuar fecha só a folha (5 folhas) | cumprido |
| Teclado: o "+" sai sem deixar espaço e volta | cumprido |
| Mensagem com "Anular" e "+" não se tapam | cumprido |
| Erro de "Adicionar artigo" dentro da folha | cumprido |
| Ecrã largo com as margens de sempre | cumprido |

No Chrome a 360 px, com letra a 100 %: os quatro ecrãs e a folha "Adicionar artigo". A 200 %, só nos testes e nas capturas com dados fictícios.

## 4. Desvios ao plano
- O botão de Artigos escondia-se ao rolar para baixo e continuava escondido no fim da lista. Agora volta no fim, para cumprir "botões visíveis com o ecrã rolado até ao fim".
- Margem da barra de gestos nas folhas: não estava no plano e tornou-se precisa ao abrirem no navegador raiz.

## 5. Limitações
- O portão no telemóvel (letra a 125 % e a 200 %) confirmou o fim dos ecrãs, recuar, teclado, "Anular" e "+".
- Título "Comparar preços" a 200 %: passou para a P2C (tarefa 7).

## 6. Visto fora do âmbito
- **`build/web` incompleto neste PC (causa confirmada):** faltavam os tipos de letra, `drift_worker.js` e `sqlite3.wasm`. Quando a configuração do build muda, o Flutter apaga as saídas do build anterior que não estão na lista do atual, e compara os caminhos com maiúsculas (`trackSharedBuildDirectory`, em `build_system.dart`). Um build registou `c:\` e os outros `C:\`: a mesma pasta para o Windows, ficheiros diferentes para o Flutter, que apagou os que tinha acabado de criar. A regra aplicada aos registos dá exatamente os 21 ficheiros apagados. Não foi o servidor local; o Defender não tem eventos nessa altura. Evita-se partindo sempre de `C:\`. O CI compila numa máquina nova e o site publicado está completo.
