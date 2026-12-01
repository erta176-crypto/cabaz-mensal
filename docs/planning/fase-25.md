# Fase 25 · Recarregar tudo sem esvaziar a cache

**Estado:** concluída (portão confirmado pelo utilizador a 2026-12-01). Plano aprovado pelo utilizador a 2026-12-01. O utilizador escolheu este ponto do `notas.md`: "se a rede cair a meio do `recarregarTudo()` (depois de uma importação), a cache fica vazia até à próxima tentativa automática ou até a rede voltar".

Blocos A → B. O A é do executor. O B é do revisor e do utilizador.

**Modelo executor (bloco A):** GLM 5.3. Mexe na sincronização e na cache local (persistência), embora sejam poucas linhas em 2 ficheiros de `lib/`.

**Commit base:** preenchido pelo executor. Antes de alterar qualquer ficheiro, correr `git rev-parse HEAD` e `git status --porcelain`. Se o working tree não estiver limpo, PARAR e registar no relatório.

## Pré-requisito 0
Nenhum. A Fase 24 ficou concluída a 2026-12-01 (`9535cbb`).

## 0. Contexto (confirmado a 2026-12-01, main `9535cbb`)

### O erro
- `Sincronizador.recarregarTudo` (`lib/data/sync/sincronizador.dart`, linhas 281 a 285) faz:
  1. `base.limparCache()`: apaga **todas** as linhas da cache (`registos`), os cursores (`cursor:%`) e os painéis guardados (`painel:%`);
  2. `sincronizar()`: envia a fila e puxa as tabelas, uma a uma.
- Se não houver rede, ou se ela cair a meio, as tabelas que ainda não foram puxadas ficam vazias. A app mostra listas vazias até a rede voltar.
- O `_volta()` apanha o `ErroSync`, por isso o `recarregarTudo` não lança erro. A próxima tentativa automática retoma, porque os cursores dessas tabelas continuam vazios.

### Porque é que não é preciso apagar a cache
- `puxar()` (linhas 222 a 255) grava cada linha com `base.gravarLinha`, que é um upsert (`insertOnConflictUpdate`). As linhas eliminadas chegam com `apagado_em` e ficam com `apagado = true`. Não há linhas que precisem de ser apagadas da cache, exceto quando o servidor apaga a sério.
- O servidor só apaga a sério em `apagar_todos_dados` ("Apagar todos os dados" e restaurar a cópia JSON com `substituir`). Essa função grava `preferencias.reiniciado_em`. O `puxar()` vê o valor novo em `_reiniciado` (linhas 257 a 265) e chama `limparCache()` por si. Este caminho não muda nesta fase.
- Um cursor vazio (`gravarEstado('cursor:<tabela>', null)`) faz o `puxar()` pedir a tabela inteira. O `enviar()` já usa este padrão (linha 189).
- Por isso, para voltar a puxar tudo, basta limpar os cursores das tabelas de `tabelasSync` (`lib/data/local/base_local.dart`, linhas 52 a 61). As linhas que já estão na cache ficam visíveis até as novas chegarem.

### Quem chama
- `LocalSyncRepository.recarregarTudo({bool descartarPendentes = false})` (`lib/data/sync/sync_repository.dart`, linhas 55 a 59). Com `descartarPendentes`, apaga a fila e depois chama `_sincronizador?.recarregarTudo()`.
- `lib/features/importar_exportar/importar_exportar_page.dart`, linhas 428, 597 e 714: depois de importar talões, CSV/XLSX e a cópia JSON. O comentário das linhas 429 e 430 diz "Depois de recarregar (que limpa a cache)".
- `lib/features/definicoes/definicoes_page.dart`, linha 69: "Apagar todos os dados", com `descartarPendentes: true`. Aqui o servidor ficou vazio e a fila foi descartada. A cache **tem** de ficar vazia, mesmo que a rede caia logo a seguir. Se não ficasse, as linhas criadas pelas alterações descartadas (que nunca chegaram ao servidor) ficavam na cache para sempre.

