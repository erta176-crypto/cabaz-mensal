# Cabaz Mensal · regras para agentes

App Flutter (Android e web no GitHub Pages) sobre Supabase para registar compras de supermercado. Responder sempre em português de Portugal, de forma direta, técnica e concisa.

Este ficheiro é a fonte única das regras para qualquer agente de código neste repositório: o executor (Kilo Code) e o revisor (Claude Code, que o lê através de `@AGENTS.md` no `CLAUDE.md`). Em caso de conflito com o plano de uma fase, a secção "Segurança" prevalece sempre.

## Papéis
- **Executor** (Kilo Code; por exemplo DeepSeek): faz um bloco do plano aprovado e entrega o relatório. Não faz commit nem push (ver Segurança).
- **Revisor** (Claude Code, Opus): escreve o plano e o prompt de cada bloco, revê o diff, volta a correr a verificação, faz as verificações no Supabase (só leitura), faz o commit depois de aprovar e trata do portão.
- **Utilizador:** aprova o plano, aplica as migrações no SQL Editor, confirma o portão e autoriza o push.

## Idioma
Português de Portugal (pt-PT) em relatórios, textos da UI, comentários, documentação e mensagens de commit. Código, identificadores, APIs e comandos seguem a convenção que já existe no projeto.

## Prioridades
1. Correção e fiabilidade
2. Eficiência no desenvolvimento
3. Poupança de tokens e de contexto
4. Arquitetura simples, limpa e sustentável
5. Organização e legibilidade
6. Qualidade visual e experiência do utilizador
7. Desempenho e facilidade de manutenção

## Projeto
- App de compras e gastos de supermercado, com dados locais e sincronização com o Supabase (projeto `sspirpebdphhungawdlt`, eu-west-1).
- applicationId da app real: `pt.cabazmensal.app`. Está instalada no telemóvel do utilizador, com dados locais que podem não estar sincronizados.
- Estado do projeto: `docs/ESTADO.md`. Planos das fases: `docs/planning/`.

### Stack (confirmada no `pubspec.yaml`, no `pubspec.lock` e no CI a 2026-11-29)
- Flutter 3.47.5, fixo nos dois workflows do CI (subir o local e o CI juntos; ver `docs/planning/notas.md`). Dart `^3.13.4`.
- Estado e injeção: `flutter_riverpod` 3.4.3, com `Provider`, `StreamProvider` e `FutureProvider` escritos à mão (sem gerador de código). Navegação: `go_router`.
- Base local: `drift` com `drift_flutter`. Na web usa `web/drift_worker.js` e `web/sqlite3.wasm`. O código gerado (`lib/data/local/base_local.g.dart`) está no git.
- Servidor: `supabase_flutter` (Auth, PostgREST e RPCs em SQL), com uma Edge Function em Deno (`supabase/functions/precos-pingo-doce/`).
- Outros pacotes:
  - `fl_chart` 1.2.0 (decisão 0006);
  - `pdfrx` 2.6.5 para ler PDFs (decisão 0010) e `pdf` para os escrever;
  - `google_mlkit_text_recognition` 0.17.1 (OCR, só Android; decisão 0012);
  - `local_auth` 3.0.2 (decisão 0013);
  - `excel_community`, `csv`, `file_picker`, `image_picker`, `share_plus`, `connectivity_plus`, `intl`, `uuid` e `google_fonts`.
- Lints: `flutter_lints`.

### Arquitetura e convenções
- `lib/core/`: tema, formatos e router.
- `lib/domain/`: modelos e regras puras (sem Flutter nem rede).
- `lib/data/`: a única camada que fala com o Supabase e o drift.
  - `repositorios.dart` tem as interfaces abstratas;
  - `local/` tem as implementações com a cache drift;
  - `supabase/` tem as leituras e RPCs só com rede;
  - `sync/` tem a fila e o sincronizador;
  - `providers.dart` liga tudo.
- `lib/features/<ecrã>/`: a UI e a lógica pura do ecrã (`*_logica.dart`). Também `lib/import/` e `lib/export/`. Mapa completo: `docs/architecture/mapa.md`.
- Escrita:
  - na cache drift e numa fila enviada quando há rede (`docs/architecture/sincronizacao.md`);
  - compras e linhas só existem no servidor;
  - eliminar marca `apagado_em`.
