# Roteiro · ideias inspiradas na SuperSave

**Estado:** proposto a 2026-12-06 (main `f1056af`, Supabase `sspirpebdphhungawdlt`). Só ideias de ecrãs, fluxos e apresentação: não se copia código, assets nem dados, e a app nunca chama endpoints da SuperSave.

## Números reais (SQL só de leitura, 2026-12-06)

| Medida | Valor |
|---|---|
| Artigos ativos / com EAN | 798 / **1** |
| Registos de preço ativos | 2190 (`talao` 2133, `lista` 52, `manual` 5) |
| Artigos com ≥ 2 registos nos últimos 6 meses (≥ 3) | 132 (76) |
| Artigos com preço em ≥ 2 lojas: 6 meses / desde sempre | **14** / 44 |
| Compras ativas / com poupança | 164 / 135 (de 19/07/2024 a 04/12/2026) |
| Compras nos últimos 6 meses | 50: Lidl 43, Pingo Doce 4, E.Leclerc 1, Intermarché 1, Mercadona 1 |
| Linhas ativas / com desconto | 2149 / 637 |
| Linhas dos últimos 6 meses com ≥ 1 / ≥ 2 / ≥ 3 registos anteriores (6 meses antes) | 582 / **488** / 414 de 783 |
| Dessas 488: igual ou abaixo do mais baixo / até 5 % acima / mais de 5 % acima | 390 / 29 / 69 |
| Artigos comprados em ≥ 2 dos últimos 4 meses (qualquer dia) | 75; só **8** com preço em ≥ 2 lojas |
| Compras em que `poupanca_cent` ≠ soma dos descontos das linhas | 0 |

## As 7 ideias

| # | Ideia | Estado real | Valor | Custo | Riscos | Depende de | Recomendação |
|---|---|---|---|---|---|---|---|
| 1 | Análise do talão no detalhe | **Existe em parte:** o desconto por linha já aparece (`detalhe_compra.dart:169-173`) e a poupança total também (`:79-80`). Falta comparar com o histórico. | Alto: 62 % das linhas têm base (488 de 783) | 2 ficheiros de UI/lógica + testes; **sem migração, sem RPC, sem pacote, sem permissão** (os registos estão todos na cache: `observarRegistos`, `repositorios_locais.dart:254`) | Embalagens diferentes (4 linhas a mais do dobro do mínimo): resolve-se com a escala da decisão 0018 | — | **Fazer já: Fase 27** |
| 2 | "O meu cabaz" (inflação pessoal) | Proposto. A `sugestao_lista` (decisão 0019) dá o critério; não há onde guardar um cabaz congelado. | Médio-alto | Tabela nova ou preferência → **migração**, cópia JSON (`importar_seed`), cache, gráfico `fl_chart` | Com 43 de 50 compras no Lidl, a série é sobretudo "preço do Lidl"; meses sem preço | Melhor depois da 7 | Mais tarde: Fase 29 |
| 3 | Ajuda na fotografia do talão | **Confirmado:** a câmara abre logo pelo `image_picker`, sem orientação (`importar_exportar_page.dart:107-117`). | Médio | Versão leve: 1 ecrã/folha de dicas antes da câmara, sem pacote. Recorte automático: `google_mlkit_document_scanner` 0.7.2 (MIT, só Android/iOS, sem web), compatibilidade com o `google_mlkit_commons` 0.13.0 do `google_mlkit_text_recognition` 0.17.1 **não confirmei** | Pacote nativo novo; o OCR já funciona | — | Versão leve pode ser feita já (pequena); o recorte é pergunta: Fase 31 |
| 4 | Lista a partir de texto livre | Proposto. Há `normalizar`, `artigoCorresponde` e `ListaRepository.incluir`; a folha da Fase 19 serve de modelo. | Médio | Lógica pura + folha; sem migração nem pacote | Nomes que não batem; quantidades ambíguas ("2 leites") | — | Pode ser feita já: Fase 30 |
| 5 | "Onde fica mais barata a lista" | Proposto. | Hoje **baixo**: só 14 artigos (6 meses) e 8 do cabaz têm preço em ≥ 2 lojas | Lógica + ecrã | Totais enganadores com tão pouca sobreposição | **Ideia 7** e P3/P5 da comparação de preços | Não fazer agora; voltar a medir 2 meses depois da Fase 28 |
| 6 | Pormenores visuais | O Comparar já marca "Mais barata" e "+N %" com texto (decisão 0020, D3). | Baixo isolado | — | — | 1 e 5 | Não é fase própria: as regras (sinal + texto + ícone, nunca só cor; "—" legível) entram na 27 e na 5 |
| 7 | Preço visto na prateleira | **Existe em parte:** editar um artigo já grava "Preço no <loja>" com origem `manual` (`dialogos.dart:176-178`, `repositorios_locais.dart:287-302`), mas é escondido e sem EAN. A restrição `origem in ('talao','manual','lista')` está em `fase0.sql:76`. | Alto a prazo: é o que alimenta 1, 2 e 5 | MVP sem pacote (pesquisa pelo nome) ou com `google_mlkit_barcode_scanning` 1.0.3 (MIT, sem web; compatibilidade não confirmei). Origem nova = migração + enum `OrigemPreco` | Ler o preço errado; `OrigemPreco.values.byName` (`modelos.dart:193`) rebenta numa app antiga que receba uma origem nova | Fotos das etiquetas | **Fase 28, depois das fotos** |

