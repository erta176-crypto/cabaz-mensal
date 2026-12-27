import 'dart:io';

import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/estatisticas/cores.dart';
import 'package:cabaz_mensal/features/estatisticas/grafico_meses.dart';
import 'package:cabaz_mensal/features/estatisticas/grafico_preco.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'escala_android.dart';
import 'palavras.dart';

Future<void> _mostrar(WidgetTester t, Widget w) async {
  await t.pumpWidget(
    MaterialApp(
      theme: construirTema(Brightness.light, fontesGoogle: false),
      home: Scaffold(body: SingleChildScrollView(child: w)),
    ),
  );
  await t.pumpAndSettle();
}

const _lojas = [
  Loja(id: 'l1', slug: 'continente', nome: 'Continente', cor: '#eb6834'),
  Loja(id: 'l2', slug: 'lidl', nome: 'Lidl'),
];

RegistoPreco _registo(String id, String loja, DateTime data, int cent) =>
    RegistoPreco(
      id: id,
      artigoId: 'a1',
      lojaId: loja,
      data: data,
      precoCent: cent,
      origem: OrigemPreco.talao,
    );

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  group('corDaLoja', () {
    final esquema = construirTema(
      Brightness.light,
      fontesGoogle: false,
    ).colorScheme;

    test('#rrggbb vira a cor da loja', () {
      expect(corDaLoja(_lojas[0], esquema), const Color(0xFFEB6834));
    });

    test('sem # ou null e sem cadeia conhecida → primary', () {
      expect(
        corDaLoja(
          const Loja(id: 'x', slug: 'x', nome: 'X', cor: 'eb6834'),
          esquema,
        ),
        esquema.primary,
      );
      expect(
        corDaLoja(const Loja(id: 'y', slug: 'y', nome: 'Mercearia'), esquema),
        esquema.primary,
      );
    });

    test('sem cor guardada → cor da cadeia pelo nome ou pela cadeia', () {
      expect(corDaLoja(_lojas[1], esquema), Cores.lojaLidl);
      for (final (nome, cadeia, cor) in [
        ('Mercadona Vila Inventada', null, Cores.lojaMercadona),
        ('PINGO DOCE Monteficticio', null, Cores.lojaPingoDoce),
        ('Intermarché', null, Cores.lojaIntermarche),
        ('Loja da esquina', 'Pingo Doce', Cores.lojaPingoDoce),
      ]) {
        expect(
          corDaLoja(
            Loja(id: 'z', slug: 'z', nome: nome, cadeia: cadeia),
            esquema,
          ),
          cor,
          reason: nome,
        );
      }
    });

    test('a cor guardada vence a da cadeia', () {
      expect(
        corDaLoja(
          const Loja(id: 'l', slug: 'lidl', nome: 'Lidl', cor: '#2a78d6'),
          esquema,
        ),
        const Color(0xFF2A78D6),
      );
    });
  });

  group('coresCategoria', () {
    test('mapeia as categorias pelo nome, com par neutro para as outras', () {
      for (final (nome, realce) in [
        ('Frutas e legumes', Cores.categoriaVerde),
        ('Padaria e pastelaria', Cores.ambar),
        ('Carne e charcutaria', Cores.categoriaVermelho),
        ('Laticínios e ovos', Cores.azul),
        ('Vegetariano', Cores.verde),
        ('Mercearia', Cores.textoSecundario),
        (null, Cores.textoSecundario),
      ]) {
        expect(
          coresCategoria(nome, Brightness.light).realce,
          realce,
          reason: nome,
        );
      }
      expect(
        coresCategoria('Frutas e legumes', Brightness.light).fundo,
        Cores.categoriaVerdeFundo,
      );
      expect(coresCategoria('Laticínios e ovos', Brightness.light).emoji, '🥛');
    });

    for (final brilho in Brightness.values) {
      test('realce ≥ 3:1 contra o cartão (${brilho.name})', () {
        final cartao = construirTema(
          brilho,
          fontesGoogle: false,
        ).colorScheme.surfaceContainerLow;
        for (final nome in [
          'Frutas e legumes',
          'Padaria e pastelaria',
          'Carne e charcutaria',
          'Laticínios e ovos',
          'Vegetariano',
          'Mercearia',
        ]) {
          final realce = coresCategoria(nome, brilho).realce;
          final l1 = realce.computeLuminance(), l2 = cartao.computeLuminance();
          final contraste =
              (l1 > l2 ? l1 + 0.05 : l2 + 0.05) /
              (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
          expect(contraste, greaterThanOrEqualTo(3), reason: nome);
        }
      });
    }
  });

  // Uma só regra para a cor da loja (Lista, Artigos, Painel, Histórico).
  test('corDeHex: só #rrggbb', () {
    expect(corDeHex('#eb6834'), const Color(0xFFEB6834));
    expect(corDeHex('#EB6834'), const Color(0xFFEB6834));
    expect(corDeHex('eb6834'), isNull);
    expect(corDeHex('#fff'), isNull);
    expect(corDeHex('#eb68341'), isNull);
    expect(corDeHex(null), isNull);
  });

  group('GraficoMeses', () {
    final tres = [
      TotalMes(DateTime(2026, 8), 1000, 1),
      TotalMes(DateTime(2026, 9), 0, 0),
      TotalMes(DateTime(2026, 10), 12345, 3),
    ];

    testWidgets('lista do mais recente para o mais antigo, sem BarChart', (
      t,
    ) async {
      await _mostrar(t, GraficoMeses(meses: tres));
      expect(
        t.getTopLeft(find.text('outubro 2026')).dy,
        lessThan(t.getTopLeft(find.text('agosto 2026')).dy),
      );
      expect(find.text(formatarCent(12345)), findsOneWidget);
      expect(find.text(formatarCent(0)), findsOneWidget);
      expect(find.text(formatarCent(1000)), findsOneWidget);
      expect(find.byType(BarChart), findsNothing);
      expect(find.textContaining('Ver os'), findsNothing);
    });

    testWidgets('cada linha é um nó de semântica com mês e valor', (t) async {
      await _mostrar(t, GraficoMeses(meses: tres));
      expect(
        find.bySemanticsLabel('outubro 2026: ${formatarCent(12345)}'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('setembro 2026: ${formatarCent(0)}'),
        findsOneWidget,
      );
    });

    testWidgets('o mês atual tem outra cor e o nome a negrito', (t) async {
      await _mostrar(
        t,
        GraficoMeses(meses: tres, mesAtual: DateTime(2026, 10)),
      );
      final esquema = construirTema(
        Brightness.light,
        fontesGoogle: false,
      ).colorScheme;
      final cores = [
        for (final b in t.widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(FractionallySizedBox),
            matching: find.byType(DecoratedBox),
          ),
        ))
          (b.decoration as BoxDecoration).gradient,
      ];
      expect(cores, [
        gradienteBarra(CoresCabaz.claro.realceBarra),
        gradienteBarra(esquema.secondary),
        gradienteBarra(esquema.secondary),
      ]);
      FontWeight? peso(String mes) =>
          t.widget<Text>(find.text(mes)).style?.fontWeight;
      expect(peso('outubro 2026'), FontWeight.bold);
      expect(peso('agosto 2026'), isNull);
    });

    testWidgets('o mês atual diz "este mês, até hoje", por baixo da barra e no '
        'leitor de ecrã; os outros não', (t) async {
      await _mostrar(
        t,
        GraficoMeses(meses: tres, mesAtual: DateTime(2026, 10)),
      );
      final nota = find.text('este mês, até hoje');
      expect(nota, findsOneWidget);
      expect(
        t.getTopLeft(nota).dy,
        greaterThan(
          t.getBottomLeft(find.byType(FractionallySizedBox).first).dy,
        ),
      );
      expect(
        t.getBottomLeft(nota).dy,
        lessThan(t.getTopLeft(find.text('setembro 2026')).dy),
      );
      for (final texto in ['este mês, até hoje', 'outubro 2026']) {
        expect(
          t.widget<Text>(find.text(texto)).style?.color,
          CoresCabaz.claro.realceTexto,
        );
      }
      expect(
        find.bySemanticsLabel(
          'outubro 2026, este mês até hoje: ${formatarCent(12345)}',
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('setembro 2026: ${formatarCent(0)}'),
        findsOneWidget,
      );
    });

    testWidgets('sem mês atual nas linhas, a nota não aparece', (t) async {
      await _mostrar(t, GraficoMeses(meses: tres));
      expect(find.text('este mês, até hoje'), findsNothing);
      await _mostrar(
        t,
        GraficoMeses(meses: tres, mesAtual: DateTime(2026, 11)),
      );
      expect(find.text('este mês, até hoje'), findsNothing);
    });

    for (final letra in [1.0, 1.25, 2.0]) {
      testWidgets('escala do Android ×$letra a 360 px: nenhuma palavra nem '
          'valor parte', (t) async {
        final fonte = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
        await t.runAsync(
          (FontLoader(
            'Roboto',
          )..addFont(Future.value(ByteData.sublistView(fonte)))).load,
        );
        // 360 px menos as margens do ecrã e do cartão.
        t.view.physicalSize = const Size(296, 1200);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            theme: construirTema(Brightness.light, fontesGoogle: false),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: EscalaAndroid(letra)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: GraficoMeses(meses: tres, mesAtual: DateTime(2026, 10)),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(todasPartidas(t, find.byType(GraficoMeses)), isEmpty);
      });
    }

    testWidgets('mais de 12 meses: mostra 12 e o botão alterna', (t) async {
      // 14 meses seguidos: janeiro de 2025 a fevereiro de 2026.
      final catorze = [
        for (var i = 0; i < 14; i++)
          TotalMes(DateTime(2025, 1 + i), 100 * (i + 1), 1),
      ];
      t.view.physicalSize = const Size(800, 1400);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await _mostrar(t, GraficoMeses(meses: catorze));

      expect(find.text('fevereiro 2026'), findsOneWidget);
      expect(find.text('março 2025'), findsOneWidget);
      expect(find.text('fevereiro 2025'), findsNothing);
      expect(find.text('janeiro 2025'), findsNothing);
      expect(find.text('Ver os 14 meses'), findsOneWidget);

      await t.tap(find.text('Ver os 14 meses'));
      await t.pumpAndSettle();
      expect(find.text('janeiro 2025'), findsOneWidget);
      expect(find.text('Ver só os últimos 12'), findsOneWidget);

      await t.tap(find.text('Ver só os últimos 12'));
      await t.pumpAndSettle();
      expect(find.text('janeiro 2025'), findsNothing);
    });

    testWidgets('exatamente 12 meses: sem botão', (t) async {
      final doze = [
        for (var i = 0; i < 12; i++)
          TotalMes(DateTime(2025, 1 + i), 100 * (i + 1), 1),
      ];
      await _mostrar(t, GraficoMeses(meses: doze));
      expect(find.textContaining('Ver os'), findsNothing);
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('letra grande num ecrã estreito não rebenta', (t) async {
      t.view.physicalSize = const Size(320, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(
          theme: construirTema(Brightness.light, fontesGoogle: false),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(child: GraficoMeses(meses: tres)),
          ),
        ),
      );
      await t.pumpAndSettle();

      expect(t.takeException(), isNull);
      // Todos os valores por baixo do nome, para as linhas ficarem iguais.
      for (final (mes, cent) in [
        ('outubro 2026', 12345),
        ('agosto 2026', 1000),
      ]) {
        expect(
          t.getTopLeft(find.text(formatarCent(cent))).dy,
          greaterThanOrEqualTo(t.getBottomLeft(find.text(mes)).dy),
        );
      }
      final valor = t.widget<Text>(find.text(formatarCent(12345)));
      expect(valor.maxLines, isNull);
      expect(valor.overflow, isNull);
    });
  });

  group('GraficoPreco', () {
    testWidgets('com 1 registo mostra a mensagem', (t) async {
      await _mostrar(
        t,
        GraficoPreco(
          registos: [_registo('r1', 'l1', DateTime(2026, 10, 1), 199)],
          lojas: _lojas,
        ),
      );
      expect(
        find.text('Ainda não há registos suficientes para o gráfico.'),
        findsOneWidget,
      );
      expect(find.byType(LineChart), findsNothing);
    });

    testWidgets('com 3 registos em 2 lojas: LineChart e legenda', (t) async {
      await _mostrar(
        t,
        GraficoPreco(
          registos: [
            _registo('r1', 'l1', DateTime(2026, 9, 1), 199),
            _registo('r2', 'l2', DateTime(2026, 9, 15), 189),
            _registo('r3', 'l1', DateTime(2026, 10, 1), 209),
          ],
          lojas: _lojas,
        ),
      );
      expect(find.byType(LineChart), findsOneWidget);
      final dados = t.widget<LineChart>(find.byType(LineChart)).data;
      // Sem rótulos soltos no mínimo e no máximo do eixo.
      expect(dados.titlesData.leftTitles.sideTitles.minIncluded, isFalse);
      expect(dados.titlesData.leftTitles.sideTitles.maxIncluded, isFalse);
      // Margem para os pontos das pontas não ficarem cortados.
      expect(dados.minX, lessThan(0));
      expect(dados.maxX, greaterThan(30)); // último registo: 30 dias
      expect(find.text('Continente'), findsOneWidget);
      expect(find.text('Lidl'), findsOneWidget);
    });

    testWidgets('mudança para a hora de verão: os dias contam certo', (
      t,
    ) async {
      await _mostrar(
        t,
        GraficoPreco(
          registos: [
            _registo('r1', 'l1', DateTime(2026, 3, 28), 199),
            _registo('r2', 'l1', DateTime(2026, 3, 30), 209),
          ],
          lojas: _lojas,
        ),
      );
      final dados = t.widget<LineChart>(find.byType(LineChart)).data;
      expect(dados.lineBarsData.single.spots.map((s) => s.x), [0, 2]);
    });
  });
}