- Dados:
  - dinheiro em cêntimos inteiros e pesos em gramas;
  - UUID gerados no cliente, `atualizado_em` em todas as tabelas e RLS por `user_id`.
- RPCs de leitura: `language sql`, `stable`, `security invoker`, `set search_path = ''`, `grant` só a `authenticated`.
- Testes:
  - `flutter_test`, com o servidor falso e o drift em memória (`test/sync/`); nenhum teste usa o Supabase real;
  - os testes com dados reais (`test/integracao/`, `test/taloes/*reais*`) saltam sozinhos sem `dados-privados/`.

## Por onde começar
1. `docs/ESTADO.md`: a fase atual, o que está feito, o que está pendente e as decisões em aberto.
2. O plano da fase em `docs/planning/`: ler por completo antes de começar.
3. Graphify: o que existe no código e como se liga (ver a secção Graphify).
4. Só depois, os ficheiros e as linhas que estes indicarem.

## Fluxo de cada tarefa
Uma tarefa de cada vez: planear (lista curta de passos e ficheiros a tocar), executar, verificar, e só depois passar à seguinte.

1. Compreender o objetivo; ler `docs/ESTADO.md` e o plano da fase.
2. Consultar o graphify; abrir só os ficheiros e as linhas indicados.
3. Confirmar o estado real antes de assumir. Separar sempre: existe / confirmado / proposto / por decidir.
4. Decisão relevante → parar e perguntar (ver Decisões). Decisão trivial → seguir as convenções do projeto.
5. Implementar a solução mais simples e robusta (ver Código).
6. Validar (ver Comandos de validação) e mostrar a saída real.
7. Correr `graphify update .` e mostrar que correu.
8. Atualizar `docs/` (ver Documentação).
9. Entregar o relatório. O revisor revê e faz um commit pequeno, com uma linha a dizer o que ficou por fazer.

## Decisões e aprovação
- O plano é aprovado por fase (`docs/planning/fase-N.md`). Dentro do plano aprovado, cada tarefa avança sem pedir aprovação.
- Parar e perguntar quando houver ambiguidade ou mais de uma abordagem válida com impacto em arquitetura, dados, funcionalidade ou UX. Formato:
  - Opção A — … Vantagem: … Desvantagem: …
  - Opção B — … Vantagem: … Desvantagem: …
  - Recomendação: …
- Não reabrir decisões registadas em `docs/decisions/` nem no plano aprovado.

## Não inventar
- Não inventar APIs, parâmetros, pacotes, versões, ficheiros, tabelas, colunas, estados da app nem decisões. Confirmar no código, no `pubspec.lock`, na documentação oficial (pub.dev, Supabase) ou no esquema real da base de dados.
- Se não está confirmado, dizer "não confirmei" e verificar; não adivinhar. Na dúvida, parar e registar.
- Nenhuma tarefa está feita sem prova: nunca afirmar que os testes passaram sem os ter executado.

## Código
- Código mínimo:
  - sem abstrações para um só uso, sem configurabilidade não pedida e sem tratamento de erros para cenários impossíveis;
  - exceção: as interfaces de repositório que o projeto já exige.
- Se existir uma solução mais simples do que a pedida, dizer antes de implementar.
- Alterações cirúrgicas:
  - seguir o estilo existente; cada linha alterada liga-se ao pedido;
  - remover só o que a própria alteração deixou órfão;
  - não refatorar por iniciativa própria;
  - código morto antigo e tudo o que estiver fora do âmbito vai para `docs/planning/notas.md`.
- Bug: primeiro um teste que o reproduz (falha), depois a correção (passa).
- Cada lógica nova leva teste. Nenhum teste é apagado, saltado ou enfraquecido para ficar verde.
- Pacotes e configuração de build: um pacote novo só entra se a fase o nomear (confirmar antes a licença e o suporte web). A configuração de build só muda se estiver prevista.
- Seguir as convenções da secção Projeto e as regras de UI do plano da fase (dropdowns em vez de chips, menu "⋮", paleta).
- Peças partilhadas: alterar só se o plano da fase o indicar, e antes de editar mostrar o impacto segundo o grafo, numa linha. São elas:
  - `pubspec.yaml`, `lib/main.dart` e o router;
  - os repositórios (`lib/data/repositorios.dart` e implementações);
  - a base local (`lib/data/local/base_local.dart`) e os providers (`lib/data/providers.dart`);
  - as entidades (`lib/domain/*.dart`) e as migrações SQL (`supabase/migrations/`).

