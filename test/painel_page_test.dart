import 'dart:io';

import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/produto_online.dart';
import 'package:cabaz_mensal/features/painel/painel_page.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'escala_android.dart';
import 'palavras.dart';

const _lojas = [
  Loja(id: 'l1', slug: 'continente', nome: 'Continente', cor: '#eb6834'),
  Loja(id: 'l2', slug: 'lidl', nome: 'Lidl'),
];
const _categorias = [Categoria(id: 'c1', nome: 'Laticínios', ordem: 1)];
const _artigos = [
  Artigo(id: 'a1', nome: 'Leite', categoriaId: 'c1', unidade: Unidade.un),
];

DadosPainel _dados({int nCompras = 3}) => DadosPainel(
  totalCent: 12345,
  nCompras: nCompras,
  poupancaCent: 250,
  porMes: [TotalMes(DateTime(2026, 10), 12345, nCompras)],
  porLoja: const [TotalLoja('l1', 10000, 2), TotalLoja('l2', 2345, 1)],
  porCategoria: const [TotalCategoria('c1', 9000), TotalCategoria(null, 3345)],
  artigos: const [TotalArtigo('a1', 900, 4)],
);

class _EstatisticasFalsas implements EstatisticasRepository {
  _EstatisticasFalsas(this.resposta);

  Future<ResultadoPainel> Function() resposta;
  final filtros = <FiltroCompras>[];

  /// Resposta de artigosDoPainel e os pedidos feitos.
  Future<DetalhePainel> Function() detalhe = () async =>
      const DetalhePainel(artigos: [], semArtigoCent: 0, diferencaCent: 0);
  final barras = <BarraPainel>[];

  @override
  Future<ResultadoPainel> painel(FiltroCompras filtro, {DateTime? hoje}) {
    filtros.add(filtro);
    return resposta();
  }

  @override
  Future<List<CompraResumo>> compras(
    FiltroCompras filtro, {
    List<String>? artigoIds,
    String? texto,
    DateTime? hoje,
  }) async => const [];

  @override
  Future<List<LinhaCompra>> linhas(String compraId) async => const [];

  @override
  Future<DetalhePainel> artigosDoPainel(
    FiltroCompras filtro, {
    String? lojaId,
    List<String>? categoriaIds,
    bool semCategoria = false,
    DateTime? hoje,
  }) {
    barras.add(
      BarraPainel(
        filtro: filtro,
        lojaId: lojaId,
        categoriaIds: categoriaIds ?? const [],
        semCategoria: semCategoria,
      ),
    );
    return detalhe();
  }

  @override
  Future<List<MediaCompra>> sugestaoLista({DateTime? hoje}) =>
      throw UnimplementedError();

  @override
  Future<List<ProdutoOnline>> produtosOnline() => throw UnimplementedError();
}