### Decisões deste plano
- **D1.** O `Sincronizador.recarregarTudo` passa a limpar só os cursores. Não apaga as linhas da cache nem os painéis guardados (`painel:%`). Sem rede, o Painel mostra o último painel guardado, como mostra quando não há rede noutras alturas. Com rede, o Painel pede dados novos.
- **D2.** O `LocalSyncRepository.recarregarTudo(descartarPendentes: true)` continua a apagar a cache. Apaga a fila, chama `_base.limparCache()` e só depois `_sincronizador?.recarregarTudo()`.
- **D3.** Restaurar a cópia com `substituir` continua a passar por `reiniciado_em` → `limparCache()`. Se a rede cair a meio desse caminho, a cache fica incompleta até à próxima tentativa. Fica registado no `notas.md` (T5); não se corrige nesta fase.

## 1. Impacto
- `graphify explain "recarregarTudo"`: interface em `lib/data/repositorios.dart` (linha 304), implementações em `sync_repository.dart` e `sincronizador.dart`, falsos em `test/camada_bloqueio_test.dart` (linha 38) e `test/importar_gravacao_test.dart` (linha 56). A assinatura não muda, por isso os falsos não mudam.
- `limparCache` continua a ser usado por `_reiniciado` e passa a ser usado por `LocalSyncRepository.recarregarTudo`. O próprio método (`base_local.dart`) não muda.
- Ecrãs afetados: Importar e exportar (as três importações) e Definições ("Apagar todos os dados"). Os textos da UI não mudam.

## 2. Ficheiros afetados
- `lib/data/sync/sincronizador.dart`: só `recarregarTudo` (linhas 281 a 285) e o seu comentário.
- `lib/data/sync/sync_repository.dart`: só `LocalSyncRepository.recarregarTudo` (linhas 55 a 59).
- `lib/features/importar_exportar/importar_exportar_page.dart`: só o comentário das linhas 429 e 430.
- `test/sync/sincronizacao_test.dart`: um `group('recarregar tudo', ...)` novo, no fim de `main()`.
- Documentação (T5): este ficheiro, `docs/ESTADO.md`, `docs/planning/notas.md` e `docs/architecture/sincronizacao.md`.

## 3. Blocos

