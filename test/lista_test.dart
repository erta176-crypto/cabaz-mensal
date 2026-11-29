import 'dart:async';
import 'dart:math';

import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/domain/compra.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/orcamento.dart';
import 'package:cabaz_mensal/domain/preferencias.dart';
import 'package:cabaz_mensal/domain/texto.dart';
import 'package:cabaz_mensal/export/texto_lista.dart';
import 'package:cabaz_mensal/features/lista/lista_logica.dart';
import 'package:cabaz_mensal/features/estatisticas/cores.dart';
import 'package:cabaz_mensal/features/lista/adicionar_artigo.dart';
import 'package:cabaz_mensal/features/lista/lista_page.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const lidl = Loja(id: 'lidl', slug: 'lidl', nome: 'Lidl');
const pingo = Loja(id: 'pd', slug: 'pingo-doce', nome: 'Pingo Doce');
const fruta = Categoria(id: 'fruta', nome: 'Fruta', ordem: 1);
const mercearia = Categoria(id: 'merc', nome: 'Mercearia', ordem: 2);
const banana = Artigo(
  id: 'banana',
  nome: 'Banana',
  categoriaId: 'fruta',
  unidade: Unidade.kg,
);
const maca = Artigo(
  id: 'maca',
  nome: 'Maçã Fuji',
  categoriaId: 'fruta',
  unidade: Unidade.kg,
);
const arroz = Artigo(
  id: 'arroz',
  nome: 'Arroz',
  categoriaId: 'merc',
  unidade: Unidade.un,
);
const leite = Artigo(
  id: 'leite',
  nome: 'Leite',
  categoriaId: null,
  unidade: Unidade.un,
);

final precos = [
  PrecoAtual(
    artigoId: 'banana',
    lojaId: 'lidl',
    precoCent: 119,
    data: DateTime(2026),
  ),
  PrecoAtual(
    artigoId: 'arroz',
    lojaId: 'lidl',
    precoCent: 89,
    data: DateTime(2026),
  ),
  PrecoAtual(
    artigoId: 'leite',
    lojaId: 'lidl',
    precoCent: 75,
    data: DateTime(2026),
  ),
  PrecoAtual(
    artigoId: 'leite',
    lojaId: 'pd',
    precoCent: 79,
    data: DateTime(2026),
  ),
];

List<ItemLista> itensBase() => const [
  ItemLista(
    id: '1',
    lojaId: 'lidl',
    artigoId: 'banana',
    qtdPadrao: 1.3,
    incluido: true,
  ),
  ItemLista(
    id: '2',
    lojaId: 'lidl',
    artigoId: 'arroz',
    qtdPadrao: 2,
    incluido: true,
    comprado: true,
  ),
  ItemLista(
    id: '3',
    lojaId: 'lidl',
    artigoId: 'leite',
    qtdPadrao: 6,
    incluido: true,
  ),
  ItemLista(
    id: '4',
    lojaId: 'lidl',
    artigoId: 'maca',
    qtdPadrao: 1,
    incluido: false,
  ),
  ItemLista(
    id: '5',
    lojaId: 'pd',
    artigoId: 'leite',
    qtdPadrao: 2,
    incluido: true,
  ),
];

ListaMontada montar({
  List<ItemLista>? itens,
  Preferencias preferencias = const Preferencias(lojaId: 'lidl'),
}) => montarLista(
  lojas: const [lidl, pingo],
  categorias: const [mercearia, fruta],
  artigos: const [banana, maca, arroz, leite],
  itens: itens ?? itensBase(),
  precos: precos,
  preferencias: preferencias,
);

