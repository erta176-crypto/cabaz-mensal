# Fase 24 · Bloco B · Relatório

**Executor:** GLM 5.3 (Kilo Code) · **Data:** 2026-12-01

## 0. Commit base (antes de alterar ficheiros)

```
$ git rev-parse HEAD
97257eb9c7264a049483e74d9fc81300a60e5445

$ git status --porcelain
(sem saída — working tree limpo)
```

O commit base é o do bloco A ("Fase 24 bloco A: a cópia JSON leva os orçamentos"), ou seja, o pré-requisito do bloco B está cumprido.

## 1. Ficheiros alterados

- `supabase/migrations/20261203000000_fase24_orcamentos_copia.sql` (novo, T4): `create or replace function public.importar_seed` igual ao de `20261130000000_fase18_embalagem.sql` com as 2 mudanças do plano (insert de `orcamentos` a seguir ao de `itens_lista`; contagem `'orcamentos'` a seguir a `'itens_lista'` no retorno). **Não aplicada** (nenhum SQL contra o servidor).
- `lib/import/seed_modelo.dart` (T5): classe `SeedOrcamento` a seguir a `SeedPreco`; campo `SeedFicheiro.orcamentos`; leitura em `_Leitor.ler` (`_lista('orcamentos', …, obrigatoria: false)` com dia 1, valor inteiro ≥ 0 e categoria opcional); validação em `_validarReferencias` (referência à categoria e repetidos por `AAAA-MM-DD|categoria`); import de `../domain/modelos.dart` (para `dataIso`, como o T5 previa).
- `lib/import/importar_seed.dart` (T6): `PayloadImportacao.orcamentos` e a chave `'orcamentos'` no `toJson`; `montarPayload(f, {novoId, utilizadorId})` com `StateError('Sem utilizador: não é possível importar os orçamentos.')` e orçamentos com `id = idOrcamento(utilizadorId, o.mes, categoria nova)`; `ImportadorSeed` com `utilizadorId` passado a `montarPayload`; comentário do topo atualizado no ponto 2.
- `lib/features/importar_exportar/importar_exportar_page.dart` (T7): só a criação do `ImportadorSeed` (passa `ref.read(utilizadorIdProvider)`); o import de `providers.dart` já existia.
- `test/copia_orcamentos_test.dart` (T2/T3): group `cópia JSON: restaurar orçamentos` com 6 testes; helpers `lerFixture`/`geradorIds`/`juntarOrcamentos` (padrão do `importar_seed_test.dart`); a fixture `seed_mini.json` não foi alterada.
- Documentação (T8): `docs/planning/fase-24.md` (B marcado), `docs/ESTADO.md`, `docs/planning/notas.md` (ponto do orçamento apagado), `docs/architecture/mapa.md` (linha da cópia JSON e linha da migração nova).
- Este relatório.

Nenhum ficheiro fora da secção 2 do bloco B.

## 2. Comandos executados (saída real, últimas linhas)

**Falha dos testes antes da mudança (T2)** — `flutter test test/copia_orcamentos_test.dart --reporter compact`, antes de mexer em `lib/` (falha de compilação, como previsto):

```
test/copia_orcamentos_test.dart:142:59: Error: No named parameter with the name 'utilizadorId'.
      final p = montarPayload(seed, novoId: geradorIds(), utilizadorId: 'u1');
                                                          ^^^^^^^^^^^^
lib/import/importar_seed.dart:60:19: Context: Found this candidate, but the arguments don't match.
PayloadImportacao montarPayload(SeedFicheiro f, {String Function()? novoId}) {
test/copia_orcamentos_test.dart:173:9: Error: No named parameter with the name 'utilizadorId'.
        utilizadorId: 'u1',
        ^^^^^^^^^^^^
test/copia_orcamentos_test.dart:98:19: Error: The getter 'orcamentos' isn't defined for the type 'SeedFicheiro'.
      expect(seed.orcamentos, isEmpty);
                  ^^^^^^^^^^
```

Depois da implementação, o mesmo comando:

```
$ flutter test test/copia_orcamentos_test.dart --reporter compact
00:04 +9: All tests passed!
```

(9 testes: os 3 do bloco A e os 6 novos.)

```
$ dart format --set-exit-if-changed lib test
Formatted 174 files (0 changed) in 1.63 seconds.
```

```
$ flutter analyze
Analyzing cabaz-mensal...
No issues found! (ran in 14.9s)
```

```
$ flutter test --reporter compact
03:02 +803 ~1: 1 skipped test.
03:02 +803 ~1: All other tests passed!
```

(803 a passar e 1 saltado, que já o era — os testes com dados reais, sem `dados-privados/`.)

```
$ graphify update .
  AST extraction: 8/8 uncached files (100%)
[graphify watch] Rebuilt: 3537 nodes, 5090 edges, 184 communities
[graphify watch] graph.json, graph.html and GRAPH_REPORT.md updated in graphify-out
Code graph updated. For doc/paper/image changes run /graphify --update in your AI assistant.
```

**Diff entre as duas versões da função `importar_seed`** (extraídas das duas migrações para ficheiros temporários; critério 6):

