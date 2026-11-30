# P2 · Prompt do bloco B1 (para colar no executor)

*Escrito pelo revisor a 2026-11-30, depois de aprovar o bloco A. O bloco B do plano `P2-ecra-comparar.md` foi dividido em B1 (T1 a T4: modelo, repositórios e providers) e B2 (T5: `comparar_logica.dart`), porque toca em 3 camadas e em cerca de 12 ficheiros.*

**Modelo executor:** GLM 5.3 — mais de 6 ficheiros e mais de uma camada (domínio, dados e providers).

```text
Retomar o Cabaz Mensal: comparação de preços, P2, bloco B1 (ProdutoOnline,
EstatisticasRepository.produtosOnline, ArtigosRepository.observarUltimosRegistos
e os dois providers). Tu és o executor; o Claude Code revê no fim e faz o
commit. Responde em português de Portugal.

## Antes de alterar qualquer ficheiro
- Correr `git rev-parse HEAD` e `git status --porcelain` e pôr a saída no
  relatório (commit base). Se o working tree não estiver limpo, PARAR e dizer.

## Ler antes de alterar (por esta ordem)
1. AGENTS.md (regras obrigatórias; sobretudo "Segurança", "Código" (peças
   partilhadas) e "Regras do executor").
2. docs/comparacao-precos/P2-ecra-comparar.md: as secções 0 (Código), 1
   (D4, D5) e 4, e o bloco "B · Dados e lógica", só T1 a T4 e os testes do
   repositório. O T5 (comparar_logica.dart) é o bloco B2: NÃO o faças.
3. supabase/migrations/20261202000000_p2_produtos_online_atuais.sql (as
   colunas que a RPC devolve).
4. Os ficheiros da lista abaixo, nas linhas indicadas.
Antes de grep ou de ler outros ficheiros, usar graphify (query / explain).

## Já confirmado pelo revisor (2026-11-30, main 59638aa)
- A RPC está aplicada e devolve 12 linhas com: cadeia, codigo, nome (nunca
  null), marca, preco_cent (integer, nunca null), por_kg (boolean, nunca
  null), preco_antes_cent, medida, promocao, obtido_em (timestamptz, nunca
  null) e desatualizado (boolean, nunca null).
- EstatisticasRepository: lib/data/repositorios.dart:307. O último método é
  sugestaoLista (L336). Implementação real em
  lib/data/supabase/supabase_estatisticas.dart: sugestaoLista em L144, com
  _comRede(..., semRede: ...) em L155. A ChamarRpc recebe (nome, params).
- As 5 implementações falsas de EstatisticasRepository já têm
  `sugestaoLista(...) => throw UnimplementedError();`, e o método novo segue
  o mesmo padrão: test/detalhe_compra_test.dart:95,
  test/historico_page_test.dart:88, test/painel_orcamento_test.dart:66,
  test/painel_page_test.dart:81 e test/rede_voltou_test.dart:57.
- ArtigosRepository: lib/data/repositorios.dart:73, com observarRegistos em
  L85. Implementação local em lib/data/local/repositorios_locais.dart:244:
  lê _base.observarTabela('registos_preco') (já sem apagados) e ordena por
  'data' e depois 'criado_em' (string). As 3 falsas (importar_fotos_test,
  importar_gravacao_test e ver_artigo_test) usam noSuchMethod: NÃO lhes
  mexas.
- RegistoPreco (lib/domain/modelos.dart:166) não tem campo criadoEm: a
  ordenação faz-se nos mapas, antes do RegistoPreco.fromMap, como no
  observarRegistos.
- Providers em lib/data/providers.dart: registosPrecoProvider (L236),
  refazerQuandoVoltarARede (L246) e sugestaoListaProvider (L300, o padrão a
  seguir).
- Testes do repositório em test/estatisticas_repositorio_test.dart: o grupo
  'sugestaoLista' (L312, com o rpc falso `comRede` e o `lento()` para o
  limite de tempo) e o teste 'observarRegistos: só do artigo, sem apagados,
  por data' (L418, com Escrita e LocalArtigosRepository).

## Impacto (dizer no relatório, numa linha, antes de editar)
Peças partilhadas, só para acrescentar: EstatisticasRepository (1 real e 5
falsas com implements), ArtigosRepository (1 real e 3 falsas com
noSuchMethod) e providers.dart (dois providers novos). Nada existente muda
de comportamento.

## Tarefa
T1. Novo lib/domain/produto_online.dart: classe imutável ProdutoOnline com
    cadeia, codigo, nome, marca (String?), precoCent, porKg,
    precoAntesCent (int?), medida (String?), promocao (String?), obtidoEm
    (DateTime) e desatualizado, mais `factory ProdutoOnline.fromMap(Map<String,
    dynamic> m)` com os nomes das colunas da RPC (obtido_em com
    DateTime.parse; inteiros com (m[...] as num).toInt(), como nos outros
    fromMap do projeto: confirma num deles). Sem Flutter nem rede.
T2. EstatisticasRepository.produtosOnline(): `Future<List<ProdutoOnline>>`,
    com um comentário /// de uma linha ("Preços online atuais (só com rede,
    sem cache; P2).").
    Implementação real, igual ao sugestaoLista:
      _comRede(() => _rpc('produtos_online_atuais', {}),
               semRede: 'Sem rede: sem os preços online.')
    e lê cada linha com ProdutoOnline.fromMap.
    Nas 5 falsas: `Future<List<ProdutoOnline>> produtosOnline() =>
    throw UnimplementedError();`, a seguir ao sugestaoLista.
T3. ArtigosRepository.observarUltimosRegistos(): `Stream<List<RegistoPreco>>`
    com o último registo de cada (artigo_id, loja_id), com um comentário ///
    de uma linha. Na implementação local: a mesma leitura e a mesma ordem
    do observarRegistos (sem o filtro por artigo), e guarda o último de cada
    chave num Map (o último da lista ordenada vence). A ordem da lista que
    devolve não conta.
    Se repetires o comparador, extrai-o para uma função privada no mesmo
    ficheiro e usa-a nos dois métodos (é a única refatoração permitida).
T4. Em lib/data/providers.dart, a seguir ao sugestaoListaProvider:
    - produtosOnlineProvider: FutureProvider.autoDispose<List<ProdutoOnline>>,
      com refazerQuandoVoltarARede(ref, ...produtosOnline());
    - ultimosRegistosProvider: StreamProvider<List<RegistoPreco>>, a partir de
      artigosRepositoryProvider.observarUltimosRegistos().
    Um comentário /// de uma linha em cada um.
T5. docs/architecture/sincronizacao.md: a linha "... A app ainda não as lê
    (P2; decisão 0015)." passa a dizer que a app lê produtos_online pela RPC
    produtos_online_atuais (só com rede, sem cache; decisão 0020).

## Testes (primeiro escrever, depois implementar)
Em test/estatisticas_repositorio_test.dart:
- grupo 'produtosOnline':
  - chama 'produtos_online_atuais' com {} e lê 2 linhas (uma com marca,
    preco_antes_cent e promocao; outra com esses três a null e por_kg true),
    a confirmar todos os campos, incluindo obtidoEm e desatualizado;
  - sem resposta (o `lento()` com um rpc que nunca acaba) → lança
    ErroDados com a mensagem 'Sem rede: sem os preços online.'.
- teste 'observarUltimosRegistos: o último de cada artigo e loja', com o
  padrão do teste da L418:
  - a1 em l1: 2 datas diferentes → fica a mais recente;
  - a1 em l1 na mesma data de outro: fica o de criado_em maior;
  - a1 em l2: fica o dele (2 lojas → 2 registos de a1);
  - a2 em l1: fica o dele;
  - um registo apagado mais recente não conta.
  Comparar como conjunto de ids (a ordem não conta).

## Proibido
- O T5 do plano (lib/features/comparar/, comparar_logica.dart e o teste dele):
  é o bloco B2.
- Mexer na UI, no router, na shell, noutros repositórios, nas 3 falsas com
  noSuchMethod, em migrações, na base drift (não há tabelas novas: não
  corras o build_runner), em pacotes ou no pubspec.yaml.
- git commit, git push, git reset, mudar de branch, SQL no Supabase, nada no
  telemóvel.
- Inventar APIs: se algo não estiver como em "Já confirmado", PARA e diz.

## Verificação e fim
- dart format --set-exit-if-changed lib test, flutter analyze (sem avisos) e
  flutter test --reporter compact; mostra as últimas linhas reais de cada um,
  e a saída dos testes novos a falhar antes da implementação e a passar
  depois.
- Marca no plano "B1 (T1 a T4) [x] (data)" no bloco B, e atualiza
  docs/ESTADO.md (B1 entregue; a seguir o B2) e docs/architecture/mapa.md
  (lib/domain/produto_online.dart e os métodos/providers novos, onde o mapa
  descreve os vizinhos).
- graphify update . (mostra que correu).
- Para aqui. Não comeces o B2.

## Relatório final
0. Commit base (git rev-parse HEAD e git status --porcelain, antes de
   começar).
1. Ficheiros alterados (e porquê, se algum estiver fora da lista).
2. Validações executadas, com a saída real; as não executadas e porquê.
3. Critérios: T1 a T5 e os testes, um a um (cumprido / não cumprido).
4. Desvios ao plano.
5. Dúvidas e bugs encontrados (não corrigir, só registar).
```
