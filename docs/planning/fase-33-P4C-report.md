# Fase 33 · P4C · Relatório

**Executor:** Claude Opus, a pedido do utilizador. **Data:** 2026-12-27. **Estado:** aprovado; portão confirmado no telemóvel a 2026-12-27 (secção 8).

## 0. Commit base
```
$ git rev-parse HEAD
6d60435def565ea4e544b7ba2f1b14f70cf8aeb2
$ git status --porcelain
(vazio)
```

## 1. Ficheiros
Da lista:
- `lib/features/shell/shell.dart`: `PopScope` no `AppShell`; estilo das barras do sistema no menu, na `Pagina` e na barra azul (`_FaixaSobreAzul`).
- `lib/core/tema.dart`: `estiloBarrasSistema`, também usado no `appBarTheme`.
- `lib/features/painel/graficos_painel.dart`: anel medido; `HeroiPainel` com o anel ao lado ou por baixo.
- `test/shell_test.dart`, `test/tema_test.dart` e `test/graficos_painel_test.dart`.
- `fase-33.md`, `ESTADO.md`, `notas.md` (sem as três notas resolvidas) e `mapa.md`.

Fora da lista:
- `lib/core/medir_texto.dart` e `lib/features/painel/folha_orcamento.dart`: a conta do diâmetro estava dentro da folha. Passou para `diametroAnel`, para os dois anéis a usarem sem a duplicar. O resultado na folha é o mesmo.
- `lib/app.dart`: estilo de base para a entrada e o bloqueio, que não têm cabeçalho nem estilo próprio. Sem ele, ao voltar de um ecrã com a barra azul, o bloqueio ficava com botões claros sobre areia.

Impacto segundo o grafo: `AppShell` só é usado pelo router e pelos testes; `construirTema` é usado em toda a app, mas só mudou o estilo das barras do sistema. O router não mudou.

## 2. Comandos
```
$ dart format --set-exit-if-changed lib test
Formatted 204 files (0 changed) in 2.10 seconds.
$ flutter analyze
No issues found! (ran in 122.5s)
$ flutter test --reporter compact --total-shards 2 --shard-index 0 / 1
06:17 +607 ~1: All other tests passed!
06:03 +566: All tests passed!
$ graphify update .
[graphify watch] No code-graph topology changes detected; outputs left untouched.
(atualizado antes, no mesmo bloco: Rebuilt: 4192 nodes, 6119 edges, 210 communities)
$ flutter build apk --release --dart-define-from-file=env/local.json   (a partir de C:\)
√ Built build\app\outputs\flutter-apk\app-release.apk (138.1MB)
$ adb install -r build/app/outputs/flutter-apk/app-release.apk   (autorizado pelo utilizador)
Performing Streamed Install
Success
```
1173 testes passaram. O teste saltado já existia (precisa do Supabase local).

## 3. Correções

### 3.1 Recuar fora do Painel: cumprido
- **Causa confirmada:** não havia nenhum `PopScope`, e os destinos trocam-se com `context.go`, sem pilha.
- **Importar e exportar e Definições tinham o mesmo problema**, tal como a Lista, o Histórico, os Artigos e o Comparar. O teste falhava nos seis.
- **Falhava antes:** o Flutter dizia ao Android que não tratava do recuar (`Expected: true, Actual: <false>`), nos seis destinos e no ecrã largo.
- O `PopScope` recebe o recuar antes do menu lateral. Por isso, com o menu aberto, a correção fecha-o e não muda de ecrã. Sem essa parte, dois testes falham.
- Menu, folha do "+", diálogo e página aberta por cima: o primeiro recuar só fecha isso.

### 3.2 Faixa dos botões do Android: cumprido
- **Confirmado no código do Flutter 3.47.5:** no Android 15 ou superior, a cor da faixa é ignorada, e o véu de contraste do sistema só sai com `systemNavigationBarContrastEnforced: false`. A app não o definia.
- **Não provado:** que o véu seja a única origem do tom claro que se viu. Só o telemóvel o confirma. O telemóvel tem o Android 15 (API 35), o caso em que isto acontece. A prova passou: a faixa clara desapareceu.
- **Falhava antes:** cor preta em vez de transparente e, no tema claro, ícones claros sobre o menu e as folhas.
- O menu e a folha do "+" pintam o fundo até ao fim do ecrã (medido nos testes).

