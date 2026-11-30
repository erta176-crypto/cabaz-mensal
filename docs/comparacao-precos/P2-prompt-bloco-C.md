# P2 · Prompt do bloco C (para colar no executor)

*Escrito pelo revisor a 2026-11-30, depois de aprovar o bloco B (B1 e B2). O bloco C está no plano `P2-ecra-comparar.md`.*

**Modelo executor:** GLM 5.3 — UI, router e shell (peças partilhadas), mais de uma camada e cerca de 7 ficheiros.

```text
Retomar o Cabaz Mensal: comparação de preços, P2, bloco C (ecrã "Comparar
preços": destino no menu lateral, rota e página). Tu és o executor; o Claude
Code revê no fim e faz o commit. Responde em português de Portugal.

## Antes de alterar qualquer ficheiro
- Correr `git rev-parse HEAD` e `git status --porcelain` e pôr a saída no
  relatório (commit base). Se o working tree não estiver limpo, PARAR e dizer.

## Ler antes de alterar (por esta ordem)
1. AGENTS.md (regras obrigatórias; sobretudo "Segurança", "Código" (peças
   partilhadas) e "UI/UX": o texto nunca encolhe (decisão 0016), áreas de
   toque ≥ 48 px, semântica nos controlos).
2. docs/comparacao-precos/P2-ecra-comparar.md: as secções 0 (Código, UI),
   1 (D1 a D8), 2 (Q3 A, Q4 A), 4 e 5 e o bloco "C · Ecrã Comparar".
3. lib/features/comparar/comparar_logica.dart (o que a página mostra) e
   test/comparar_logica_test.dart.
4. lib/features/shell/shell.dart (Destino L13, destinos L31, Pagina L368,
   ConteudoCentrado L716), lib/features/shell/filtro_pilula.dart
   (CampoPesquisa L89), lib/core/router.dart (ShellRoute L59; /artigos L81
   e /importar L85), lib/features/artigos/artigos_page.dart (L256-290: como
   a página de Artigos usa Pagina + CampoPesquisa) e
   lib/features/artigos/ver_artigo.dart (DialogoVerArtigo(artigo:) L13).
5. test/shell_test.dart (L230-270: contam 6 NavigationDrawerDestination) e
   test/lista_test.dart (L323-372: como se montam os overrides dos
   providers num teste de widget).
Antes de grep ou de ler outros ficheiros, usar graphify (query / explain).

## Pré-requisito 0 (bug do B2, encontrado na revisão)
Em lib/features/comparar/comparar_logica.dart, o "antigo" usa
DateTime(ano, mês, dia) local e difference().inDays. Quando o intervalo
apanha a passagem para a hora de verão, faltam 1 h e o inDays perde um
dia: com hoje = 2026-06-01 e um registo de 2025-11-29 (184 dias), dá 183 e
a oferta conta como recente. Confirmado pelo revisor (Europe/Lisbon).
1. Primeiro o teste, em test/comparar_logica_test.dart (no teste 'antigo e
   desatualizado' ou num novo ao lado): hoje = DateTime(2026, 6, 1),
   registo de 2025-11-29 → antigo; registo de 2025-11-30 (183 dias) → não
   antigo. Mostrar que FALHA.
2. Correção: calcular os dias com DateTime.utc(ano, mês, dia) dos dois
   lados (hoje e r.data). Só essas linhas. Mostrar que passa.

## Já confirmado pelo revisor (2026-11-30)
- Providers prontos (lib/data/providers.dart): artigosProvider, lojasProvider,
  ultimosRegistosProvider (StreamProvider<List<RegistoPreco>>) e
  produtosOnlineProvider (FutureProvider.autoDispose<List<ProdutoOnline>>;
  o erro é ErroDados com mensagem 'Sem rede: sem os preços online.').
- compararOfertas({pesquisa, artigos, lojas, ultimos, online, hoje}) devolve
  List<SecaoComparacao> (escala, ofertas, maisBarata, percentagemAcima(o)).
  Oferta tem nome, lojaNome, artigo (null no online), precoCent, escala,
  precoEscalaCent, data, online, antigo, desatualizado, promocao,
  precoAntesCent e conta.
- Pagina(titulo:, corpo:, pesquisa:, ...); CampoPesquisa(dica:, aoEscrever:);
  ConteudoCentrado(child:); DialogoVerArtigo(artigo:).
- Formatos em lib/core/formatos.dart: formatarCent(int), formatarData(DateTime)
  e formatarPorMedida(int precoCent, TipoMedida tipo) ("3,98 €/kg",
  "0,89 €/L"). Escala.kg → TipoMedida.g; Escala.litro → TipoMedida.ml;
  Escala.unidade → formatarCent(...) + '/un'.
- Hoje o menu lateral tem 6 destinos (test/shell_test.dart:239 e :266) e a
  barra inferior 4. Com o novo: 7 no menu, 4 na barra.

## Impacto (dizer no relatório, numa linha, antes de editar)
router.dart e shell.dart são peças partilhadas: só se acrescentam um
Destino (fora da barra inferior) e uma rota no mesmo ShellRoute. Nada
existente muda de comportamento; os testes que contam destinos passam de 6
para 7 no menu.

## Tarefa
T1. shell.dart: em destinos, entre '/artigos' e '/importar':
    Destino(caminho: '/comparar', rotulo: 'Comparar preços', rotuloCurto:
    'Comparar', icone: Icons.compare_arrows_outlined, iconeSelecionado:
    Icons.compare_arrows, naBarraInferior: false).
    router.dart: no mesmo ShellRoute, entre /artigos e /importar, a rota
    '/comparar' com NoTransitionPage(child: CompararPage()).
T2. Novo lib/features/comparar/comparar_page.dart com CompararPage, tudo
    como no bloco C do plano (T2: estados, secções, linha de cada oferta,
    marcas, toque, acessibilidade). Pormenores:
    - a pesquisa fica no estado do widget (ConsumerStatefulWidget); hoje =
      DateTime.now();
    - os meus preços aparecem mesmo enquanto o online carrega ou falha: o
      online em loading ou em erro conta como lista vazia na chamada a
      compararOfertas, e a linha por cima diz "A procurar preços online…"
      ou a mensagem do ErroDados (para outro erro: 'Sem rede: sem os
      preços online.');
    - enquanto artigos/lojas/ultimos ainda não têm valor: um
      CircularProgressIndicator centrado;
    - títulos das secções com Semantics(header: true);
    - "Mais barata": ícone + texto (nunca só cor); "+N %" em texto;
    - antigas e desatualizadas: cor onSurfaceVariant e o texto " · antigo" /
      " · desatualizado" no subtítulo;
    - subtítulo do online: "<lojaNome> · online · hoje" quando a data é de
      hoje, senão "<lojaNome> · online · em dd/mm/aaaa" (formatarData);
    - à direita: o preço da escala e, por baixo, o preço pago quando a
      escala não é unidade (por exemplo "0,99 €");
    - tocar numa oferta com artigo → showDialog(builder: (_) =>
      DialogoVerArtigo(artigo: o.artigo!)); online não faz nada (D7);
    - ListTile (ou equivalente) com área de toque ≥ 48 px; sem FittedBox,
      sem maxLines com ellipsis nos preços, sem textScaler fixo.
T3. test/shell_test.dart: atualizar 6 → 7 nas contagens do menu lateral
    (nunca apagar nem enfraquecer testes) e, se houver uma lista dos
    rótulos do menu, acrescentar 'Comparar preços'.
T4. Novo test/comparar_page_test.dart (overrides como em lista_test.dart),
    com dados fictícios:
    - abrir pelo menu lateral (☰ → "Comparar preços") mostra a página;
    - sem pesquisa → "Escreve o nome de um produto, por exemplo atum.";
    - "zzz" → 'Nada encontrado para "zzz".';
    - "atum" (como no teste do B2): as secções "Por kg" e "Por unidade", a
      ordem, "Mais barata" e "+N %" num caso com ≥ 2 que contam;
    - antigo e desatualizado com o texto certo;
    - online com erro → os meus preços aparecem e a mensagem
      'Sem rede: sem os preços online.';
    - tocar numa oferta minha abre o DialogoVerArtigo;
    - 360×760 com textScaler 2.0 sem exceções de overflow;
    - tema escuro sem exceções.

## Proibido
- Mexer noutros ecrãs, nos repositórios, nos providers, no domínio, na base
  drift, em migrações, em pacotes ou no pubspec.yaml (o url_launcher não
  existe: o online não abre nada).
- Mudar D1 a D8 ou as respostas às perguntas.
- flutter run em qualquer dispositivo que não seja chrome; git commit, git
  push, git reset, mudar de branch, SQL no Supabase, nada no telemóvel.
- Inventar APIs: se algo não estiver como em "Já confirmado", PARA e diz.

## Verificação e fim
- dart format --set-exit-if-changed lib test, flutter analyze (sem avisos) e
  flutter test --reporter compact; mostra as últimas linhas reais de cada
  um, e o teste do Pré-requisito 0 a falhar antes e a passar depois.
- Marca no plano o bloco C como [x] (data); atualiza docs/ESTADO.md (C
  entregue; a seguir o portão D) e docs/architecture/mapa.md (comparar_page,
  destino e rota).
- graphify update . (mostra que correu).
- Para aqui. O portão (bloco D) é do revisor e do utilizador.

## Relatório final
0. Commit base (git rev-parse HEAD e git status --porcelain, antes de
   começar).
1. Ficheiros alterados (e porquê, se algum estiver fora da lista).
2. Validações executadas, com a saída real; as não executadas e porquê.
3. Critérios: Pré-requisito 0, T1 a T4, um a um (cumprido / não cumprido).
4. Desvios ao plano.
5. Dúvidas e bugs encontrados (não corrigir, só registar).
```