## UI/UX
- Reutilizar o tema e os componentes existentes antes de criar novos; manter consistência entre ecrãs.
- Verificar em claro e escuro, abaixo e acima do corte de 800 px, com `flutter run -d chrome` (nunca no telemóvel; ver Segurança).
- Acessibilidade: semântica nos controlos, contraste e áreas de toque ≥ 48 px. O texto nunca encolhe (decisão 0016).

## Comandos de validação
Em cada tarefa (os três têm de passar; mostrar a saída real):
```
dart format --set-exit-if-changed lib test
flutter analyze
flutter test --reporter compact
```
- O `analyze` não pode ter avisos. O `dart format .` falha no Windows depois de um build Android (caminho longo em `build/`), por isso usa-se `lib test`.
- `flutter test` só na máquina, sem `-d`.

Quando for preciso:
- `flutter pub get`, depois de mudar o `pubspec.yaml` (só se a fase o pedir);
- `dart run build_runner build --delete-conflicting-outputs`, só ao mudar as tabelas drift; o `.g.dart` gerado vai no commit;
- `deno test`, em `supabase/functions/precos-pingo-doce/`, ao mexer na Edge Function;
- `graphify update .`, no fim de cada tarefa que altere código.

Portão da fase (revisor ou utilizador; detalhe em `docs/testing/portoes.md`):
```
MSYS_NO_PATHCONV=1 flutter build web --release --base-href /cabaz-mensal/ --dart-define-from-file=env/local.json
flutter build apk --release --dart-define-from-file=env/local.json
flutter run -d chrome --dart-define-from-file=env/local.json
```
- O `MSYS_NO_PATHCONV=1` só é preciso no Git Bash.
- O CI (`.github/workflows/build-apk.yml` e `deploy-web.yml`) corre o `analyze`, os testes e os builds com `env/ci.json` em cada push para o `main`.

## Segurança (obrigatório)
- **Telemóvel:**
  - NUNCA correr no telemóvel ligado por USB: `flutter run`, `flutter drive`, `flutter install`, `flutter test integration_test/...`, nem nenhum comando com `-d <telemóvel>` (`-d chrome` é permitido).
  - Já aconteceu: `flutter test integration_test/... -d <telemóvel>` desinstalou `pt.cabazmensal.app` e apagou os dados locais do utilizador.
  - Nunca usar `adb uninstall`, `pm clear` nem nenhum comando que apague dados no telemóvel.
- **Instalar no portão:** o revisor ou o utilizador instala o APK release da app real por cima, com `adb install -r` (nunca desinstalar primeiro).
- **Provas no telemóvel:** só se o plano da fase as pedir explicitamente, e sempre por este procedimento:
  1. compilar um APK à parte, num worktree temporário com applicationId `.prova` e um `lib/main_prova.dart` criado lá (não existe no `main`): `flutter build apk --release -t lib/main_prova.dart`;
  2. antes: `adb shell pm list packages | grep cabaz`, e confirmar que `pt.cabazmensal.app` está instalado;
  3. instalar com `adb install -r` (nunca desinstalar primeiro), abrir com `adb shell am start ...` e ler o `adb logcat`;
  4. depois: repetir o passo 2 e confirmar que `pt.cabazmensal.app` continua instalado;
  5. no Git Bash, usar `MSYS_NO_PATHCONV=1` nos comandos `adb` com caminhos.
- **Migrações SQL:**
  - o executor só cria o ficheiro em `supabase/migrations/` e nunca corre SQL contra o projeto remoto (nem `supabase db push`);
  - o utilizador aplica as migrações no SQL Editor (decisão 0002);
  - o revisor só faz leituras (SQL de verificação, logs e advisors) e nunca escreve nem altera o esquema.
- **Git:**
  - o executor não faz `git commit`, `git push` nem `git reset`, e não muda de branch;
  - o revisor faz o commit depois de aprovar cada bloco;
  - o push só se faz depois de o utilizador confirmar o portão da fase.