```
$ git diff --no-index -- seed18.sql seed24.sql
@@ -74,6 +74,11 @@ begin
   from jsonb_to_recordset(payload -> 'itens_lista')
     as x(id uuid, loja_id uuid, artigo_id uuid, qtd_padrao numeric, incluido boolean);

+  insert into public.orcamentos (id, mes, categoria_id, valor_cent)
+  select id, mes, categoria_id, valor_cent
+  from jsonb_to_recordset(payload -> 'orcamentos')
+    as x(id uuid, mes date, categoria_id uuid, valor_cent integer);
+
   return jsonb_build_object(
@@ -83,6 +88,7 @@ begin
     'linhas_compra', (select count(*) from public.linhas_compra where user_id = uid),
     'registos_preco', (select count(*) from public.registos_preco where user_id = uid),
     'itens_lista', (select count(*) from public.itens_lista where user_id = uid),
+    'orcamentos', (select count(*) from public.orcamentos where user_id = uid),
     'compras_rever', (select count(*) from public.compras where user_id = uid and rever),
```

Estado final (`git status --porcelain`):

```
 M docs/ESTADO.md
 M docs/architecture/mapa.md
 M docs/planning/fase-24.md
 M docs/planning/notas.md
 M lib/features/importar_exportar/importar_exportar_page.dart
 M lib/import/importar_seed.dart
 M lib/import/seed_modelo.dart
 M test/copia_orcamentos_test.dart
?? supabase/migrations/20261203000000_fase24_orcamentos_copia.sql
```

## 3. Critérios de aceitação (B)

1. **Cumprido.** Os testes falharam antes com erro de compilação (saída na secção 2) e passam depois (`+9`).
2. **Cumprido.** Cópia sem a lista continua a ler (teste "cópia sem orçamentos continua a ler") e a importar como antes: todos os testes existentes do seed passaram sem mudanças (803 a passar; o diff em `test/` só acrescenta no `copia_orcamentos_test.dart`).
3. **Cumprido.** Cada caso inválido sozinho lança `SeedInvalido` (teste "recusa orçamentos inválidos"): dia ≠ 1, valor negativo, valor não inteiro (12.5), categoria inexistente e repetidos; uma mensagem por problema (o `_Leitor` acumula erros).
4. **Cumprido.** O id é `idOrcamento(utilizador, mês, categoria nova)` (testes "o id é o do utilizador que importa" e "exportar e restaurar mantém os orçamentos").
5. **Cumprido.** Exportar e restaurar com "substituir" mantém os orçamentos (teste f, com `BaseEmMemoria`/`FakeDadosRepository`: 2 linhas em `base.t('orcamentos')` com os ids certos).
6. **Cumprido.** A migração existe, não foi aplicada e o corpo só difere nas 2 mudanças do T4 (diff na secção 2).
7. **Cumprido.** Os testes existentes passam sem mudanças; nenhuma chamada existente a `montarPayload`/`ImportadorSeed` em `test/` foi alterada (os parâmetros novos são opcionais; só a página ganhou o `utilizadorId`).
8. **Cumprido.** O `git status`/`diff --stat` só mostra os ficheiros da secção 2 do bloco B (código, testes e a documentação do T8).
9. **Cumprido.** `dart format` (0 alterações), `flutter analyze` (sem problemas) e `flutter test` (803 + 1 saltado) passam.
10. **Cumprido.** `fase-24.md` (B marcado), `ESTADO.md`, `notas.md` e `mapa.md` atualizados (T8).

## 4. Limitações, dúvidas e desvios

- **Aresta registada para o revisor (SQL seguido à letra do T4):** o `ja_tem` da RPC continua a olhar só para lojas/artigos/compras. Uma conta com orçamentos mas sem nenhuma dessas três tabelas, ao importar sem "substituir" uma cópia com orçamentos do mesmo mês/categoria, pode colidir em `orcamentos_unico` (23505), porque os ids são determinísticos por utilizador; a página só pergunta "substituir" quando `temDados()` segue a mesma regra. Caso raríssimo (conta sem compras mas com orçamentos); não corrigi por estar fora do SQL especificado no plano. As apps antigas continuam a funcionar (sem a lista, `jsonb_to_recordset` de null dá 0 linhas — confirmado pelo revisor na secção 0).
- Sem a migração aplicada, a app nova restaura a cópia sem os orçamentos e sem erro — já previsto pelo plano (secção 1 e passo C.2: aplicar a migração **antes** do APK novo).
- **Desvio mínimo:** acrescentei um comentário de 2 linhas em `importar_seed.dart` antes do loop dos orçamentos (o id determinístico), análogo ao comentário que o bloco A pôs no `exportar.dart`; fora disso, nada fora das tarefas.
- Nota menor: o `git diff` mostra os avisos habituais de LF→CRLF do Windows (autocrlf) sobre os ficheiros mexidos; sem impacto no conteúdo.

## 5. Bugs encontrados fora do âmbito

Nenhum (a aresta do ponto 4 é uma dúvida de comportamento da RPC nova, não um bug do código existente).
