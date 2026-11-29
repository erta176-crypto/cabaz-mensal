# Comparação de preços · P1 · Conector do Pingo Doce

**Estado:** T1 a T4 feitas (2026-11-29); portão verificado, à espera da confirmação do utilizador. Uma migração (tabelas e agendamento), uma Edge Function e testes em Deno; sem mudanças na app Flutter. Depois de aprovado, as tarefas avançam sem pedir aprovação (decisão 0005).

**Objetivo:** ter, no Supabase, o preço atual de uma lista de produtos do Pingo Doce, atualizado uma vez por dia por uma Edge Function, isolado do resto da app. A app ainda não mostra nada (isso é o P2).

Decisões do utilizador (2026-11-25): loja **Pingo Doce** (opção A); aceita o risco dos termos com os limites de D3 (uso pessoal, 1 vez por dia, só páginas de produto permitidas, poucos pedidos e espaçados); a Edge Function e o agendamento são **publicados pelo utilizador** (opção A, como as migrações, decisão 0002).

## 0. O que existe (confirmado, 2026-11-25)
- **Roteiro** (`P0-modelo-dados.md`): P1 = primeiro conector numa Edge Function, isolado; P2 = ecrã Comparar com pesquisa por nome; P3 = scan do código de barras. O P0 esboçou `precos_online` (global, sem `user_id`, uma linha por produto, `valido_ate = obtido_em + 30 dias`) e `precos_online_historico`; `precos_atuais` já tem `fonte`.
- **Artigos com EAN:** 1 de 791. A ligação produto → artigo não pode ser pelo EAN; fica para o P2 (pesquisa por nome).
- **Pingo Doce, `robots.txt`:** permite `/home/produtos/…`; proíbe a pesquisa (`/Search-…`), as APIs (`/on/demandware.store/…`, `/Service-…`) e as listas filtradas (`*?cgid=*`). Uma linha `Sitemap:` → `https://www.pingodoce.pt/home/sitemap_index.xml`, com 3 ficheiros (2 de produtos; o primeiro tem ≈10 MB, estimativa ≈25 000 URLs) e `lastmod` diário.
- **Pingo Doce, termos** (`/termos-condicoes/`, versão de 2026-05-04): proíbem a cópia e reprodução de conteúdos sem autorização; não falam de robôs. Risco aceite pelo utilizador.
- **Página de produto** (`/home/produtos/<cat>/<subcat>/<slug>-<id>.html`, ≈600 KB): HTTP 200 sem JavaScript; JSON-LD `Product` com `name`, `brand.name`, `sku`/`mpn` (= id), **sem preço e sem EAN**. O preço está no HTML inicial: `<span class="value" content="9.89">`; o preço anterior em "PVPR …"; promoções em `product-promotion-info`. O EAN não aparece na página.
- **Supabase:** `pg_cron`, `pg_net` e `http` disponíveis e não instalados; `supabase_vault` instalado. Edge Functions no plano gratuito: 150 s de duração e **2 s de CPU por pedido**, 256 MB.
- **PC:** Deno 2.9.8 instalado; CLI do Supabase não instalada.

