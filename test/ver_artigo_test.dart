import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/medida.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/artigos/ver_artigo.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const _leite = Artigo(
  id: 'a1',
  nome: 'Leite',
  categoriaId: null,
  unidade: Unidade.un,
);
const _lojas = [
  Loja(id: 'l1', slug: 'continente', nome: 'Continente', cor: '#eb6834'),
  Loja(id: 'l2', slug: 'lidl', nome: 'Lidl'),
];

RegistoPreco _registo(
  String id,
  String loja,
  DateTime data,
  int cent, [
  String? texto,
]) => RegistoPreco(
  id: id,
  artigoId: 'a1',
  lojaId: loja,
  data: data,
  precoCent: cent,
  origem: OrigemPreco.manual,
  texto: texto,
);

/// Guarda as chamadas a definirEmbalagem.
class _Artigos implements ArtigosRepository {
  final definidas = <(String, String, Medida?)>[];

  @override
  Future<void> definirEmbalagem(
    String artigoId,
    String chave,
    Medida? medida,
  ) async => definidas.add((artigoId, chave, medida));

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  Future<void> abrir(
    WidgetTester t,
    List<RegistoPreco> registos, {
    Size tamanho = const Size(600, 1400),
    Artigo artigo = _leite,
    List<PrecoAtual> precos = const [],
    ArtigosRepository? repositorio,
  }) async {
    t.view.physicalSize = tamanho;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          lojasProvider.overrideWith((_) => Stream.value(_lojas)),
          categoriasProvider.overrideWith((_) => Stream.value(const [])),
          precosAtuaisProvider.overrideWith((_) => Stream.value(precos)),
          artigosProvider.overrideWith((_) => Stream.value([artigo])),
          if (repositorio != null)
            artigosRepositoryProvider.overrideWithValue(repositorio),
          registosPrecoProvider.overrideWith((_, _) => Stream.value(registos)),
        ],
        child: MaterialApp(
          theme: construirTema(Brightness.light, fontesGoogle: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => DialogoVerArtigo(artigo: artigo),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  testWidgets('com 3 registos mostra a evolução com um LineChart', (t) async {
    await abrir(t, [
      _registo('r1', 'l1', DateTime(2026, 9, 1), 99),
      _registo('r2', 'l2', DateTime(2026, 9, 10), 95),
      _registo('r3', 'l1', DateTime(2026, 10, 1), 105),
    ]);
    expect(find.text('Preço por unidade'), findsOneWidget);
    expect(find.byType(LineChart), findsOneWidget);
  });

  testWidgets('com 1 registo mostra a mensagem', (t) async {
    await abrir(t, [_registo('r1', 'l1', DateTime(2026, 9, 1), 99)]);
    expect(find.text('Preço por unidade'), findsOneWidget);
    expect(
      find.text('Ainda não há registos suficientes para o gráfico.'),
      findsOneWidget,
    );
    expect(find.byType(LineChart), findsNothing);
  });

  /// 100 dias entre o primeiro e o último registo (sem mudança de hora).
  final centoDias = [
    _registo('r1', 'l1', DateTime(2026, 5, 1), 99),
    _registo('r2', 'l2', DateTime(2026, 6, 10), 95),
    _registo('r3', 'l1', DateTime(2026, 8, 9), 105),
  ];
  LineChartData dados(WidgetTester t) =>
      t.widget<LineChart>(find.byType(LineChart)).data;

  testWidgets('a dica do gráfico fica dentro do gráfico', (t) async {
    await abrir(t, centoDias);
    final dica = dados(t).lineTouchData.touchTooltipData;
    expect(dica.fitInsideHorizontally, isTrue);
    expect(dica.fitInsideVertically, isTrue);
  });

  testWidgets('margem lateral de pelo menos 8 % do intervalo', (t) async {
    await abrir(t, centoDias);
    final d = dados(t);
    final xs = [
      for (final barra in d.lineBarsData)
        for (final p in barra.spots) p.x,
    ]..sort();
    final intervalo = xs.last - xs.first;
    expect(intervalo, 100);
    expect(xs.first - d.minX, greaterThanOrEqualTo(intervalo * 0.08));
    expect(d.maxX - xs.last, greaterThanOrEqualTo(intervalo * 0.08));
  });

  testWidgets('registos no mesmo dia: margem de 1 dia', (t) async {
    final dia = DateTime(2026, 1, 1);
    await abrir(t, [
      _registo('r1', 'l1', dia, 99),
      _registo('r2', 'l2', dia, 95),
    ]);
    expect(dados(t).minX, -1);
    expect(dados(t).maxX, 1);
  });

  testWidgets('letra ×2 a 360 px: o diálogo sem transbordos', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await abrir(t, centoDias, tamanho: const Size(360, 760));
    expect(find.byType(LineChart), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  group('preço por kg ou litro', () {
    final dia = DateTime(2026, 9, 1);
    RegistoPreco r(String id, int cent, String? texto, [int mais = 0]) =>
        _registo(id, 'l1', dia.add(Duration(days: mais)), cent, texto);
    List<double> valores(WidgetTester t) => [
      for (final b in dados(t).lineBarsData)
        for (final p in b.spots) p.y,
    ];

    testWidgets('todos com tamanho: gráfico e preço da loja por kg', (t) async {
      await abrir(
        t,
        [r('a', 100, 'ARROZ 500G'), r('b', 300, 'ARROZ 1KG', 5)],
        precos: [
          PrecoAtual(artigoId: 'a1', lojaId: 'l1', precoCent: 300, data: dia),
        ],
      );
      expect(find.text('Preço por kg'), findsOneWidget);
      expect(valores(t), [2.0, 3.0]);
      expect(find.textContaining('≈ 3,00'), findsOneWidget);
      expect(find.textContaining('sem tamanho'), findsNothing);
      expect(find.textContaining('(do texto)'), findsNWidgets(2));
    });

    testWidgets('a dica leva o preço por kg, o pago e o tamanho', (t) async {
      await abrir(t, [r('a', 100, 'ARROZ 500G'), r('b', 300, 'ARROZ 1KG', 5)]);
      final d = dados(t);
      final item = d.lineTouchData.touchTooltipData.getTooltipItems([
        LineBarSpot(d.lineBarsData.first, 0, d.lineBarsData.first.spots.first),
      ]).single!;
      expect(item.text, contains('2,00'));
      expect(item.text, contains('/kg'));
      expect(item.text, contains('1,00'));
      expect(item.text, contains('500 g'));
    });

    testWidgets('alguns sem tamanho: ficam de fora, com nota', (t) async {
      await abrir(t, [
        r('a', 100, 'ARROZ 500G'),
        r('b', 300, 'ARROZ 1KG', 5),
        r('c', 450, 'ARROZ XXL', 9),
      ]);
      expect(valores(t), [2.0, 3.0]);
      expect(find.text('1 sem tamanho: definir em Embalagens'), findsOneWidget);
      expect(find.text('Continente · sem tamanho'), findsOneWidget);
    });

    testWidgets('menos de 2 com tamanho: gráfico por unidade', (t) async {
      await abrir(t, [r('a', 100, 'ARROZ 500G'), r('b', 300, 'ARROZ', 5)]);
      expect(find.text('Preço por unidade'), findsOneWidget);
      expect(valores(t), [1.0, 3.0]);
      expect(find.textContaining('definir em Embalagens'), findsNothing);
    });

    testWidgets('g e ml misturados: só a medida com mais registos', (t) async {
      await abrir(t, [
        r('a', 100, 'SUMO 500ML'),
        r('b', 300, 'SUMO 1L', 5),
        r('c', 450, 'SUMO 1KG', 9),
      ]);
      expect(find.text('Preço por litro'), findsOneWidget);
      expect(valores(t), [2.0, 3.0]);
      expect(find.text('1 em quilos fora do gráfico'), findsOneWidget);
    });

    testWidgets('artigo ao peso: sem tamanhos nem Embalagens', (t) async {
      await abrir(
        t,
        [r('a', 100, 'MACA 1KG'), r('b', 300, 'MACA', 5)],
        artigo: const Artigo(
          id: 'a1',
          nome: 'Maçã',
          categoriaId: null,
          unidade: Unidade.kg,
        ),
      );
      expect(find.text('Evolução do preço'), findsOneWidget);
      expect(find.text('Embalagens'), findsNothing);
      expect(valores(t), [1.0, 3.0]);
    });

    testWidgets('definir o tamanho de uma loja e texto', (t) async {
      final repositorio = _Artigos();
      await abrir(t, [r('a', 299, 'ARROZ XXL')], repositorio: repositorio);
      await t.tap(find.text('Definir'));
      await t.pumpAndSettle();
      expect(find.text('Limpar'), findsNothing);

      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
      expect(find.textContaining('maior que zero'), findsOneWidget);

      await t.enterText(find.byType(TextField), '1,5');
      await t.tap(find.text('g'));
      await t.pumpAndSettle();
      await t.tap(find.text('kg').last);
      await t.pumpAndSettle();
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
      expect(repositorio.definidas, [
        ('a1', 'l1|arroz xxl', const Medida(1500, TipoMedida.g)),
      ]);
    });

    testWidgets('um tamanho definido aparece e pode limpar-se', (t) async {
      final repositorio = _Artigos();
      await abrir(
        t,
        [r('a', 299, 'ARROZ XXL')],
        repositorio: repositorio,
        artigo: const Artigo(
          id: 'a1',
          nome: 'Arroz',
          categoriaId: null,
          unidade: Unidade.un,
          embalagens: {'l1|arroz xxl': Medida(1500, TipoMedida.g)},
        ),
      );
      expect(find.text('Continente · 1,5 kg'), findsOneWidget);
      await t.tap(find.text('Definir'));
      await t.pumpAndSettle();
      expect(find.text('1,5'), findsOneWidget);
      await t.tap(find.text('Limpar'));
      await t.pumpAndSettle();
      expect(repositorio.definidas, [('a1', 'l1|arroz xxl', null)]);
    });

    testWidgets('letra ×2 a 360 px com Embalagens: sem transbordos', (t) async {
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(
        t,
        [
          r('a', 100, 'ARROZ BASMATI CAROLINO EXTRA LONGO 500G'),
          r('b', 300, 'ARROZ BASMATI XXL', 5),
          r('c', 300, 'ARROZ 1KG', 9),
        ],
        precos: [
          PrecoAtual(artigoId: 'a1', lojaId: 'l1', precoCent: 300, data: dia),
        ],
        tamanho: const Size(360, 760),
      );
      expect(t.takeException(), isNull);
      await t.ensureVisible(find.text('Definir').first);
      await t.tap(find.text('Definir').first);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('"Fechar" fecha o diálogo', (t) async {
    await abrir(t, const []);
    await t.tap(find.text('Fechar'));
    await t.pumpAndSettle();
    expect(find.byType(DialogoVerArtigo), findsNothing);
  });

  testWidgets('"Editar" abre o diálogo de edição', (t) async {
    await abrir(t, const []);
    await t.tap(find.text('Editar'));
    await t.pumpAndSettle();
    expect(find.text('Editar artigo'), findsOneWidget);
  });
}