### 3.3 Anel do Painel: cumprido
- **Causa confirmada:** tamanho fixo de 70 px.
- **Falhava antes, a 200 %:** os cantos do texto ficavam a 31,97 px do centro com "84 %" e a 38,64 px com "100 %" e "134 %". O máximo, com 4 px de folga, era 27 px.
- Agora cabe a 100 %, 125 % e 200 %, com 84 %, 100 % e 134 %. A 100 %, o anel continua com 70 px exatos.
- Com um total muito comprido, o anel passa para baixo e nunca encolhe.

## 4. targetSdk e estilo final
`targetSdkVersion` 36 (compileSdk 36, minSdk 24), lido do APK da P4B com `aapt dump badging`. A configuração não mudou.

A faixa é sempre transparente e sem véu de contraste. Ícones dos botões:

| Por trás da faixa | Tema claro | Tema escuro |
|---|---|---|
| Fundo do ecrã, menu ou folha | escuros | claros |
| Barra azul (também com um diálogo por cima) | claros | claros |

Barra de estado: ícones claros, como antes. Só na entrada e no bloqueio são escuros no tema claro, porque aí não há cabeçalho azul.

## 5. Teste existente que mudou
`test/graficos_painel_test.dart`, "dentro do limite: total, "faltam X de Y", anel verde". Mudança autorizada pelo utilizador a 2026-12-27.
- **Antes:** corria com a letra de substituição dos testes, mais larga do que a da app. Com o anel medido, dava 75,84 px e falhava nos 70 px.
- **Depois:** carrega primeiro a letra da app (`_letraDaApp`, com o código que já existia no ficheiro). Mede 70 px exatos.
- As outras verificações ficaram iguais.
- **Ordem dos testes:** o ficheiro passou três vezes com `--test-randomize-ordering-seed random` (37 testes; sementes 975353438, 1583752233 e 1370513862).
- **Três algarismos a 100 %:** "100 %" e "134 %", com a letra da app, têm 4 px de folga e o anel com 70 px.

## 6. O que ver no telemóvel
1. Recuar em Comparar, Lista, Histórico, Artigos, Importar e Definições: vai para o Painel. No Painel, sai da app.
2. Em Comparar, abrir o menu e recuar: só fecha o menu. O mesmo com a folha do "+" aberta na Lista.
3. Faixa dos botões em Comparar, Importar e Definições, com o menu aberto e com uma folha aberta, em claro e escuro: sem faixa clara e com os botões bem visíveis.
4. Faixa sobre a barra azul: botões claros.
5. Painel com a letra a 200 %: a percentagem não encosta ao anel. Tocar no anel abre a folha.
6. Com o bloqueio ligado: os botões e a barra de estado veem-se no ecrã de bloqueio.

## 7. Limitações e desvios
- **Chrome:** não verificado. A extensão não tinha nenhum Chrome ligado. `flutter run -d chrome` compilou e ligou-se à app, mas ela fechou logo a seguir: nenhum ecrã foi visto (nem claro/escuro, nem abaixo e acima de 800 px).
- **Android 14 ou anterior:** a faixa mostra o fundo da janela, que segue o tema do sistema e não o da app. Com temas diferentes, os botões podem ver-se mal. Não verificado.
- **Bloqueio:** recuar no ecrã de bloqueio, fora do Painel, muda para o Painel por trás em vez de sair. O segundo recuar sai. O conteúdo continua tapado.
- **`lib/app.dart`:** a ligação do estilo de base não tem teste próprio; só o estilo é testado (`tema_test.dart`).
- Sem bugs novos fora do âmbito.

## 8. Prova do utilizador
Passou no telemóvel a 2026-12-27: recuar, faixa dos botões e anel. No mesmo dia passou o portão geral da fase no telemóvel: "Espaço do texto" em Amplo, ecrã deitado, modo avião, "+" e "Adicionar artigo". Falta a verificação na web.