### A · Recarregar sem apagar a cache, com testes [x] (2026-12-01)
**Estado:** feito a 2026-12-01; ver `fase-25-A-report.md`. Revisto e no commit `ea6f453`.
**Tarefas**
1. **T1.** Ler o `AGENTS.md` (Segurança, Código e Comandos de validação), este plano por completo e depois os ficheiros da secção 0, nas linhas indicadas. Antes de qualquer grep, usar o graphify (`graphify explain "recarregarTudo"` e `graphify explain "limparCache"`).
2. **T2 · Primeiro os testes.** Em `test/sync/sincronizacao_test.dart`, no fim de `main()`, criar `group('recarregar tudo', () { ... })` com os 4 testes abaixo. Usam o `setUp` que já existe (servidor com `semear`, `telemovel` e `pc` sincronizados). Para o teste 4, importar `package:cabaz_mensal/data/sync/sync_repository.dart` e criar `LocalSyncRepository(telemovel.base, telemovel.sync)`, como em `test/sync/aliases_sync_test.dart`.
   1. `'sem rede, recarregar tudo não esvazia a cache'`:
      - `servidor.online = false;`
      - `await telemovel.sync.recarregarTudo();`
      - esperar 2 artigos (`telemovel.artigos.observarArtigos().first`), 1 item (`itens(telemovel)`) e 1 loja (`telemovel.lojas.observarLojas().first`).
   2. `'recarregar tudo volta a puxar linhas antigas'`:
      - `servidor.avancar(const Duration(hours: 1));` e `await telemovel.sincronizar();` (o cursor fica perto da hora atual do servidor);
      - juntar a `servidor.t('artigos')` um artigo `'artigo-antigo'`, nome `'Antigo'`, com `atualizado_em` 30 minutos antes da hora do servidor (mesma forma do teste `'escrita lenta dentro da margem não se perde'`, com `'apagado_em': null`);
      - `await telemovel.sincronizar();` e esperar que os nomes **não** contenham `'Antigo'` (o cursor normal não o apanha);
      - `await telemovel.sync.recarregarTudo();` e esperar que os nomes contenham `'Antigo'`, `'Banana'` e `'Leite'`.
   3. `'depois de recarregar sem rede, a volta seguinte puxa tudo'`:
      - preparar como no teste 2 (avançar 1 h, sincronizar, juntar o artigo antigo);
      - `servidor.online = false;` e `await telemovel.sync.recarregarTudo();`
      - `servidor.online = true;` e `await telemovel.sincronizar();`
      - esperar que os nomes contenham `'Antigo'`, `'Banana'` e `'Leite'`.
   4. `'Apagar tudo: descartar a fila limpa a cache, mesmo sem rede'`:
      - criar uma alteração pendente: `await telemovel.lista.incluir(lojaId: lidl, artigoId: banana);`
      - `servidor.online = false;`
      - `await LocalSyncRepository(telemovel.base, telemovel.sync).recarregarTudo(descartarPendentes: true);`
      - esperar a cache vazia (artigos, itens e lojas vazios) e `await telemovel.base.pendentesPorEnviar()` vazio.

   Correr `flutter test test/sync/sincronizacao_test.dart --reporter compact` e colar a saída no relatório. **Esperado antes da correção:** o teste 1 falha; os testes 2, 3 e 4 passam (protegem o comportamento que tem de ficar). Se o teste 1 passar ou algum dos outros falhar, PARAR e registar.
3. **T3 · Correção no `Sincronizador`.** Em `sincronizador.dart`, `recarregarTudo` passa a:
   ```dart
   /// Volta a puxar tudo (ex.: depois de importar no servidor). Só limpa os
   /// cursores: a cache fica visível até as linhas novas chegarem, mesmo que
   /// a rede caia a meio.
   Future<void> recarregarTudo() async {
     for (final tabela in tabelasSync) {
       await base.gravarEstado('cursor:$tabela', null);
     }
     await sincronizar();
   }
   ```
   Não mudar mais nada no ficheiro.
4. **T4 · "Apagar tudo" continua a apagar a cache.** Em `sync_repository.dart`, `LocalSyncRepository.recarregarTudo` passa a:
   ```dart
   @override
   Future<void> recarregarTudo({bool descartarPendentes = false}) async {
     if (descartarPendentes) {
       // A fila foi descartada: as linhas que ela criou na cache nunca
       // chegaram ao servidor e têm de sair, mesmo sem rede.
       await _base.delete(_base.pendentes).go();
       await _base.limparCache();
     }
     await _sincronizador?.recarregarTudo();
   }
   ```
   Em `importar_exportar_page.dart`, linhas 429 e 430, o comentário passa a: `// Depois de recarregar: os artigos já existem no servidor e os aliases vão pela fila, como as outras escritas.` (partir em 2 linhas `//`, como está). Não mudar o código à volta.
   Correr outra vez o ficheiro de testes do T2: os 4 testes passam.