/// Linhas que o texto ocupa. Um valor tem um espaço que não parte antes do "€":
/// se não couber, parte na mesma.
int _linhas(WidgetTester t, Finder texto) {
  final p = t.renderObject<RenderParagraph>(
    find.descendant(of: texto, matching: find.byType(RichText)),
  );
  final n = p.text.toPlainText().length;
  return {
    for (final c in p.getBoxesForSelection(
      TextSelection(baseOffset: 0, extentOffset: n),
    ))
      c.top.round(),
  }.length;
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_PT');
    // A letra da app: na de teste cada carácter tem a largura do tamanho.
    final fonte = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
    await (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(fonte)))).load();
  });

  Future<void> abrir(
    WidgetTester t,
    _EstatisticasFalsas repo, {
    double largura = 500,
    double menu = 0,
    bool amplo = false,
    Brightness brilho = Brightness.light,
    TextScaler? escala,
  }) async {
    t.view.physicalSize = Size(largura, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final ecra = Row(
      children: [
        SizedBox(width: menu),
        const Expanded(child: PainelPage()),
      ],
    );
    final home = amplo
        ? Builder(
            builder: (context) => MediaQuery.applyTextStyleOverrides(
              lineHeightScaleFactorOverride: 1.5,
              letterSpacingOverride: 1.5,
              wordSpacingOverride: 3,
              paragraphSpacingOverride: null,
              child: ecra,
            ),
          )
        : ecra;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          estatisticasRepositoryProvider.overrideWithValue(repo),
          lojasProvider.overrideWith((_) => Stream.value(_lojas)),
          categoriasProvider.overrideWith((_) => Stream.value(_categorias)),
          artigosProvider.overrideWith((_) => Stream.value(_artigos)),
          precosAtuaisProvider.overrideWith((_) => Stream.value(const [])),
          registosPrecoProvider.overrideWith((_, _) => Stream.value(const [])),
        ],
        child: MaterialApp(
          theme: construirTema(brilho, fontesGoogle: false),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: escala),
            child: child!,
          ),
          // [menu] simula o menu fixo do ecrã largo, ao lado da página.
          home: home,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('no escuro, os cartões KPI têm contorno (0024)', (t) async {
    await abrir(
      t,
      _EstatisticasFalsas(() async => ResultadoPainel(_dados())),
      brilho: Brightness.dark,
    );

    final cartao = t.widget<Card>(
      find
          .ancestor(
            of: find.text('Média por compra'),
            matching: find.byType(Card),
          )
          .first,
    );
    final forma = cartao.shape! as RoundedRectangleBorder;
    expect(forma.side, const BorderSide(color: Cores.contornoCartaoEscuro));
    expect(forma.borderRadius, BorderRadius.circular(CoresCabaz.raioKpi));
  });

  testWidgets('no claro, os cartões KPI não têm contorno', (t) async {
    await abrir(t, _EstatisticasFalsas(() async => ResultadoPainel(_dados())));

    final cartao = t.widget<Card>(
      find
          .ancestor(
            of: find.text('Média por compra'),
            matching: find.byType(Card),
          )
          .first,
    );
    final forma = cartao.shape! as RoundedRectangleBorder;
    expect(forma.side, BorderSide.none);
  });

  testWidgets('mostra os 4 números formatados', (t) async {
    await abrir(t, _EstatisticasFalsas(() async => ResultadoPainel(_dados())));
    expect(find.text(formatarCent(12345)), findsOneWidget);
    expect(find.text(formatarInteiro(3)), findsOneWidget);
    expect(find.text(formatarCent(4115)), findsOneWidget); // 12345 / 3
    expect(find.text(formatarCent(250)), findsOneWidget);
    expect(find.text('Leite'), findsOneWidget);
    expect(find.text('Sem categoria'), findsOneWidget);
    expect(find.textContaining('sem rede'), findsNothing);
  });

  testWidgets('o total está no herói do cabeçalho, não num cartão', (t) async {
    await abrir(t, _EstatisticasFalsas(() async => ResultadoPainel(_dados())));
    expect(
      find.descendant(
        of: find.byType(CabecalhoPagina),
        matching: find.text(formatarCent(12345)),
      ),
      findsOneWidget,
    );
    expect(find.text('Total gasto'), findsNothing);
    expect(find.textContaining('Gasto em '), findsOneWidget);
  });

  testWidgets('o título do cabeçalho é só "Painel"', (t) async {
    await abrir(t, _EstatisticasFalsas(() async => ResultadoPainel(_dados())));
    expect(
      find.descendant(
        of: find.byType(CabecalhoPagina),
        matching: find.text('Painel'),
      ),
      findsOneWidget,
    );
    expect(find.text('Painel e estatísticas'), findsNothing);
  });

  testWidgets('os cartões sobem por cima do cabeçalho', (t) async {
    await abrir(t, _EstatisticasFalsas(() async => ResultadoPainel(_dados())));
    final cartao = find.ancestor(
      of: find.text('Compras'),
      matching: find.byType(Card),
    );
    final fimCabecalho = t.getBottomLeft(find.byType(CabecalhoPagina)).dy;
    expect(t.getTopLeft(cartao).dy, lessThan(fimCabecalho - 30));
    // O herói não fica tapado.
    expect(
      t.getBottomLeft(find.text(formatarCent(12345))).dy,
      lessThan(t.getTopLeft(cartao).dy),
    );
  });

  testWidgets('a 400 px os 3 cartões ficam numa linha, com a mesma largura '
      'e altura', (t) async {
    await abrir(
      t,
      _EstatisticasFalsas(() async => ResultadoPainel(_dados())),
      largura: 400,
    );
    Rect cartao(String titulo) => t.getRect(
      find.ancestor(of: find.text(titulo), matching: find.byType(Card)),
    );
    expect(cartao('Compras').top, cartao('Poupança').top);
    expect(cartao('Compras').width, cartao('Média por compra').width);
    expect(cartao('Compras').width, cartao('Poupança').width);
    expect(cartao('Média por compra').height, cartao('Poupança').height);
  });

  testWidgets('com letra ×2 os 3 cartões passam a um por linha', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(
      t,
      _EstatisticasFalsas(() async => ResultadoPainel(_dados())),
      largura: 360,
    );
    expect(t.takeException(), isNull);
    expect(
      t.getTopLeft(find.text('Poupança')).dy,
      greaterThan(t.getTopLeft(find.text('Compras')).dy),
    );
  });

  group('cartões com a escala da letra do Android 14', () {
    const rotulos = ['Compras', 'Média por compra', 'Poupança'];
    const dados = DadosPainel(
      totalCent: 37035,
      nCompras: 3,
      poupancaCent: 23456,
      porMes: [],
      porLoja: [],
      porCategoria: [],
      artigos: [],
    );
    final valores = [
      formatarInteiro(3),
      formatarCent(12345), // 37035 / 3
      formatarCent(23456),
    ];

    test('a escala de teste não é linear, como a do Android', () {
      const escala = EscalaAndroid(2);
      expect(escala.scale(11), 22);
      expect(escala.scale(16), 28);
      expect(escala.scale(100), 100);
      expect(const EscalaAndroid(1).scale(16), 16);
      expect(const EscalaAndroid(1.25).scale(100), closeTo(100, 0.001));
    });

    for (final (letra, numaLinha) in [
      (1.0, true),
      (1.25, null),
      (2.0, false),
    ]) {
      testWidgets('letra ×$letra a 360 px: nenhuma palavra nem valor parte', (
        t,
      ) async {
        await abrir(
          t,
          _EstatisticasFalsas(() async => const ResultadoPainel(dados)),
          largura: 360,
          escala: EscalaAndroid(letra),
        );
        expect(t.takeException(), isNull);
        Finder nosCartoes(String texto) => find.descendant(
          of: find.byWidgetPredicate(
            (w) =>
                w is Card &&
                w.shape is RoundedRectangleBorder &&
                (w.shape! as RoundedRectangleBorder).borderRadius ==
                    BorderRadius.circular(CoresCabaz.raioKpi),
          ),
          matching: find.text(texto),
        );
        final partidos = [
          for (final r in rotulos) ...palavrasPartidas(t, nosCartoes(r)),
          for (final v in valores)
            if (_linhas(t, nosCartoes(v)) > 1) v,
        ];
        expect(partidos, isEmpty);
        // Os três ficam sempre iguais: numa linha ou um por linha.
        final topos = {
          for (final r in rotulos)
            t
                .getTopLeft(
                  find.ancestor(of: nosCartoes(r), matching: find.byType(Card)),
                )
                .dy,
        };
        expect(topos.length, anyOf(1, 3));
        if (numaLinha != null) expect(topos.length, numaLinha ? 1 : 3);
      });
    }
  });

  testWidgets('com Amplo a 360 px e letra 1,3: sem transbordos', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(
      t,
      _EstatisticasFalsas(() async => ResultadoPainel(_dados())),
      largura: 360,
      amplo: true,
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('com guardadoEm mostra o aviso sem rede', (t) async {
    await abrir(
      t,
      _EstatisticasFalsas(
        () async =>
            ResultadoPainel(_dados(), guardadoEm: DateTime(2026, 10, 24, 9, 5)),
      ),
    );
    expect(
      find.text(
        'Dados de ${formatarData(DateTime(2026, 10, 24))} às 09:05; '
        'sem rede.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('mudar o período volta a pedir o painel', (t) async {
    final repo = _EstatisticasFalsas(() async => ResultadoPainel(_dados()));
    await abrir(t, repo);
    expect(repo.filtros.last, (periodo: Periodo.esteMes, lojaId: null));

    await t.tap(find.text('Este mês'));
    await t.pumpAndSettle();
    await t.tap(find.text('Este ano').last);
    await t.pumpAndSettle();
    expect(repo.filtros.last, (periodo: Periodo.esteAno, lojaId: null));
  });

  group('contextoPeriodo', () {
    final dezembro = DateTime(2026, 12, 23);
    final janeiro = DateTime(2027, 1, 15);
    final primeiro = DateTime(2025, 7);
    for (final (periodo, hoje, texto) in [
      (Periodo.esteMes, dezembro, 'Em dezembro'),
      (Periodo.esteMes, janeiro, 'Em janeiro'),
      (Periodo.ultimos3Meses, dezembro, 'De outubro a dezembro'),
      (Periodo.ultimos3Meses, janeiro, 'De novembro de 2026 a janeiro de 2027'),
      (Periodo.ultimos12Meses, dezembro, 'De janeiro a dezembro'),
      (
        Periodo.ultimos12Meses,
        janeiro,
        'De fevereiro de 2026 a janeiro de 2027',
      ),
      (Periodo.esteAno, dezembro, 'Em 2026'),
      (Periodo.esteAno, janeiro, 'Em 2027'),
      (Periodo.tudo, dezembro, 'Desde julho de 2025'),
      (Periodo.tudo, janeiro, 'Desde julho de 2025'),
    ]) {
      test('${periodo.rotulo}, ${hoje.month}/${hoje.year}: $texto', () {
        expect(contextoPeriodo(periodo, hoje, primeiro), texto);
      });
    }
  });

  testWidgets('títulos em dois níveis: o período muda com o filtro e o nome '
      'é um cabeçalho', (t) async {
    final hoje = DateTime.now();
    await abrir(t, _EstatisticasFalsas(() async => ResultadoPainel(_dados())));
    final mes = contextoPeriodo(Periodo.esteMes, hoje, null);
    // Por loja, Por categoria e Artigos com mais gasto.
    expect(find.text(mes), findsNWidgets(3));
    expect(
      t.getBottomLeft(find.text(mes).first).dy,
      lessThanOrEqualTo(t.getTopLeft(find.text('Por loja')).dy),
    );
    expect(
      t.getSemantics(find.text('Por loja')).flagsCollection.isHeader,
      isTrue,
    );

    await t.tap(find.text('Este mês'));
    await t.pumpAndSettle();
    await t.tap(find.text('Este ano').last);
    await t.pumpAndSettle();
    expect(find.text('Em ${hoje.year}'), findsAtLeastNWidgets(3));
    expect(find.text(mes), findsNothing);
  });

  for (final brilho in Brightness.values) {
    testWidgets('o período por cima dos títulos é coral (${brilho.name})', (
      t,
    ) async {
      await abrir(
        t,
        _EstatisticasFalsas(() async => ResultadoPainel(_dados())),
        brilho: brilho,
      );
      final mes = contextoPeriodo(Periodo.esteMes, DateTime.now(), null);
      final cores = brilho == Brightness.light
          ? CoresCabaz.claro
          : CoresCabaz.escuro;
      expect(find.text(mes), findsWidgets);
      for (final texto in t.widgetList<Text>(find.text(mes))) {
        expect(texto.style?.color, cores.realceTexto);
      }
    });
  }

  for (final letra in [1.0, 1.25, 2.0]) {
    testWidgets('escala do Android ×$letra a 360 px, últimos 3 meses: o Painel '
        'não parte palavras nem transborda', (t) async {
      final hoje = DateTime.now();
      final dados = DadosPainel(
        totalCent: 37035,
        nCompras: 3,
        poupancaCent: 23456,
        porMes: [
          TotalMes(DateTime(hoje.year, hoje.month - 1), 24690, 2),
          TotalMes(DateTime(hoje.year, hoje.month), 12345, 1),
        ],
        porLoja: const [TotalLoja('l1', 24690, 2), TotalLoja('l2', 12345, 1)],
        porCategoria: const [
          TotalCategoria('c1', 24690),
          TotalCategoria(null, 12345),
        ],
        artigos: const [TotalArtigo('a1', 900, 4)],
      );
      await abrir(
        t,
        _EstatisticasFalsas(() async => ResultadoPainel(dados)),
        largura: 360,
        escala: EscalaAndroid(letra),
      );
      await t.tap(find.text('Este mês'));
      await t.pumpAndSettle();
      await t.tap(find.text('Últimos 3 meses').last);
      await t.pumpAndSettle();
      expect(find.text('este mês, até hoje'), findsOneWidget);
      expect(t.takeException(), isNull);
      expect(todasPartidas(t, find.byType(PainelPage)), isEmpty);
    });
  }

  testWidgets('sem compras mostra a mensagem', (t) async {
    await abrir(
      t,
      _EstatisticasFalsas(() async => ResultadoPainel(_dados(nCompras: 0))),
    );
    expect(find.text('Não há compras neste período.'), findsOneWidget);
    expect(find.text('Por loja'), findsNothing);
  });

  testWidgets('erro mostra a mensagem e Tentar outra vez', (t) async {
    final repo = _EstatisticasFalsas(
      () async => throw const ErroDados('Sem rede e sem dados guardados.'),
    );
    await abrir(t, repo);
    expect(find.text('Sem rede e sem dados guardados.'), findsOneWidget);
    expect(find.text('Tentar outra vez'), findsOneWidget);

    repo.resposta = () async => ResultadoPainel(_dados());
    await t.tap(find.text('Tentar outra vez'));
    await t.pumpAndSettle();
    expect(find.text(formatarCent(12345)), findsOneWidget);
  });

  testWidgets('a 1000 px Por loja e Por categoria lado a lado', (t) async {
    await abrir(
      t,
      _EstatisticasFalsas(() async => ResultadoPainel(_dados())),
      largura: 1000,
    );
    expect(
      t.getTopLeft(find.text('Por loja')).dy,
      t.getTopLeft(find.text('Por categoria')).dy,
    );
  });

  testWidgets('ecrã largo mas pouco espaço ao lado do menu: em coluna', (
    t,
  ) async {
    await abrir(
      t,
      _EstatisticasFalsas(() async => ResultadoPainel(_dados())),
      largura: 900,
      menu: 400,
    );
    expect(
      t.getTopLeft(find.text('Por categoria')).dy,
      greaterThan(t.getTopLeft(find.text('Por loja')).dy),
    );
  });

  testWidgets('a 400 px Por loja e Por categoria em coluna', (t) async {
    await abrir(
      t,
      _EstatisticasFalsas(() async => ResultadoPainel(_dados())),
      largura: 400,
    );
    expect(
      t.getTopLeft(find.text('Por categoria')).dy,
      greaterThan(t.getTopLeft(find.text('Por loja')).dy),
    );
  });

  group('tocar numa barra (Fase 14)', () {
    const detalheContinente = DetalhePainel(
      artigos: [
        ArtigoDetalhe(
          artigoId: 'a1',
          totalCent: 9000,
          quantidade: 6,
          pesoG: 0,
          nCompras: 2,
        ),
        ArtigoDetalhe(
          artigoId: 'a-apagado',
          totalCent: 1000,
          quantidade: 0,
          pesoG: 1250,
          nCompras: 1,
        ),
      ],
      semArtigoCent: 0,
      diferencaCent: 0,
    );

    Future<_EstatisticasFalsas> abrirFolha(
      WidgetTester t,
      String barra, {
      DetalhePainel detalhe = detalheContinente,
      ResultadoPainel? painel,
      DadosPainel? dados,
    }) async {
      final repo = _EstatisticasFalsas(
        () async => painel ?? ResultadoPainel(dados ?? _dados()),
      )..detalhe = () async => detalhe;
      await abrir(t, repo);
      await t.tap(find.bySemanticsLabel(RegExp('^${RegExp.escape(barra)}: ')));
      await t.pumpAndSettle();
      return repo;
    }

    testWidgets('loja: folha com título, artigos por ordem do total e total '
        'igual à barra', (t) async {
      final repo = await abrirFolha(t, 'Continente');
      expect(repo.barras.single.lojaId, 'l1');
      expect(repo.barras.single.categoriaIds, isEmpty);
      expect(find.text('Continente · Este mês'), findsOneWidget);
      final folha = find.byType(BottomSheet);
      expect(
        find.descendant(of: folha, matching: find.text('Leite')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: folha, matching: find.text('6 un · 2 compras')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: folha, matching: find.text('Artigo apagado')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: folha, matching: find.text('1,250 kg · 1 compra')),
        findsOneWidget,
      );
      expect(
        t
            .getTopLeft(
              find.descendant(of: folha, matching: find.text('Leite')),
            )
            .dy,
        lessThan(
          t
              .getTopLeft(
                find.descendant(
                  of: folha,
                  matching: find.text('Artigo apagado'),
                ),
              )
              .dy,
        ),
      );
      // Total igual ao valor da barra (10000).
      expect(
        find.descendant(of: folha, matching: find.text(formatarCent(10000))),
        findsOneWidget,
      );
      expect(find.textContaining('Linhas sem artigo'), findsNothing);
      expect(find.textContaining('Diferença'), findsNothing);
    });

    testWidgets('linhas sem artigo e diferença só quando não são 0', (t) async {
      await abrirFolha(
        t,
        'Continente',
        detalhe: const DetalhePainel(
          artigos: [
            ArtigoDetalhe(
              artigoId: 'a1',
              totalCent: 9000,
              quantidade: 1,
              pesoG: 0,
              nCompras: 1,
            ),
          ],
          semArtigoCent: 700,
          diferencaCent: 300,
        ),
      );
      expect(find.text('Linhas sem artigo'), findsOneWidget);
      expect(find.text('Diferença do total das compras'), findsOneWidget);
      expect(find.text(formatarCent(700)), findsOneWidget);
      expect(find.text(formatarCent(300)), findsOneWidget);
    });

    testWidgets('categoria e "Sem categoria"', (t) async {
      final repo = await abrirFolha(t, 'Laticínios');
      expect(repo.barras.single.categoriaIds, ['c1']);
      expect(repo.barras.single.semCategoria, isFalse);
      expect(repo.barras.single.lojaId, isNull);
      expect(find.text('Laticínios · Este mês'), findsOneWidget);

      await t.tapAt(const Offset(10, 10)); // fecha a folha
      await t.pumpAndSettle();
      await t.tap(find.bySemanticsLabel(RegExp('^Sem categoria: ')));
      await t.pumpAndSettle();
      expect(repo.barras.last.categoriaIds, isEmpty);
      expect(repo.barras.last.semCategoria, isTrue);
    });

    testWidgets('"Outras": as categorias depois das 8 maiores', (t) async {
      final repo = await abrirFolha(
        t,
        'Outras',
        dados: DadosPainel(
          totalCent: 1000,
          nCompras: 1,
          poupancaCent: 0,
          porMes: [TotalMes(DateTime(2026, 10), 1000, 1)],
          porLoja: const [TotalLoja('l1', 1000, 1)],
          porCategoria: [
            for (var i = 1; i <= 9; i++) TotalCategoria('c$i', 100),
            const TotalCategoria(null, 100),
          ],
          artigos: const [],
        ),
      );
      expect(repo.barras.single.categoriaIds, ['c9']);
      expect(repo.barras.single.semCategoria, isTrue);
      expect(find.text('Outras · Este mês'), findsOneWidget);
    });

    testWidgets('tocar num artigo abre o detalhe do artigo', (t) async {
      await abrirFolha(t, 'Continente');
      await t.tap(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.text('Leite'),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
    });

    testWidgets('sem rede: mostra a mensagem', (t) async {
      final repo = _EstatisticasFalsas(() async => ResultadoPainel(_dados()))
        ..detalhe = () async =>
            throw const ErroDados('Sem rede: liga-te para ver os artigos.');
      await abrir(t, repo);
      await t.tap(find.bySemanticsLabel(RegExp('^Continente: ')));
      await t.pumpAndSettle();
      expect(
        find.text('Sem rede: liga-te para ver os artigos.'),
        findsOneWidget,
      );
    });

    testWidgets('Painel da cache: a folha avisa que a lista é de agora', (
      t,
    ) async {
      await abrirFolha(
        t,
        'Continente',
        painel: ResultadoPainel(_dados(), guardadoEm: DateTime(2026, 10, 1)),
      );
      expect(
        find.text('O Painel está desatualizado; esta lista é de agora.'),
        findsOneWidget,
      );
    });
  });
}