### Porque é que a 7 vem em segundo e não em primeiro
- A 1 já tem base para 62 % das linhas só com os talões: não precisa da 7 para dar valor.
- A 7 precisa de respostas que dependem das fotos (o código da etiqueta é EAN? o preço da etiqueta é legível?) e de decisões sobre pacote e permissões.
- Hoje já se pode registar um preço à mão (editar o artigo), por isso a 7 é uma melhoria de rapidez, não uma função que falta.
- A 7 vem antes da 2 e da 5 porque é a única que aumenta os preços em ≥ 2 lojas (hoje 8 dos 75 artigos habituais).

## Ordem recomendada

| Fase | Ideia | Quando | Precisa das fotos? |
|---|---|---|---|
| **27** | 1 · Análise do talão (com as regras visuais da 6) | Já. Plano: [`fase-27.md`](fase-27.md) | Não |
| 28 | 7 · Preço visto na prateleira (MVP) | Depois das fotos e das respostas abaixo | **Sim** |
| 29 | 2 · O meu cabaz | Depois da 28 (mais preços por mês) | Não |
| 30 | 4 · Lista a partir de texto | Pode trocar com a 28 se as fotos demorarem | Não |
| 31 | 3 · Ajuda na fotografia (versão leve; recorte como pergunta) | Pode trocar com a 28 | Não |
| — | 5 · Onde fica mais barata | Medir outra vez 2 meses depois da 28 | — |

## Fase 28 (ideia 7): o que falta antes de planear
**Fotos (em `dados-privados/prateleiras/<loja>/`, fora do git), de cada loja: Lidl, Pingo Doce, Mercadona, Intermarché e E.Leclerc:**
1. uma etiqueta normal, uma em promoção, uma com preço só com cartão, uma ao peso (€/kg) e uma "leve 2 / 2.ª unidade";
2. para 2 ou 3 artigos, a etiqueta **e** o código de barras da embalagem na mesma foto ou em fotos seguidas (para ver se o código da etiqueta é o mesmo EAN da embalagem).

**O que as fotos mostram (12 fotos de 06/12/2026, vistas a 2026-12-07; em `dados-privados/prateleiras/`):**

| Loja | Etiqueta | Código na etiqueta | Preço e escala |
|---|---|---|---|
| E.Leclerc (5) | Eletrónica (papel digital) | **EAN-13 escrito e em barras** (ex.: azeite 750 ml, café 100 g, rebuçados 200 g). Os 5 dígitos de controlo batem certo. | Preço grande com cêntimos à parte; "8.65€/L", "37.90€/kg" com **ponto**; tamanho escrito ("750mL", "0.108kg") |
| Pingo Doce (3) | Papel (amarela normal; laranja "APROVEITE!" na promoção) | **EAN-13 escrito e em barras** (marca própria `560…`, Nestlé, ovos `843…`) e um código interno da loja (`0870-…`) | "2,09€" com vírgula; "Preço kg: 1,67€" ou "Preço Unid.: 0,26€"; data da etiqueta. Promoção: "ANTES 6,29€ / AGORA 3,99€", "Poupe mais de 35 %", "Promoção válida de 01/12 a 07/12" |
| Lidl (4) | Eletrónica | **Sem EAN**: só um DataMatrix (conteúdo não confirmei) e um número interno de 7 dígitos (ex.: `0080615`, "PLU60" na fruta) | "4.59" com ponto; "1 KG = 4,59" com vírgula; artigos ao peso e embalagens ("Alho Francês 500g 2.39 · 1 KG = 4,78") |
| Mercadona (4, de 08/12) | Papel (laranja normal; amarela "baixa de preço" com o antigo riscado) | O código de barras da etiqueta é um **código interno de 6 dígitos** (escrito por baixo das barras); o EAN-13 só aparece **em letra pequena** (marca própria `8480000…`). Três das quatro fotos são de etiquetas de Espanha; a de Portugal é pequena e não se lê o código (não confirmei em loja portuguesa) | "1,75€" com vírgula; "1 KILO: 6,341€" |
| Intermarché (2, de 08/12) | Eletrónica (e uma de papel antiga, de 2022) | **EAN-13 escrito por baixo das barras** (`360…`, `560…`) e um código interno de 7 dígitos | "3 59" com cêntimos à parte; "14.36€/L" com ponto; "PROMO" a negro |
| Lidl · embalagem (3, de 08/12) | — | **EAN normal na embalagem**: EAN-13 de marca de fora (`560…`), EAN-13 de marca própria (`4335619…`) e **EAN-8** (`2003…`). Os dígitos de controlo batem certo; o `normalizarEan` já aceita EAN-8 | — |