5. **T5 · Verificação e documentação.**
   - Correr a verificação (secção 4) e o `graphify update .`.
   - Neste ficheiro: marcar "A · … [x] (data)" e escrever uma linha de estado.
   - Em `docs/ESTADO.md`, pôr na "Fase atual": "Fase 25 · bloco A feito; a seguir a revisão (bloco B)".
   - Em `docs/planning/notas.md`:
     - apagar o ponto "Comportamento conhecido: se a rede cair a meio do `recarregarTudo()` …";
     - juntar: "Restaurar a cópia JSON com `substituir` (e "Apagar todos os dados") passa por `reiniciado_em` → `limparCache()`: se a rede cair a meio da receção, a cache fica incompleta até à próxima tentativa (Fase 25, D3)."
   - Em `docs/architecture/sincronizacao.md`, secção "Regras", a seguir à linha do `reiniciado_em`, juntar: "`recarregarTudo` (depois de uma importação) só limpa os cursores `cursor:%`: puxa tudo outra vez sem apagar a cache nem os painéis guardados. Com `descartarPendentes` ("Apagar todos os dados"), apaga a fila e a cache antes (Fase 25)."

**Restrições**
- Inspecionar o código existente antes de alterar qualquer ficheiro.
- Proibido alterar ficheiros fora da secção 2, salvo se for indispensável para os critérios de aceitação. Se acontecer, justificar no relatório.
- Proibido mudar `base_local.dart` (incluindo `limparCache`), `_reiniciado`, `puxar`, `enviar` e a interface em `repositorios.dart`.
- Proibido adicionar ou atualizar dependências (`pubspec.yaml`) e alterar a configuração de build.
- Proibido inventar APIs, métodos ou opções. Na dúvida, parar e registar.
- Nenhum teste que já existe é apagado, saltado ou enfraquecido.
- Cumprir a secção "Segurança" do `AGENTS.md`: nada de `flutter run`, `flutter install` nem `flutter test` com `-d`; sem `git commit`, `push` nem `reset`.
- Se algo no código não bater certo com a secção 0, PARAR, não improvisar e registar no relatório.

**Critérios de aceitação**
1. O teste 1 do T2 falhou antes da correção e passa depois (saídas coladas no relatório). Os testes 2, 3 e 4 passam antes e depois.
2. `Sincronizador.recarregarTudo` não chama `limparCache` nem apaga linhas da cache; só limpa os cursores das tabelas de `tabelasSync` e chama `sincronizar()`.
3. `LocalSyncRepository.recarregarTudo(descartarPendentes: true)` apaga a fila e chama `limparCache()` antes de recarregar.
4. `git diff --stat` só mostra os ficheiros da secção 2.
5. `dart format`, `flutter analyze` (sem avisos) e `flutter test` passam (secção 4).
6. Este plano, o `ESTADO.md`, o `notas.md` e o `sincronizacao.md` estão atualizados (T5).

### B · Revisão e portão [x] (2026-12-01; diff revisto, format, analyze e 807 testes a passar e 1 saltado; sem a correção, o teste 1 falhou; builds web e APK release feitos; o utilizador confirmou o portão)
Do revisor e do utilizador; o executor não entra aqui.
- O revisor revê o diff e volta a correr os três comandos da secção 4.
- O revisor faz o build web e o build do APK release (comandos do portão no `AGENTS.md`).
- O utilizador instala o APK por cima, com `adb install -r` (nunca desinstalar primeiro), e confirma:
  1. importar um talão em PDF com rede: o Histórico, a Lista e os Artigos mostram os dados novos, como antes;
  2. "Apagar todos os dados" **não** se testa no telemóvel real (apaga os dados). Fica coberto pelo teste 4.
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
Escrever `docs/planning/fase-25-A-report.md` com:
0. o commit base (saída de `git rev-parse HEAD` e `git status --porcelain` antes de começar);
1. os ficheiros alterados e, se algum estiver fora da secção 2, porquê;
2. os comandos executados, com a **saída real** colada (as últimas linhas de cada um; não resumir com "passou"), incluindo a falha do teste 1 no T2;
3. os critérios de aceitação 1 a 6: cumprido ou não cumprido, um a um;
4. as limitações, dúvidas e desvios ao plano;
5. os bugs encontrados fora do âmbito (não corrigir, só registar).