## 1. Decisões
| # | Decisão |
|---|---|
| D1 | **O que se lê:** só as páginas de produto de uma lista de **produtos seguidos** (`produtos_online_seguidos`: URL e id do Pingo Doce). Não se lê o `sitemap` inteiro na função (≈10 MB arrisca os 2 s de CPU); no P1 a lista é preenchida à mão (SQL ou painel) com ≈10 produtos que compras. Encontrar produtos pelo nome é o P2. |
| D2 | **Tabelas** (globais, sem `user_id`; leitura para `authenticated`; escrita só pela função com a chave secreta): `produtos_online` (`cadeia`, `codigo` (id do Pingo Doce), `url`, `nome`, `marca`, `preco_cent`, `por_kg`, `preco_antes_cent` (preço riscado da promoção), `medida` (texto, ex.: "1 L | 1,35 €/L"), `promocao` (texto), `obtido_em`, `valido_ate`, `tentado_em`, `erro`; chave `(cadeia, codigo)`, `upsert`; tudo opcional menos a chave e o URL, porque uma tentativa falhada grava só o erro) e `produtos_online_seguidos` (`cadeia`, `codigo`, `url`, `seguido_em`). Sem histórico no P1 (o P0 deixou `precos_online_historico` para quando houver mais de uma loja ou para o P2). Nomes do P0 ajustados: "produtos" em vez de "precos", porque guardam o produto e o preço. |
| D3 | **Limites (aceites pelo utilizador):** `User-Agent` com o nome da app e "uso pessoal"; só `/home/produtos/…` (verificado antes de cada pedido); um pedido de cada vez, com ≥ 3 s entre pedidos; no máximo 20 páginas por execução e 1 execução por dia; sem imagens nem outros recursos; com HTTP 403 ou 429, a execução para e fica registado. |
| D4 | **Leitura da página:** nome, marca e id pelo JSON-LD; preço pelo `content` de `span.value` dentro de `.prices .sales`; PVPR e texto da promoção quando existirem. Se o preço não se encontrar, a linha fica com `erro` e o preço anterior não se apaga. Funções puras, testadas em Deno com páginas fictícias com a mesma estrutura. |
| D5 | **Agendamento:** `pg_cron` + `pg_net` chamam a função 1 vez por dia (de madrugada). A chave que o agendamento usa fica no Vault (nunca no repositório). Se a função falhar, nada na app depende dela. |
| D6 | **Publicação (opção A):** o código fica em `supabase/functions/precos-pingo-doce/`; o utilizador publica-o no painel do Supabase (Edge Functions → Deploy) e aplica a migração no SQL Editor. Eu dou o código e os passos, e verifico depois (SQL, logs, advisors). |
| D7 | **Fica para depois:** ligar a `precos_atuais`/`PrecoAtual` (P2: precisa da ligação produto → artigo), histórico, outras lojas, ler o `sitemap` (P2, para a pesquisa por nome; noutra função, por partes). Confirmar no P1 se o `pg_cron` evita a pausa do plano gratuito ao fim de 7 dias sem atividade (o P0 deixou-o por confirmar). |

## T1 · Função de leitura (Deno, local) [x] (2026-11-25)
- Feito: `supabase/functions/precos-pingo-doce/ler.ts` (funções puras: `lerProduto`, `urlPermitido`, `codigoDoUrl`, `escolherPorAtualizar`, `linhaParaGravar`), `index.ts` (a função: lê os seguidos, escolhe até 20 pelos mais antigos, pede com os limites de D3, grava por `upsert` no REST, sem pacotes) e `ler_test.ts` (12 testes Deno com páginas fictícias). `deno test`, `deno check`, `deno fmt --single-quote` e `deno lint` verdes.
- 3 páginas reais (detergente, néctar em promoção, maçã ao peso), guardadas só na pasta temporária e apagadas: as 3 leem certo (preço, preço riscado, por kg, medida, promoção); ≈1,2 ms de processamento por página.
- Visto pelo caminho (muda o plano): o preço anterior de uma promoção é o preço riscado (`.strike-through.list`), não o PVPR (preço recomendado, que nem sempre existe e fica de fora); ao peso o preço é por kg ("€/Kg"), daí `por_kg`; alguns URLs de produto não têm categoria (`/home/produtos/<slug>-<id>.html`); o servidor ignora pedidos parciais (`Range`): ler o `sitemap` é sempre o ficheiro inteiro (≈10 MB; o primeiro tem 11 440 URLs de produto). O JSON-LD não tem preço nem EAN.
- Primeiro os testes (`supabase/functions/precos-pingo-doce/ler_test.ts`, `deno test`), com páginas fictícias com a mesma estrutura: preço normal; com PVPR e promoção; sem preço (erro); JSON-LD em falta; URL fora de `/home/produtos/` recusado.
- `ler.ts` (funções puras: `lerProduto(html)`, `urlPermitido(url)`) e `index.ts` (lê a lista, pede as páginas com os limites de D3, faz `upsert`, devolve um resumo). A chave secreta vem do ambiente da função (`SUPABASE_SECRET_KEYS`, documentação do Supabase).
- Prova manual, no PC, com **uma** página real (`deno run`), sem gravar nada: o preço lido é o da página.

