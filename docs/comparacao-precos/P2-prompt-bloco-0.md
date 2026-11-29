# P2 · Prompt do bloco 0 (para colar no executor)

*Escrito pelo revisor a 2026-11-29. O bloco 0 está no plano `P2-ecra-comparar.md`.*

```text
Retomar o Cabaz Mensal: comparação de preços, P2, bloco 0 (leitura de
"N X preço" na mesma linha do talão do Pingo Doce). Tu és o executor; o
Claude Code revê no fim e faz o commit. Responde em português de Portugal.

## Ler antes de alterar qualquer ficheiro (por esta ordem)
1. AGENTS.md (regras obrigatórias; sobretudo "Segurança" e "Regras do
   executor": não fazes commit, push, SQL no Supabase nem nada no telemóvel).
2. docs/comparacao-precos/P2-ecra-comparar.md: as secções 0, 4 e 5 e o bloco
   "0 · Leitura de "N X preço" na mesma linha".
3. lib/import/taloes/pingo_doce.dart (inteiro; 124 linhas) e
   test/taloes/pingo_doce_test.dart (como os testes montam um talão fictício).
4. Para o SQL: as colunas de linhas_compra e registos_preco nas migrações
   (graphify explain "linhas_compra" ou procurar "create table
   public.linhas_compra" em supabase/migrations/).
Antes de grep ou de ler outros ficheiros, usar graphify (query / explain).

## Causa (já confirmada pelo revisor)
- _comX (pingo_doce.dart:10) é
  ^[A-Z] (.+?) (\d+,\d{3}) [Xx] (\d+,\d{2}) (\d+,\d{2})$
  e só aceita a quantidade com 3 casas decimais ("3,000 X 0,89 2,67").
- No talão de 22/11/2026 a linha veio "C BECHAMEL PD 200ML 3 X 0,89 2,67":
  falha o _comX e cai no _simples, que a grava como 1 unidade a 2,67 €, com o
  texto "BECHAMEL PD 200ML 3 X 0,89".
- O leitor é o mesmo para o PDF e para a fotografia (OCR).
- No servidor há 2 linhas e 2 registos de preço com 2,67 €, porque o talão foi
  importado 2 vezes (uma das compras está eliminada).

## Tarefa
T1. Teste primeiro, em test/taloes/pingo_doce_test.dart, com um talão fictício
    mínimo como os outros do ficheiro (sem dados reais): uma linha
    "C BECHAMEL PD 200ML 3 X 0,89 2,67". Esperado: texto "BECHAMEL PD 200ML",
    quantidade 3, pesoG null, precoUnitCent 89 e brutoCent 267. Corre-o e
    mostra que FALHA antes da correção.
    Acrescenta também, no mesmo teste ou noutro:
    - "3,000 X" continua a dar 3 unidades;
    - "0,452 X 1,99 0,90" continua a dar peso (452 g);
    - um nome terminado em " KG" continua a dar peso;
    - uma linha simples "C PAO 1,20" continua a dar 1 unidade.
T2. Corrigir pingo_doce.dart, com a alteração mínima:
    - a quantidade do _comX passa a aceitar inteiro ou 3 decimais:
      (\d+(?:,\d{3})?);
    - a regra do peso passa a ser: o nome termina em " KG", ou a quantidade
      tem vírgula e não acaba em ",000". Uma quantidade sem vírgula é sempre
      em unidades: int.parse(q.split(',').first) continua a servir.
    Não mexas em mais nada do leitor.
T3. Correr todos os testes. Os testes dos talões reais (test/taloes/*reais*)
    saltam sem dados-privados/; se correrem, têm de continuar a bater.
T4. Criar supabase/verificacao/p2_bechamel.sql, para o UTILIZADOR correr no
    SQL Editor (tu não o corres). Usa só a loja (lojas.slug = 'pingo-doce'), a
    data (2026-11-22) e o texto; nunca ids reais.
    1. select antes: as linhas_compra com texto_original =
       'BECHAMEL PD 200ML 3 X 0,89' dessas compras (esperado: 2 linhas,
       quantidade 1, preco_unit_cent 267) e os registos_preco com esse texto,
       a loja e a data (esperado: 2, preco_cent 267);
    2. update das linhas_compra: quantidade = 3 e preco_unit_cent = 89, só onde
       quantidade = 1 e preco_unit_cent = 267 (para não repetir se correr duas
       vezes). Confirma nas migrações se há outras colunas por unidade que
       tenham de mudar; o valor da linha (2,67 €) mantém-se;
    3. update dos registos_preco: preco_cent = 89, só onde preco_cent = 267;
    4. select depois, igual ao do passo 1;
    5. tudo dentro de begin; … commit;, com um comentário no topo a explicar o
       que faz e porquê.

## Proibido
- Mexer noutros leitores, noutros ficheiros de lib/ ou nos ficheiros dos
  blocos A, B e C; pacotes novos; pubspec.yaml.
- git commit, git push, SQL no Supabase, nada no telemóvel.
- Inventar colunas: se o SQL precisar de uma que não confirmaste, PARA e diz.

## Verificação e fim
- dart format --set-exit-if-changed lib test, flutter analyze (sem avisos) e
  flutter test --reporter compact; mostra as últimas linhas reais de cada um,
  e a saída do teste novo a falhar (antes) e a passar (depois).
- Marca o bloco 0 no plano ("[x] código (data); falta o utilizador correr
  p2_bechamel.sql") e atualiza docs/ESTADO.md (bloco 0 entregue) e
  docs/architecture/mapa.md (p2_bechamel.sql em supabase/verificacao/).
- graphify update . (mostra que correu).
- Para aqui. Não comeces o bloco A.

## Relatório final
Ficheiros alterados; o SQL que o utilizador tem de correr; validações
executadas com o resultado real e as não executadas, com o porquê; desvios ao
plano; dúvidas e bugs encontrados.
```
