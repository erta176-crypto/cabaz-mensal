# P2 · Prompt do bloco B2 (para colar no executor)

*Escrito pelo revisor a 2026-11-30, depois de aprovar o B1. É o T5 do bloco B do plano `P2-ecra-comparar.md`.*

**Modelo executor:** DeepSeek V4.1 Flash 1017 — lógica pura numa só camada: 1 ficheiro novo, o teste dele e um ajuste num teste.

```text
Retomar o Cabaz Mensal: comparação de preços, P2, bloco B2
(lib/features/comparar/comparar_logica.dart: compararOfertas, pura, sem
Flutter). Tu és o executor; o Claude Code revê no fim e faz o commit.
Responde em português de Portugal.

## Antes de alterar qualquer ficheiro
- Correr `git rev-parse HEAD` e `git status --porcelain` e pôr a saída no
  relatório (commit base). Se o working tree não estiver limpo, PARAR e dizer.

## Ler antes de alterar (por esta ordem)
1. AGENTS.md (regras obrigatórias; sobretudo "Segurança", "Código" e
   "Regras do executor").
2. docs/comparacao-precos/P2-ecra-comparar.md: as secções 0, 1 (D1 a D4),
   2 (Q3 A), 4 e 5, e o bloco "B · Dados e lógica", só o T5 e os testes de
   comparar_logica_test.dart (a nota do revisor no topo do bloco também).
3. lib/domain/medida.dart (medidaDeTexto, precoPorMilCent, medidaDoRegisto,
   TipoMedida), lib/domain/texto.dart (normalizar), lib/domain/modelos.dart
   (Artigo L99, Loja L22, RegistoPreco L166, Unidade L7) e
   lib/domain/produto_online.dart.
4. lib/features/artigos/ver_artigo.dart:48 e :81 (como o Ver artigo já usa
   medidaDoRegisto e precoPorMilCent: segue a mesma regra).
Antes de grep ou de ler outros ficheiros, usar graphify (query / explain).

## Já confirmado pelo revisor (2026-11-30)
- Artigo: id, nome, unidade (Unidade.un / Unidade.kg), ativo, embalagens
  (Map<String, Medida>). Loja: id, slug, nome, arquivada. RegistoPreco: id,
  artigoId, lojaId, data, precoCent, texto. Nos artigos Unidade.kg o
  precoCent já é por kg.
- medidaDoRegisto(registo, embalagens, nomeDoArtigo) devolve
  ({Medida medida, OrigemMedida origem})? ; medidaDeTexto(String) → Medida?;
  precoPorMilCent(precoCent, medida) → int (por kg se TipoMedida.g, por
  litro se TipoMedida.ml).
- medidaDeTexto lê os textos online: "0.085 Kg | 11,65 €/Kg" → 85 g;
  "0.2 L | 4,45 €/L" → 200 ml; "12 Un" → null.
- ProdutoOnline.obtidoEm vem em UTC (DateTime.parse de timestamptz).

## Pré-requisito 0 (do B1)
Em test/estatisticas_repositorio_test.dart, no teste 'observarUltimosRegistos:
o último de cada artigo e loja', o desempate por criado_em não está provado:
r2 é inserido antes de r3, por isso a ordem de inserção dá o mesmo
resultado. Trocar a ordem das duas linhas `await preco('r2'...)` e
`await preco('r3'...)` (r3 primeiro), sem mudar os valores. Correr o teste e
mostrar que passa. Nada mais nesse ficheiro.

## Tarefa
T1. Novo lib/features/comparar/comparar_logica.dart, só com imports de
    lib/domain/ (sem Flutter, sem providers), com os tipos do plano (Escala,
    Oferta, SecaoComparacao, compararOfertas), e estas regras (D1 a D4, Q3 A):
    - Pesquisa: p = normalizar(pesquisa).trim(); se p.length < 2 → [].
      Palavras = p.split(RegExp(r'\s+')). Bate quando TODAS as palavras são
      substring de normalizar(texto), em que texto é o nome do artigo, ou
      "nome marca" do produto online.
    - Ofertas minhas: cada RegistoPreco de `ultimos` cujo artigo existe em
      `artigos` com ativo == true e cuja loja existe em `lojas` com
      arquivada == false (os outros ficam de fora; regra do revisor, igual
      ao Ver artigo).
    - Ofertas online: cada ProdutoOnline. lojaNome = nome da primeira loja
      com slug == cadeia (arquivada ou não); senão, a própria cadeia.
      nome = marca == null ? nome : '$nome · $marca'.
    - Escala (D2):
      • artigo Unidade.kg → kg, precoEscalaCent = precoCent;
      • artigo Unidade.un com medidaDoRegisto(r, artigo.embalagens,
        artigo.nome) → kg (g) ou litro (ml), precoEscalaCent =
        precoPorMilCent(precoCent, medida);
      • online porKg → kg, precoEscalaCent = precoCent;
      • online com medidaDeTexto(medida ?? '') → kg ou litro, com
        precoPorMilCent;
      • o resto → unidade, precoEscalaCent = precoCent.
    - data: o registo.data; no online, obtidoEm.toLocal().
    - antigo (só nas minhas): mais de 183 dias entre as datas (só o dia, sem
      horas): DateTime(hoje.year, hoje.month, hoje.day)
      .difference(DateTime(data.year, data.month, data.day)).inDays > 183.
      As online nunca são antigas.
    - desatualizado: o do ProdutoOnline; as minhas nunca.
    - Secções: pela ordem kg, litro, unidade; as vazias não aparecem.
      Dentro de cada uma: primeiro as que contam, por precoEscalaCent
      crescente; depois as que não contam, também por preço. Empate no
      preço → por nome (normalizar), para a ordem ser estável.
    - maisBarata: a primeira oferta que conta, só se houver ≥ 2 que contam
      na secção; senão null.
    - percentagemAcima(o): null se não houver maisBarata, se o não contar,
      se o for a maisBarata ou se o preço da maisBarata for 0; senão
      ((o.precoEscalaCent − b.precoEscalaCent) / b.precoEscalaCent × 100)
      .round().
    Não escrever outro leitor de medidas nem outra normalização.

T2. Novo test/comparar_logica_test.dart, com dados fictícios (sem dados
    reais) e hoje = DateTime(2026, 11, 30):
    - pesquisa: todas as palavras ("atum oleo" bate em "Atum em óleo"; "atum
      azeite" não); sem acentos e sem distinção de maiúsculas ("ÓLEO");
      "a" e "  a " → []; o online bate pela marca ("bimbo");
    - escalas: artigo kg; artigo un com tamanho no texto do registo, no nome
      do artigo e definido à mão (embalagens); online porKg; online "0.2 L |
      4,45 €/L" → litro a 445; online "12 Un | 0,27 €/Un" → unidade;
    - nunca se misturam: o mesmo nome em kg e em unidade fica em 2 secções;
    - ordem e marcas: numa secção com 3 que contam, maisBarata é a primeira
      e as outras têm o +N % certo (por exemplo 100 → 0, 150 → 50,
      133 → 33); com 1 só que conta, maisBarata é null;
    - antigo: 183 dias → conta; 184 dias → antigo, fica no fim e não conta;
      desatualizado: fica no fim e não conta; percentagemAcima delas é null;
    - artigo inativo e loja arquivada ficam de fora;
    - online sem loja com aquele slug: lojaNome = a cadeia;
    - o exemplo "atum" da secção 0 do plano, com hoje = 2026-11-30:
      • kg: atum online 0,99 € "0.085 Kg | 11,65 €/Kg" → 1165 (conta);
        "Atum em óleo Pingo Doce 85 g" 0,93 € em 08/06/2025 → 1094 (antigo);
        "Filetes de atum ao natural Pingo Doce 85 g" 1,79 € em 26/12/2025,
        com texto do registo "FIL ATUM NAT PD85G" → 2106 (antigo);
        ordem esperada: online (1165), depois 1094 e 2106; maisBarata null
        (só 1 conta);
      • unidade: "Atum em azeite (pack 4)" do Lidl, 3,79 € em 22/09/2024,
        sem tamanho → 379, antigo;
      • não há secção litro.
      Este resultado é o esperado pela regra Q3 A (antigos não contam): não
      o "corrijas".

## Proibido
- Mexer em lib/ fora de lib/features/comparar/comparar_logica.dart (nem
  domínio, nem dados, nem providers, nem UI, router ou shell); criar a
  página (é o bloco C).
- Mudar D1 a D8 ou as respostas às perguntas; pacotes novos; pubspec.yaml.
- git commit, git push, git reset, mudar de branch, SQL no Supabase, nada no
  telemóvel.
- Inventar APIs: se algo não estiver como em "Já confirmado", PARA e diz.

## Verificação e fim
- dart format --set-exit-if-changed lib test, flutter analyze (sem avisos) e
  flutter test --reporter compact; mostra as últimas linhas reais de cada
  um, e a saída de test/comparar_logica_test.dart a falhar antes da
  implementação e a passar depois.
- Marca no plano o B2 (T5) como [x] (data) e o bloco B como [x]; atualiza
  docs/ESTADO.md (bloco B concluído; a seguir o C) e
  docs/architecture/mapa.md (lib/features/comparar/comparar_logica.dart).
- graphify update . (mostra que correu).
- Para aqui. Não comeces o bloco C.

## Relatório final
0. Commit base (git rev-parse HEAD e git status --porcelain, antes de
   começar).
1. Ficheiros alterados (e porquê, se algum estiver fora da lista).
2. Validações executadas, com a saída real; as não executadas e porquê.
3. Critérios: Pré-requisito 0, T1 e cada grupo de testes do T2, um a um
   (cumprido / não cumprido).
4. Desvios ao plano.
5. Dúvidas e bugs encontrados (não corrigir, só registar).
```