**O que isto quer dizer para a Fase 28:**
- No **Pingo Doce e no E.Leclerc**, ler o código de barras **da etiqueta** dá o EAN do artigo: não é preciso pegar na embalagem.
- No **Lidl** (43 das 50 compras dos últimos 6 meses), a etiqueta não tem EAN. Lá, ou se lê o código da **embalagem**, ou se procura o artigo pelo nome. O número interno de 7 dígitos não liga a nada que a app tenha (os talões do Lidl não o trazem: não confirmei).
- Ler o **preço** da etiqueta por OCR seria difícil: cada loja usa um formato (ponto ou vírgula, cêntimos à parte, preço "antes" riscado, preço por kg ao lado). Continua fora do MVP.
- **Fotos de 08/12:** o código de barras **da embalagem** é um EAN normal nas 5 lojas (no Lidl, confirmado com 3 embalagens). O da **etiqueta** só dá o EAN no E.Leclerc, no Pingo Doce e no Intermarché; no Mercadona é um código interno e no Lidl não há.
- **Chegam para decidir a Fase 28** (2026-12-08): a regra simples é "ler o código da embalagem", que funciona em todas as lojas. Continuam a faltar uma etiqueta "com cartão" e uma "leve 2", mas só interessavam ao OCR do preço, que está fora do MVP.
- Antes de planear a 28 com a Opção B: confirmar no pub.dev que o `google_mlkit_barcode_scanning` é compatível com o `google_mlkit_commons` do `google_mlkit_text_recognition` 0.17.1.

**Perguntas a responder com as fotos (proposta, não decidido):**
- Origem: Opção A — reutilizar `manual` (já quer dizer "à mão, sem compra"; sem migração). Vantagem: zero servidor, zero risco nas apps antigas. Desvantagem: não distingue "editei o artigo" de "vi na prateleira". Opção B — origem nova `prateleira`. Vantagem: distingue. Desvantagem: migração da `check`, enum `OrigemPreco` atualizado **antes** do primeiro registo (senão `byName` rebenta), cópia JSON. Recomendação provisória: A.
- Como achar o artigo: Opção A — pesquisa pelo nome (o `DialogoLigar`, `previsualizacao_taloes.dart:414`, já recebe a lista de artigos). Vantagem: sem pacote, funciona na web. Desvantagem: mais lento na loja. Opção B — fotografar o código de barras com o `image_picker` que já existe (câmara do sistema, **sem permissão nova**) e ler com `google_mlkit_barcode_scanning`. Vantagem: rápido e preenche os EAN. Desvantagem: pacote nativo novo, compatibilidade com o ML Kit atual por confirmar. Opção C — leitor em direto (pacote de câmara + permissão `CAMERA`). Recomendação provisória: A no MVP, B logo a seguir se as fotos mostrarem EAN.
- Loja por omissão: a última escolhida nas últimas 2 h, guardada só no aparelho (como o tema).
- Repetidos: a regra que já existe (não grava se for igual ao preço atual da loja, `repositorios_locais.dart:293`).
- Conta para os gastos: nunca (não é compra). Conta para o preço atual, o Comparar e o "Bom preço" da Fase 27: sim, porque é um registo de preço.
- Fica para depois do MVP (só com pergunta): OCR do preço da etiqueta; loja pelo GPS (pacote e permissão de localização novos).

## Não copiar
- Anúncios, Firebase/AdMob e qualquer recolha de dados.
- A avaliação da "análise AI" com estrelas, e o rótulo "IA" (aqui não há IA).
- O limite de 30 itens.
- Formatos misturados ("1.99€", "12.08€"): sempre `lib/core/formatos.dart` (pt-PT).
- "—" em cinzento-claro de baixo contraste.
- "Bom preço" sem dizer a base: aqui diz sempre "o mais baixo em 6 meses".
- Emojis nos títulos.
- A paleta laranja: ficam as decisões 0011 e 0016.
- Crawlers e endpoints da SuperSave.
