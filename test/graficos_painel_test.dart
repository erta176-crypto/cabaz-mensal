import 'dart:io';

import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/domain/orcamento.dart';
import 'package:cabaz_mensal/features/estatisticas/cores.dart';
import 'package:cabaz_mensal/features/painel/graficos_painel.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'escala_android.dart';
import 'palavras.dart';

Future<void> _mostrar(
  WidgetTester t,
  Widget w, {
  double largura = 400,
  double letra = 1,
  TextScaler? escala,
}) async {
  t.view.physicalSize = Size(largura, 1200);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(
    MaterialApp(
      theme: construirTema(Brightness.light, fontesGoogle: false),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: escala),
        child: child!,
      ),
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: w,
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

/// A letra da app; fica ativa para os testes seguintes deste ficheiro.
Future<void> _letraDaApp(WidgetTester t) async {
  final fonte = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
  await t.runAsync(
    (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(fonte)))).load,
  );
}

LinhaOrcamento _linha(int orcamento, int gasto) => (
  categoriaId: null,
  orcamentoCent: orcamento,
  gastoCent: gasto,
  faltaCent: orcamento - gasto,
  nivel: nivel(gasto, orcamento),
);

ItemPainel _item(String rotulo, int cent, {VoidCallback? aoTocar}) =>
    (rotulo: rotulo, cent: cent, cor: Colors.orange, aoTocar: aoTocar);