## T2 · Migração [x] (2026-11-25)
- Aplicada pelo utilizador. Confirmado: as 2 tabelas com RLS e só a política de leitura para `authenticated`; `pg_cron` 1.6.4 e `pg_net` 0.20.4; `cron.job` "precos-pingo-doce" ativo às 04:30 UTC; Vault só com `project_url` e `anon_key` (o valor tem a forma de um JWT; verificado sem o ler). `get_advisors`: nenhum aviso novo.
- No Vault, a primeira tentativa trocou os argumentos de `vault.create_secret(valor, nome)` e a chave ficou no nome (que não é cifrado); o segredo foi apagado e criado de novo pelo utilizador.
- Escrita (2026-11-25): `supabase/migrations/20261127000000_p1_produtos_online.sql` (tabelas, RLS só de leitura, `pg_cron` e `pg_net`, agendamento às 04:30 UTC, numa transação; "como desfazer" em comentário). O agendamento usa a chave `anon` (JWT, passa na verificação da função), guardada no Vault como `anon_key`; nunca no repositório.
- A função passou a recusar correr se a última tentativa foi há menos de 12 h (`podeCorrer`, com teste): quem tiver a chave pública não consegue pô-la a fazer pedidos ao site mais de duas vezes por dia. 13 testes Deno.
- A pedido do utilizador (2026-11-25), a função foi publicada por mim com o `deploy_edge_function` do MCP (versão 1, `verify_jwt` ligado), em vez de pelo painel (muda a D6 só neste passo). O Vault e a migração ficam com o utilizador: o Vault leva uma chave (não a escrevo eu) e o `apply_migration` está recusado nas permissões (decisão 0002).
- Antes de publicar, corrigido: com 403/429 a função parava sem registar a tentativa, e a proteção das 12 h não a travava; agora regista o erro nesse produto.
- Passos do utilizador, por esta ordem: (1) Vault: `project_url` e `anon_key`; (2) publicar a função `precos-pingo-doce` (painel → Edge Functions → Deploy a new function → editor: `index.ts` e `ler.ts`); (3) aplicar a migração; (4) inserir os produtos seguidos (SQL abaixo, com os URLs escolhidos no site).
- Produtos seguidos:
  ```sql
  insert into public.produtos_online_seguidos (cadeia, codigo, url)
  select 'pingo-doce', substring(u from '-(\d+)\.html$'), u
  from unnest(array[
    'https://www.pingodoce.pt/home/produtos/…-<id>.html'
  ]) as u;
  ```
- `supabase/migrations/2026112xxxxxxx_p1_produtos_online.sql`: as duas tabelas (D2), RLS (só `select` para `authenticated`; sem políticas de escrita: a função usa a chave secreta), índices, `create extension` de `pg_cron` e `pg_net`, e o agendamento diário (D5) a ler a chave do Vault.
- Passos para o utilizador: guardar a chave no Vault, aplicar a migração, publicar a função, inserir os ≈10 produtos seguidos (SQL pronto, com URLs que ele escolhe).
- Depois: `get_advisors` sem avisos novos; confirmar as extensões e o `cron.job`.