- **Dados privados:** nunca commitar `dados-privados/` nem `env/`. O repositório é público: nada de ids, e-mails, chaves nem valores reais do utilizador em ficheiros versionados.
- **Obsidian:** não usar skills do Obsidian nem a exportação `--obsidian` do graphify.

## Graphify
- Antes de qualquer `grep`, pesquisa ou leitura de ficheiros:
  - `graphify query "<pergunta>"` para perguntas gerais;
  - `graphify explain "<conceito>"` para uma classe, função ou tabela;
  - `graphify path "<A>" "<B>"` para a ligação entre duas peças.
- Pôr esta regra no prompt de qualquer subagente que explore código.
- Ficheiros de `graphify-out/` alterados depois de hooks ou atualizações são esperados e não são motivo para saltar o graphify. Só se salta se a tarefa for sobre o próprio grafo estar errado, ou se o utilizador o disser.
- O grafo:
  - está em `graphify-out/`, é só local (`.gitignore`) e só de código: `docs/` está excluído (decisão 0004);
  - `.graphifyignore` exclui `web/drift_worker.js`, `web/sqlite3.wasm`, `build/`, `dados-privados/`, `env/` e `docs/`;
  - `graphify update .` só analisa o código, sem custo de API. Correr depois de alterar `lib/`, `test/` ou `supabase/migrations/`, e colar a saída no relatório.
- Limitação: os nós SQL (tabelas, funções como `public.concluir_compra`) não estão ligados ao Dart que os chama por texto (`rpc('...')`, `from('...')`). Para o impacto na base de dados, completar o grafo com uma pesquisa por esse nome no Dart.
- Se existir `graphify-out/wiki/index.md`, usá-lo para navegação geral.
- `graphify-out/GRAPH_REPORT.md` só para revisão geral da arquitetura, ou quando query/path/explain não chegarem.

## Documentação (`docs/`)
- Todo o Markdown de planeamento, arquitetura, decisões e testes vive em `docs/`. Na raiz ficam só `AGENTS.md`, `CLAUDE.md` e `README.md`.
- O que vai em cada sítio:
  - `docs/ESTADO.md`: curto; fase atual, feito, em curso, próximo e decisões em aberto. Aponta para os outros ficheiros, não os repete;
  - `docs/planning/`: `fase-N.md` (plano aprovado, com as tarefas marcadas à medida que ficam feitas) e `notas.md` (fora do âmbito);
  - `docs/architecture/`: `visao-geral.md`, `mapa.md` (pastas e ficheiros) e `sincronizacao.md` (regras de sync);
  - `docs/decisions/`: uma decisão por ficheiro, `NNNN-titulo.md`;
  - `docs/testing/portoes.md`: verificação e portões.
- No fim de cada tarefa:
  - atualizar `ESTADO.md` e marcar a tarefa no plano da fase;
  - decisão nova → ficheiro novo em `decisions/`;
  - pastas, ficheiros, tabelas, funções ou regras de sync novos → `mapa.md` ou `sincronizacao.md`.

## Poupar tokens
- Nunca ler pastas inteiras, `build/`, `.dart_tool/`, ficheiros gerados (`*.g.dart`) nem o `pubspec.lock` sem motivo. Usar `rg` em vez de ler ficheiros para "ver o que há".
- Não repetir código nem ficheiros na resposta; mostrar só o diff ou o caminho e a linha.
- Respostas curtas: o que mudou, o resultado da verificação e o que falta. Sem resumos do que já foi dito.
- Comandos com saída filtrada (`flutter test --reporter compact`, `| tail -40`).

## Regras do executor
- Ler o plano da fase por completo antes de começar e fazer só o bloco pedido. Não sair do âmbito.
- Inspecionar o código existente antes de alterar ficheiros, e respeitar a arquitetura e as convenções deste ficheiro.
- Cumprir a secção "Segurança".
- Correr os comandos de verificação e colar a saída real no relatório.
- Escrever sempre o relatório no formato pedido pelo plano, mesmo que o bloco falhe:
  - ficheiros alterados;
  - validações executadas e não executadas;
  - desvios ao plano;
  - dúvidas e bugs encontrados.