void main() {
  group('HeroiPainel e anel do orçamento', () {
    CircularProgressIndicator anel(WidgetTester t) =>
        t.widget(find.byType(CircularProgressIndicator));

    testWidgets('dentro do limite: total, "faltam X de Y", anel verde', (
      t,
    ) async {
      await _letraDaApp(t);
      await _mostrar(
        t,
        HeroiPainel(
          rotulo: 'Gasto em novembro',
          totalCent: 42000,
          orcamento: _linha(50000, 42000),
        ),
      );
      expect(find.text('Gasto em novembro'), findsOneWidget);
      expect(find.text(formatarCent(42000)), findsOneWidget);
      expect(
        find.text('faltam ${formatarCent(8000)} de ${formatarCent(50000)}'),
        findsOneWidget,
      );
      expect(find.text('84 %'), findsOneWidget);
      expect(anel(t).value, closeTo(0.84, 0.001));
      expect(anel(t).color, CoresCabaz.claro.anelOk);
      expect(anel(t).backgroundColor, CoresCabaz.claro.brancoSobreAzul25);
      expect(t.getSize(find.byType(AnelOrcamento)).width, 70);
      expect(find.bySemanticsLabel('Orçamento: 84 % gasto'), findsOneWidget);
    });

    testWidgets('ultrapassado: "passou X", anel cheio e vermelho-claro', (
      t,
    ) async {
      await _mostrar(
        t,
        HeroiPainel(
          rotulo: 'Gasto em novembro',
          totalCent: 49100,
          orcamento: _linha(40000, 49100),
        ),
      );
      expect(find.text('passou ${formatarCent(9100)}'), findsOneWidget);
      expect(find.textContaining('faltam'), findsNothing);
      expect(find.text('123 %'), findsOneWidget);
      expect(anel(t).value, 1);
      expect(anel(t).color, CoresCabaz.claro.anelPassou);
    });

    testWidgets('sem orçamento: sem anel e sem a linha "faltam"', (t) async {
      await _mostrar(
        t,
        const HeroiPainel(rotulo: 'Gasto · Este ano', totalCent: 1234),
      );
      expect(find.text(formatarCent(1234)), findsOneWidget);
      expect(find.byType(AnelOrcamento), findsNothing);
      expect(find.textContaining('faltam'), findsNothing);
      expect(find.textContaining('passou'), findsNothing);
    });

    testWidgets('com aoTocarAnel, o anel e a seta são um botão', (t) async {
      var toques = 0;
      await _mostrar(
        t,
        HeroiPainel(
          rotulo: 'Gasto em novembro',
          totalCent: 42000,
          orcamento: _linha(50000, 42000),
          aoTocarAnel: () => toques++,
        ),
      );
      final botao = find.bySemanticsLabel(
        'Orçamento: 84 % gasto. Abrir orçamento',
      );
      expect(botao, findsOneWidget);
      expect(find.byIcon(Icons.chevron_right), findsOneWidget);
      await t.tap(find.byIcon(Icons.chevron_right));
      await t.tap(find.byType(AnelOrcamento));
      expect(toques, 2);
    });

    testWidgets('letra ×2 a 360 px: sem transbordos', (t) async {
      await _mostrar(
        t,
        HeroiPainel(
          rotulo: 'Gasto em novembro',
          totalCent: 123456,
          orcamento: _linha(150000, 123456),
        ),
        largura: 360,
        letra: 2,
      );
      expect(t.takeException(), isNull);
    });
  });

  group('anel do orçamento com a escala da letra do Android 14', () {
    for (final (letra, gasto) in [
      for (final l in [1.0, 1.25, 2.0])
        for (final g in [84000, 100000, 134000]) (l, g),
    ]) {
      testWidgets('letra ×$letra, ${gasto ~/ 1000} %: o texto cabe no anel, '
          'com 4 px de folga, e nada parte', (t) async {
        await _letraDaApp(t);
        await _mostrar(
          t,
          HeroiPainel(
            rotulo: 'Gasto em novembro',
            totalCent: gasto,
            orcamento: _linha(100000, gasto),
            aoTocarAnel: () {},
          ),
          largura: 360,
          escala: EscalaAndroid(letra),
        );
        expect(t.takeException(), isNull);
        final anel = t.getRect(find.byType(CircularProgressIndicator));
        final texto = t.getRect(find.text('${gasto ~/ 1000} %'));
        expect(anel.width, closeTo(anel.height, 0.01));
        // Com a letra a 100 %, o anel fica como era.
        expect(anel.width, letra == 1 ? 70 : greaterThanOrEqualTo(70));
        final livre = anel.width / 2 - 4; // raio por dentro do traço
        for (final canto in [
          texto.topLeft,
          texto.topRight,
          texto.bottomLeft,
          texto.bottomRight,
        ]) {
          expect(
            (canto - anel.center).distance,
            lessThanOrEqualTo(livre - 4 + 0.01),
          );
        }
        expect(todasPartidas(t, find.byType(HeroiPainel)), isEmpty);
        expect(t.getRect(find.byType(HeroiPainel)).right, 344);
        expect(anel.right, lessThanOrEqualTo(344));
      });
    }

    testWidgets('letra ×2 e total comprido: o anel passa para baixo do total', (
      t,
    ) async {
      await _mostrar(
        t,
        HeroiPainel(
          rotulo: 'Gasto em novembro',
          totalCent: 12345678900,
          orcamento: _linha(10000000000, 12345678900),
          aoTocarAnel: () {},
        ),
        largura: 360,
        escala: const EscalaAndroid(2),
      );
      expect(t.takeException(), isNull);
      expect(
        t.getRect(find.byType(AnelOrcamento)).top,
        greaterThanOrEqualTo(t.getRect(find.textContaining('passou')).bottom),
      );
      expect(todasPartidas(t, find.byType(HeroiPainel)), isEmpty);
    });
  });

  group('DonutLojas', () {
    testWidgets('1 loja: uma fatia de volta inteira e "1 loja" ao centro', (
      t,
    ) async {
      await _mostrar(t, DonutLojas(itens: [_item('Lidl', 12345)]));
      final pintor =
          t
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byType(DonutLojas),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as PintorDonut;
      final f = pintor.fatias();
      expect(f, hasLength(1));
      expect(f.single.$2, closeTo(2 * 3.14159265, 1e-6));
      expect(find.text('1'), findsOneWidget);
      expect(find.text('loja'), findsOneWidget);
      // Legenda arredondada ao euro; o leitor de ecrã lê o valor exato.
      expect(find.text(formatarEuros(12345)), findsOneWidget);
      expect(
        find.bySemanticsLabel('Lidl: ${formatarCent(12345)}, 100 %'),
        findsOneWidget,
      );
      expect(t.getSize(find.byType(DonutLojas)).height, greaterThan(91));
    });

    testWidgets('4 lojas: 4 fatias proporcionais e seguidas, legenda com '
        'as 4, tocar abre a loja', (t) async {
      var tocada = '';
      await _mostrar(
        t,
        DonutLojas(
          itens: [
            for (final (n, c) in [
              ('Pingo Doce', 4000),
              ('Lidl', 3000),
              ('Mercadona', 2000),
              ('Intermarché', 1000),
            ])
              _item(n, c, aoTocar: () => tocada = n),
          ],
        ),
      );
      final pintor =
          t
                  .widget<CustomPaint>(
                    find.descendant(
                      of: find.byType(DonutLojas),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .painter!
              as PintorDonut;
      final f = pintor.fatias();
      expect(f, hasLength(4));
      expect(f.first.$1, closeTo(-3.14159265 / 2, 1e-6));
      expect(f[0].$2 / f[3].$2, closeTo(4, 1e-9));
      for (var i = 1; i < 4; i++) {
        expect(f[i].$1, closeTo(f[i - 1].$1 + f[i - 1].$2, 1e-9));
      }
      expect(find.text('4'), findsOneWidget);
      expect(find.text('lojas'), findsOneWidget);
      final mercadona = find.bySemanticsLabel(RegExp('^Mercadona: '));
      expect(t.getSize(mercadona).height, greaterThanOrEqualTo(48));
      await t.tap(mercadona);
      expect(tocada, 'Mercadona');
    });

    for (final (valores, textos) in [
      ([5000, 5000], ['50 %', '50 %']),
      // Somam 99 e 101.
      ([1000, 1000, 1000], ['33 %', '33 %', '33 %']),
      ([335, 335, 330], ['34 %', '34 %', '33 %']),
      ([99999, 1], ['100 %', '<1 %']),
      ([1000, 0], ['100 %', '0 %']),
      ([0, 0], ['0 %', '0 %']),
    ]) {
      testWidgets('percentagens de $valores: $textos', (t) async {
        await _mostrar(
          t,
          DonutLojas(
            itens: [for (final (i, v) in valores.indexed) _item('Loja $i', v)],
          ),
        );
        for (final (i, v) in valores.indexed) {
          expect(
            find.bySemanticsLabel('Loja $i: ${formatarCent(v)}, ${textos[i]}'),
            findsOneWidget,
          );
        }
        for (final texto in textos.toSet()) {
          expect(
            find.text(texto),
            findsNWidgets(textos.where((x) => x == texto).length),
          );
        }
      });
    }

    testWidgets('letra ×2 a 360 px: legenda por baixo, sem transbordos', (
      t,
    ) async {
      await _mostrar(
        t,
        DonutLojas(
          itens: [_item('Pingo Doce Monteficticio', 400000), _item('Lidl', 1)],
        ),
        largura: 360,
        letra: 2,
      );
      expect(t.takeException(), isNull);
      expect(
        t.getTopLeft(find.text('Lidl')).dy,
        greaterThan(t.getBottomLeft(find.text('2')).dy),
      );
      // Os valores passam para baixo do nome em todas as linhas.
      expect(
        t.getTopLeft(find.text('<1 %')).dy,
        greaterThanOrEqualTo(t.getBottomLeft(find.text('Lidl')).dy),
      );
    });
  });

  // Com a escala do Android 14, a legenda fica ao lado do anel mesmo com letra
  // grande, se houver espaço: 308 px é o mínimo.
  group('DonutLojas com a escala da letra do Android 14', () {
    for (final (largura, letra) in [
      for (final l in [308.0, 340.0, 380.0])
        for (final e in [1.0, 1.25, 2.0]) (l, e),
    ]) {
      testWidgets('$largura px e letra ×$letra: nenhuma palavra nem valor '
          'parte', (t) async {
        final fonte = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
        await t.runAsync(
          (FontLoader(
            'Roboto',
          )..addFont(Future.value(ByteData.sublistView(fonte)))).load,
        );
        const lojas = [
          'Intermarché',
          'Pingo Doce',
          'Continente',
          'Mercadona',
          'E.Leclerc',
          'Lidl',
        ];
        await _mostrar(
          t,
          DonutLojas(itens: [for (final l in lojas) _item(l, 123400)]),
          largura: largura + 32,
          escala: EscalaAndroid(letra),
        );
        expect(t.takeException(), isNull);
        expect([
          for (final l in lojas) ...palavrasPartidas(t, find.text(l)),
        ], isEmpty);
        final alturas = {
          for (final e in find.text(formatarEuros(123400)).evaluate())
            e.size!.height,
        };
        expect(alturas.single, lessThan(EscalaAndroid(letra).scale(14) * 2));
      });
    }
  });

  group('LinhasCategoria', () {
    final cores = coresCategoria('Laticínios e ovos', Brightness.light);

    testWidgets('mostra rótulos, valores, quadrado e barra proporcional', (
      t,
    ) async {
      await _mostrar(
        t,
        LinhasCategoria(
          itens: [
            (item: _item('Laticínios', 12345), cores: cores),
            (
              item: _item('Fruta', 500),
              cores: coresCategoria('Frutas', Brightness.light),
            ),
          ],
        ),
      );
      expect(find.text('Laticínios'), findsOneWidget);
      expect(find.text('Fruta'), findsOneWidget);
      expect(find.text(formatarCent(12345)), findsOneWidget);
      expect(find.text(formatarCent(500)), findsOneWidget);
      expect(find.text('🥛'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Laticínios: ${formatarCent(12345)}'),
        findsOneWidget,
      );
      final barras = t
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .toList();
      expect(barras.first.value, 1);
      expect(barras.last.value, closeTo(500 / 12345, 1e-9));
      expect(barras.first.color, cores.realce);
      expect(barras.first.minHeight, 5);
    });

    testWidgets('com aoTocar: botão com 48 px que chama aoTocar; sem '
        'aoTocar: não é botão', (t) async {
      var toques = 0;
      await _mostrar(
        t,
        LinhasCategoria(
          itens: [
            (
              item: _item('Laticínios', 12345, aoTocar: () => toques++),
              cores: cores,
            ),
            (item: _item('Fruta', 500), cores: cores),
          ],
        ),
      );
      final botao = find.bySemanticsLabel(RegExp('^Laticínios: '));
      expect(t.getSize(botao).height, greaterThanOrEqualTo(48));
      expect(t.getSemantics(botao).flagsCollection.isButton, isTrue);
      expect(
        t
            .getSemantics(find.bySemanticsLabel(RegExp('^Fruta: ')))
            .flagsCollection
            .isButton,
        isFalse,
      );
      await t.tap(botao);
      expect(toques, 1);
    });

    testWidgets('nome comprido parte em 2 linhas; o valor fica numa', (
      t,
    ) async {
      await _mostrar(
        t,
        LinhasCategoria(
          itens: [
            (
              item: _item('Doces, snacks e frutos secos variados', 123456),
              cores: cores,
            ),
          ],
        ),
        largura: 360,
        letra: 1.3,
      );
      expect(t.takeException(), isNull);
      final linha = t.getSize(find.text(formatarCent(123456))).height;
      expect(
        t.getSize(find.text('Doces, snacks e frutos secos variados')).height,
        greaterThan(linha * 1.5),
      );
    });

    testWidgets('lista vazia mostra a mensagem', (t) async {
      await _mostrar(t, const LinhasCategoria(itens: []));
      expect(find.text('Sem dados no período.'), findsOneWidget);
    });
  });
}