void main() {
  group('montar a lista', () {
    test(
      'por categoria, pela ordem das categorias, "Sem categoria" no fim',
      () {
        final l = montar();
        expect(l.secoes, hasLength(1));
        expect(l.secoes.single.grupos.map((g) => g.titulo), [
          'Fruta',
          'Mercearia',
          'Sem categoria',
        ]);
        // A maçã não está incluída: não aparece no supermercado.
        expect(
          l.linhas.map((x) => x.artigo.nome),
          isNot(contains('Maçã Fuji')),
        );
      },
    );

    test('comprados no fim do grupo e contagem comprados/total', () {
      final itens = [
        ...itensBase(),
        const ItemLista(
          id: '6',
          lojaId: 'lidl',
          artigoId: 'maca',
          qtdPadrao: 1,
          incluido: true,
          comprado: true,
        ),
      ]..removeWhere((i) => i.id == '4');
      final fruta = montar(itens: itens).secoes.single.grupos.first;
      expect(fruta.linhas.map((x) => x.artigo.nome), ['Banana', 'Maçã Fuji']);
      expect(fruta.comprados, 1);
    });

    test('por artigo, A–Z, com os comprados no fim', () {
      final l = montar(
        preferencias: const Preferencias(
          lojaId: 'lidl',
          organizar: Organizar.porArtigo,
        ),
      );
      expect(l.linhas.map((x) => x.artigo.nome), ['Banana', 'Leite', 'Arroz']);
    });

    test('Planear mostra também os não incluídos', () {
      final l = montar(
        preferencias: const Preferencias(
          lojaId: 'lidl',
          modo: ModoLista.planear,
        ),
      );
      expect(l.linhas.map((x) => x.artigo.nome), contains('Maçã Fuji'));
    });

    test('Todas as lojas: uma secção por loja', () {
      final l = montar(preferencias: const Preferencias());
      expect(l.secoes.map((s) => s.loja.nome), ['Lidl', 'Pingo Doce']);
    });

    test('totais estimados em cêntimos', () {
      final l = montar();
      // Banana 1,3 kg × 1,19 €/kg = 1,547 → 155; arroz 2 × 0,89 = 178;
      // leite 6 × 0,75 = 450.
      expect(l.totalEstimadoCent, 155 + 178 + 450);
      expect(l.totalCarrinhoCent, 178);
      expect(l.nComprados, 1);
    });

    test('texto da lista: por categoria e sem os comprados', () {
      final t = textoLista(
        linhasParaTexto(montar(), const [fruta, mercearia]),
        loja: 'Lidl',
        data: DateTime(2026, 10, 18),
      );
      expect(t, startsWith('🛒 Lista de compras · Lidl · 18/10/2026'));
      expect(t, contains('🍎 Fruta\n• Banana — 1,3 kg'));
      expect(t, isNot(contains('Arroz')), reason: 'já comprado');
      expect(t, contains('🛍️ Sem categoria\n• Leite — 6 un'));
    });
  });

  group('Concluir compra', () {
    LinhaNova linha(String id, Unidade u, int preco, {int? qtd, int? pesoG}) =>
        LinhaNova(
          id: id,
          precoId: 'p$id',
          artigoId: id,
          nome: id,
          unidade: u,
          precoUnitCent: preco,
          quantidade: qtd,
          pesoG: pesoG,
        );

    test('total com quantidades e pesos, sem doubles', () {
      final c = CompraNova(
        id: 'c',
        lojaId: 'lidl',
        local: null,
        data: DateTime(2026, 10, 15),
        linhas: [
          linha('a', Unidade.un, 10, qtd: 1), // 0,10
          linha('b', Unidade.un, 20, qtd: 1), // 0,20
          linha('c', Unidade.kg, 119, pesoG: 1300), // 1,547 → 1,55
        ],
      );
      expect(c.totalCalculadoCent, 30 + 155);
      expect(c.rever, isFalse);
    });

    test('total do talão diferente: rever e diferença', () {
      final c = CompraNova(
        id: 'c',
        lojaId: 'lidl',
        local: 'Lidl',
        data: DateTime(2026, 10, 15),
        linhas: [linha('a', Unidade.un, 89, qtd: 2)],
        totalTalaoCent: 180,
      );
      expect(c.rever, isTrue);
      expect(c.diferencaCent, 2);
      expect(c.totalCent, 180);
      expect(c.toPayload()['compra']['rever'], isTrue);
    });

    test('o payload é sempre igual para a mesma compra (idempotente)', () {
      CompraNova nova() => CompraNova(
        id: 'c1',
        lojaId: 'lidl',
        local: null,
        data: DateTime(2026, 10, 15),
        linhas: [linha('a', Unidade.kg, 119, pesoG: 794)],
      );
      expect(nova().toPayload(), nova().toPayload());
      final p = nova().toPayload();
      expect(p['compra']['id'], 'c1');
      expect((p['linhas'] as List).single['peso_g'], 794);
      expect((p['precos'] as List).single['id'], 'pa');
    });
  });

  test('previsão do grupo: os primeiros 3 e "+N"', () {
    GrupoLista grupo(List<Artigo> artigos) => GrupoLista(
      chave: 'l|c',
      titulo: 'Fruta',
      linhas: [
        for (final a in artigos)
          LinhaLista(
            item: ItemLista(
              id: a.id,
              lojaId: 'l',
              artigoId: a.id,
              qtdPadrao: 1,
              incluido: true,
            ),
            artigo: a,
            precoCent: null,
          ),
      ],
    );
    expect(grupo(const [banana]).previsao(), 'Banana');
    expect(
      grupo(const [banana, maca, arroz, leite, banana]).previsao(),
      'Banana · Maçã Fuji · Arroz · +2',
    );
  });

  test('pesquisa sem acentos nem maiúsculas, e por alias', () {
    expect(correspondeA('maca', ['Maçã Fuji']), isTrue);
    expect(correspondeA('MAÇÃ fuji', ['maca fuji']), isTrue);
    expect(
      correspondeA('frango vc', ['Peito de frango', 'FRANGO PEITO VC']),
      isTrue,
    );
    expect(correspondeA('pera', ['Maçã Fuji']), isFalse);
  });

  group('ecrã Lista (widgets)', () {
    setUpAll(() => initializeDateFormatting('pt_PT'));

    late _ListaFalsa lista;
    late _PreferenciasFalsas prefs;

    setUp(() {
      lista = _ListaFalsa(itensBase());
      prefs = _PreferenciasFalsas(const Preferencias(lojaId: 'lidl'));
    });

    Future<void> abrir(
      WidgetTester tester, {
      List<Orcamento> orcamentos = const [],
      int gastoMesCent = 0,
      Size tamanho = const Size(500, 1400),
      bool naShell = false,
      List<Artigo> artigos = const [banana, maca, arroz, leite],
    }) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            lojasProvider.overrideWith(
              (_) => Stream.value(const [lidl, pingo]),
            ),
            categoriasProvider.overrideWith(
              (_) => Stream.value(const [fruta, mercearia]),
            ),
            artigosProvider.overrideWith((_) => Stream.value(artigos)),
            precosAtuaisProvider.overrideWith((_) => Stream.value(precos)),
            listaRepositoryProvider.overrideWithValue(lista),
            preferenciasRepositoryProvider.overrideWithValue(prefs),
            estadoSyncProvider.overrideWith(
              (_) => Stream.value(const EstadoSync()),
            ),
            orcamentosProvider.overrideWith((_) => Stream.value(orcamentos)),
            painelProvider.overrideWith(
              (_, _) async => ResultadoPainel(
                DadosPainel(
                  totalCent: gastoMesCent,
                  nCompras: 1,
                  poupancaCent: 0,
                  porMes: const [],
                  porLoja: const [],
                  porCategoria: const [],
                  artigos: const [],
                ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: construirTema(Brightness.light, fontesGoogle: false),
            // [naShell]: com o ☰ e a barra inferior, como no telemóvel.
            home: naShell
                ? const AppShell(localizacao: '/lista', child: ListaPage())
                : const ListaPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('tocar no cabeçalho fecha e abre o grupo', (tester) async {
      await abrir(tester);
      expect(find.text('Banana'), findsOneWidget);
      expect(find.text('1/1'), findsOneWidget); // Mercearia (arroz comprado)

      await tester.tap(find.text('Fruta'));
      await tester.pumpAndSettle();
      // A linha sai; o nome fica só na pré-visualização do grupo fechado.
      expect(find.widgetWithText(ListTile, 'Banana'), findsNothing);
      expect(prefs.atual.gruposFechados, {'lidl|fruta'});

      await tester.tap(find.text('Fruta'));
      await tester.pumpAndSettle();
      expect(find.text('Banana'), findsOneWidget);
    });

    testWidgets('gestos por defeito: esquerda marca comprado', (tester) async {
      await abrir(tester);
      await tester.drag(find.text('Banana'), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(lista.chamadas, ['comprado banana true']);
    });

    testWidgets('direita remove da lista, com Anular', (tester) async {
      await abrir(tester);
      await tester.drag(find.text('Leite'), const Offset(400, 0));
      await tester.pumpAndSettle();
      expect(lista.chamadas, ['incluido leite false']);
      expect(find.text('Leite'), findsNothing);
      expect(find.text('Anular'), findsOneWidget);

      await tester.tap(find.text('Anular'));
      await tester.pumpAndSettle();
      expect(lista.chamadas.last, 'repor leite');
      expect(find.text('Leite'), findsOneWidget);
    });

    testWidgets('os gestos seguem as Definições', (tester) async {
      prefs = _PreferenciasFalsas(
        const Preferencias(
          lojaId: 'lidl',
          direita: AcaoGesto.marcarComprado,
          esquerda: AcaoGesto.removerDaLista,
          tocar: AcaoGesto.nada,
        ),
      );
      await abrir(tester);
      await tester.drag(find.text('Banana'), const Offset(400, 0));
      await tester.pumpAndSettle();
      expect(lista.chamadas, ['comprado banana true']);

      await tester.tap(find.text('Leite'));
      await tester.pumpAndSettle();
      expect(lista.chamadas, hasLength(1), reason: 'tocar = Nada');

      await tester.drag(find.text('Leite'), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(lista.chamadas.last, 'incluido leite false');
    });

    testWidgets('cabeçalho com "X de N" no carrinho, estimado e progresso; '
        'Concluir compra no rodapé', (tester) async {
      await abrir(tester);
      expect(find.text('Concluir compra'), findsOneWidget);
      Finder noCabecalho(Finder f) =>
          find.descendant(of: find.byType(CabecalhoPagina), matching: f);
      final montada = montarLista(
        lojas: const [lidl, pingo],
        categorias: const [fruta, mercearia],
        artigos: const [banana, maca, arroz, leite],
        itens: itensBase(),
        precos: precos,
        preferencias: const Preferencias(lojaId: 'lidl'),
      );
      expect(
        noCabecalho(
          find.text(
            'No carrinho ${montada.nComprados} de ${montada.nIncluidos}'
            ' · ${formatarCent(178)}',
          ),
        ),
        findsOneWidget,
      );
      expect(
        noCabecalho(find.text('Estimado ${formatarCent(783)}')),
        findsOneWidget,
      );
      final barra = tester.widget<LinearProgressIndicator>(
        noCabecalho(find.byType(LinearProgressIndicator)),
      );
      expect(barra.value, montada.nComprados / montada.nIncluidos);
      expect(barra.color, CoresCabaz.claro.anelOk);
    });

    testWidgets('modo Planear: o cabeçalho só tem o estimado, sem progresso', (
      tester,
    ) async {
      prefs = _PreferenciasFalsas(
        const Preferencias(lojaId: 'lidl', modo: ModoLista.planear),
      );
      await abrir(tester);
      expect(
        find.descendant(
          of: find.byType(CabecalhoPagina),
          matching: find.textContaining('Estimado '),
        ),
        findsOneWidget,
      );
      expect(find.textContaining('No carrinho'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.textContaining('Orçamento:'), findsNothing);
      expect(find.widgetWithText(FilledButton, 'Adicionar'), findsOneWidget);
      expect(find.text('Concluir compra'), findsNothing);
    });

    testWidgets('grupos em cartões com a faixa da categoria; fechado mostra '
        'os primeiros artigos', (tester) async {
      await abrir(tester);
      final faixa = tester.widget<ColoredBox>(
        find
            .descendant(
              of: find.ancestor(
                of: find.text('Fruta'),
                matching: find.byType(Card),
              ),
              matching: find.byType(ColoredBox),
            )
            .last,
      );
      expect(faixa.color, coresCategoria('Fruta', Brightness.light).realce);
      // Aberto: a Banana só aparece na sua linha.
      expect(find.text('Banana'), findsOneWidget);
      expect(find.widgetWithText(ListTile, 'Banana'), findsOneWidget);

      await tester.tap(find.text('Fruta'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Banana'), findsNothing);
      // Fechado: a pré-visualização (o grupo só tem a Banana).
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('Fruta'),
            matching: find.byType(Card),
          ),
          matching: find.text('Banana'),
        ),
        findsOneWidget,
      );
    });

    for (final escala in [1.0, 2.0]) {
      testWidgets('letra ×$escala a 360 px: "+" e Concluir compra numa linha, '
          '48 px, sem transbordos', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = escala;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await abrir(tester, tamanho: const Size(360, 1400));
        expect(tester.takeException(), isNull);
        final mais = tester.getRect(find.widgetWithIcon(IconButton, Icons.add));
        final concluir = tester.getRect(
          find.widgetWithText(FilledButton, 'Concluir compra'),
        );
        expect(mais.overlaps(concluir), isFalse);
        expect(mais.center.dy, closeTo(concluir.center.dy, 1));
        expect(mais.width, greaterThanOrEqualTo(48));
        expect(mais.height, greaterThanOrEqualTo(48));
        expect(concluir.height, greaterThanOrEqualTo(48));
        expect(find.text('Adicionar'), findsNothing);
        expect(find.byType(FittedBox), findsNothing);
        expect(find.byType(FloatingActionButton), findsNothing);
      });
    }

    testWidgets('o "+" abre a folha de adicionar', (tester) async {
      await abrir(tester);
      await tester.tap(find.byTooltip('Adicionar artigo'));
      await tester.pumpAndSettle();
      expect(find.byType(AdicionarArtigoSheet), findsOneWidget);
    });

    testWidgets('360×760 com letra 1,3: vê-se mais lista e, ao rolar, o '
        'cabeçalho sai e volta', (t) async {
      // Altura visível antes da Fase 18 (T0 do plano), com os mesmos dados.
      const antes = 14.0;
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final mes = DateTime(DateTime.now().year, DateTime.now().month);
      final muitos = [
        for (var i = 0; i < 30; i++)
          Artigo(
            id: 'a$i',
            nome: 'Artigo $i',
            categoriaId: 'fruta',
            unidade: Unidade.un,
          ),
      ];
      lista = _ListaFalsa([
        for (final a in muitos)
          ItemLista(
            id: a.id,
            lojaId: 'lidl',
            artigoId: a.id,
            qtdPadrao: 1,
            incluido: true,
          ),
      ]);
      await abrir(
        t,
        tamanho: const Size(360, 760),
        naShell: true,
        artigos: muitos,
        orcamentos: [Orcamento(id: 'o1', mes: mes, valorCent: 50000)],
        gastoMesCent: 42000,
      );
      double visivel() {
        final caixa = t.getRect(find.byType(ListView));
        final corpo = t.getRect(find.byType(NestedScrollView));
        return min(caixa.bottom, corpo.bottom) - max(caixa.top, 0);
      }

      expect(visivel(), greaterThanOrEqualTo(antes * 1.5));

      await t.drag(find.byType(ListView), const Offset(0, -100));
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView), const Offset(0, -1200));
      await t.pumpAndSettle();
      expect(find.byType(CabecalhoPagina).hitTestable(), findsNothing);
      expect(visivel(), greaterThanOrEqualTo(760 * 0.75));

      // Volta ao rolar para cima (de baixo para cima), sem chegar ao topo.
      await t.drag(find.byType(ListView), const Offset(0, 150));
      await t.pumpAndSettle();
      expect(find.textContaining('Orçamento:').hitTestable(), findsOneWidget);
      expect(find.text('Artigo 0').hitTestable(), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('deitado com o teclado aberto (475×200): sem transbordos', (
      tester,
    ) async {
      await abrir(tester, tamanho: const Size(475, 200));
      expect(tester.takeException(), isNull);
    });

    for (final escala in [1.0, 1.3]) {
      testWidgets('telemóvel deitado (área de 475×360, letra ×$escala): '
          'sem transbordos', (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = escala;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await abrir(tester, tamanho: const Size(475, 360));
        expect(tester.takeException(), isNull);
      });
    }

    group('orçamento no cabeçalho', () {
      final agora = DateTime.now();
      final mes = DateTime(agora.year, agora.month);
      Orcamento total(int cent) =>
          Orcamento(id: 'o1', mes: mes, valorCent: cent);
      Finder noCabecalho(Finder f) =>
          find.descendant(of: find.byType(CabecalhoPagina), matching: f);
      final aviso = find.byIcon(Icons.warning_amber_rounded);

      Color? corDe(WidgetTester t, String texto) =>
          t.widget<Text>(find.text(texto)).style?.color;

      testWidgets('mostra quanto falta e quanto fica após a lista', (
        tester,
      ) async {
        // Estimado da lista: 7,83 €.
        await abrir(tester, orcamentos: [total(50000)], gastoMesCent: 42000);
        final texto =
            'Orçamento: faltam ${formatarCent(8000)} · '
            'após a lista: ${formatarCent(8000 - 783)}';
        expect(noCabecalho(find.text(texto)), findsOneWidget);
        expect(corDe(tester, texto), CoresCabaz.claro.sobreGradiente);
        expect(aviso, findsNothing);
      });

      testWidgets('sem orçamento não mostra a linha', (tester) async {
        await abrir(tester, gastoMesCent: 42000);
        expect(find.textContaining('Orçamento:'), findsNothing);
      });

      testWidgets('a lista passa o que falta: negativo, com aviso', (
        tester,
      ) async {
        await abrir(tester, orcamentos: [total(42500)], gastoMesCent: 42000);
        final texto =
            'Orçamento: faltam ${formatarCent(500)} · '
            'após a lista: −${formatarCent(283)}';
        expect(noCabecalho(find.text(texto)), findsOneWidget);
        expect(corDe(tester, texto), CoresCabaz.claro.anelPassou);
        expect(noCabecalho(aviso), findsOneWidget);
        expect(tester.widget<Icon>(aviso).color, CoresCabaz.claro.anelPassou);
      });

      testWidgets('orçamento já passado', (tester) async {
        await abrir(tester, orcamentos: [total(41000)], gastoMesCent: 42000);
        expect(
          find.text(
            'Orçamento: passou ${formatarCent(1000)} · '
            'após a lista: −${formatarCent(1783)}',
          ),
          findsOneWidget,
        );
        expect(aviso, findsOneWidget);
      });

      testWidgets('lista vazia com orçamento: a linha continua à vista', (
        tester,
      ) async {
        lista = _ListaFalsa([]);
        await abrir(tester, orcamentos: [total(50000)], gastoMesCent: 42000);
        expect(noCabecalho(find.textContaining('Orçamento:')), findsOneWidget);
      });

      testWidgets('lista vazia sem orçamento: sem totais no cabeçalho', (
        tester,
      ) async {
        lista = _ListaFalsa([]);
        await abrir(tester);
        expect(find.textContaining('Estimado'), findsNothing);
      });
    });
  });
}

/// Lista em memória que regista as chamadas e emite as alterações.
class _ListaFalsa implements ListaRepository {
  _ListaFalsa(List<ItemLista> inicial) : _itens = [...inicial];

  final List<ItemLista> _itens;
  final chamadas = <String>[];
  final _c = StreamController<List<ItemLista>>.broadcast();

  void _mudar(ItemLista item, ItemLista novo) {
    final i = _itens.indexWhere(
      (x) => x.lojaId == item.lojaId && x.artigoId == item.artigoId,
    );
    _itens[i] = novo;
    _c.add([..._itens]);
  }

  @override
  Stream<List<ItemLista>> observarItens() async* {
    yield [..._itens];
    yield* _c.stream;
  }

  @override
  Future<void> marcarComprado(ItemLista item, {required bool comprado}) async {
    chamadas.add('comprado ${item.artigoId} $comprado');
    _mudar(item, item.copyWith(comprado: comprado));
  }

  @override
  Future<void> definirIncluido(ItemLista item, {required bool incluido}) async {
    chamadas.add('incluido ${item.artigoId} $incluido');
    _mudar(item, item.copyWith(incluido: incluido, comprado: false));
  }

  @override
  Future<void> repor(ItemLista anterior) async {
    chamadas.add('repor ${anterior.artigoId}');
    _mudar(anterior, anterior);
  }

  @override
  Future<void> alterarQtd(ItemLista item, num qtd) async =>
      chamadas.add('qtd ${item.artigoId} $qtd');

  @override
  Future<void> alterarQtdPadrao(ItemLista item, num qtd) async =>
      chamadas.add('padrao ${item.artigoId} $qtd');

  @override
  Future<void> incluir({
    required String lojaId,
    required String artigoId,
    num? qtd,
  }) async => chamadas.add('incluir $artigoId');
}

class _PreferenciasFalsas implements PreferenciasRepository {
  _PreferenciasFalsas(this.atual);

  Preferencias atual;
  final _c = StreamController<Preferencias>.broadcast();

  @override
  Stream<Preferencias> observar() async* {
    yield atual;
    yield* _c.stream;
  }

  @override
  Future<void> guardar(Preferencias p) async {
    atual = p;
    _c.add(p);
  }
}