## T3 · Primeira execução e verificação [x] (2026-11-29)
- O agendamento correu sozinho 4 vezes (26 a 29/11, 04:30 UTC, todas `succeeded` em `cron.job_run_details`; resposta HTTP 200 no `net._http_response`). A chamada manual ficou dispensada: a de hoje seria recusada pela regra das 12 h e não acrescentava nada.
- Execução de 29/11 nos logs: 18 seguidos, 18 pedidos, 16 atualizados, 2 erros, sem paragem (sem 403/429); 66,6 s de duração, 89 ms de CPU, ≈11 MB de memória. Intervalo entre pedidos (pelo `tentado_em`): mínimo 3,3 s, máximo 5,6 s. Limites de D3 cumpridos.
- `produtos_online`: 16 com preço, `obtido_em` e `valido_ate` (+30 dias); 2 com `erro` "Preço não encontrado" (banana da Madeira 267720 e feijão-verde 538981): no site aparecem "Indisponível", sem preço. Comportamento certo.
- 3 preços comparados com o site: pão de forma Bimbo 1,99 € (riscado 2,49 €, "Promoção até 30/11"), ovos L 12 un 3,19 €, béchamel Parmalat 2,14 € (riscado 2,38 €). Iguais aos gravados.
- Variantes, escolhidas pelas compras no Pingo Doce (confirmado pelo utilizador): ficam banana importada 43218 (30 compras), ovos 12 un 889026, atum 85 g 753720, espinafres 170 g 906394, béchamel PD 200 ml 753015, feijão-verde ao peso 42856; saíram 267720, 889025, 649509, 350891, 348858, 538981 (das duas tabelas). Ficam 12 seguidos, os 12 com preço. `get_advisors`: só o aviso antigo da "Leaked Password Protection".
- Produtos seguidos (2026-11-25, opção A do utilizador): 18 em `produtos_online_seguidos`, escolhidos pelos artigos mais comprados no Pingo Doce e procurados no `sitemap` (2 pedidos). 6 certos (brócolos 495691, cogumelos marron 976438, pão de forma familiar Bimbo 777269, pensos super PD 940387, frutos silvestres congelados PD 773780, sal rosa dos Himalaias 876953) e 6 pares a desfazer depois da primeira execução: banana 43218/267720, ovos L solo 889025/889026, atum em óleo 649509/753720, espinafres 350891/906394, bechamel 753015 (PD)/348858 (Parmalat), feijão-verde 42856/538981. Sem página própria ou sem correspondência: salmão em posta, salada alentejana, folhado, café expresso, queijada, menu frango, tomate cherry 250 g, ração Friskies Balance, queijo Terra Nostra barra.
- Chamar a função uma vez (painel ou `pg_net`) e ver nos logs: pedidos feitos, tempos, CPU; em `produtos_online`, os ≈10 produtos com preço, `obtido_em` e `valido_ate`.
- Comparar 3 preços com o site, à mão.
- No dia seguinte: o agendamento correu sozinho (`cron.job_run_details`).

## T4 · Documentação [x] (2026-11-29)
- Feito: decisão `0015-conector-pingo-doce.md`, `mapa.md` (migração `p1_produtos_online` e `supabase/functions/`), `sincronizacao.md` (tabelas globais fora da fila), `P0-modelo-dados.md` (nomes finais e o que fica para o P2), `ESTADO.md`.
- Portão (2026-11-29): `deno test` 13/13; `dart format` 0 mudanças, `flutter analyze` sem avisos, `flutter test` 553 passam (1 saltado, o das fotografias reais sem `dados-privados/`). Execuções: só agendadas (4), a manual ficou dispensada (ver T3). A pausa do plano gratuito continua por confirmar.
- Decisão nova `docs/decisions/0015-conector-pingo-doce.md` (D1, D3, D6: risco aceite, limites, publicação pelo utilizador); `mapa.md` (`supabase/functions/`, tabelas novas); `sincronizacao.md` (dados globais, fora da fila); `ESTADO.md`; este plano; `P0-modelo-dados.md` (nomes das tabelas e o que ficou para o P2).

## Portão
- `deno test` verde; `dart format`, `flutter analyze` e `flutter test` sem mudanças (a app não muda).
- No Supabase: função publicada; migração aplicada; `get_advisors` sem avisos novos; 2 execuções (manual e agendada) com os ≈10 produtos atualizados e os limites de D3 cumpridos nos logs; 3 preços iguais aos do site.

## O que não consegui verificar
- Se o HTML de outras páginas de produto tem sempre a mesma estrutura (vi uma); a T1 testa com mais 2 ou 3 páginas reais, só para leitura.
- O texto completo dos termos do Pingo Doce (lido em parte) e se o Pingo Doce bloqueia pedidos de servidores (a função corre nos servidores do Supabase, não no PC).
- Se o `pg_cron` conta como atividade para evitar a pausa do plano gratuito.
