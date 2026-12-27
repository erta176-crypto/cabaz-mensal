import 'dart:io';
import 'dart:math';

import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/features/shell/barra_inferior.dart';
import 'package:cabaz_mensal/features/shell/entalhe_barra.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

/// `folgaMais` lida dentro da última página construída.
double? _folga;

Widget _app(String inicial) => MaterialApp.router(
  theme: construirTema(Brightness.light, fontesGoogle: false),
  routerConfig: GoRouter(
    initialLocation: inicial,
    routes: [
      ShellRoute(
        builder: (_, estado, filho) =>
            AppShell(localizacao: estado.matchedLocation, child: filho),
        routes: [
          for (final d in destinos)
            GoRoute(
              path: d.caminho,
              builder: (contexto, _) {
                _folga = ShellScope.of(contexto)!.folgaMais;
                return Pagina(
                  titulo: d.rotuloCurto,
                  // Como no Comparar: o cabeçalho sai ao rolar.
                  encolheAoRolar: d.caminho == '/comparar',
                  pesquisa: d.caminho == '/comparar' ? const TextField() : null,
                  corpo: ListView(
                    children: [
                      for (var i = 0; i < 40; i++)
                        SizedBox(height: 48, child: Text('linha $i')),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
    ],
  ),
);

Future<void> _abrir(
  WidgetTester t,
  String caminho, {
  Size tamanho = const Size(360, 800),
  double letra = 1,
}) async {
  t.view.physicalSize = tamanho;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(_app(caminho));
  await t.pumpAndSettle();
}

Finder _naBarra(Finder f) =>
    find.descendant(of: find.byType(BarraInferior), matching: f);

void main() {
  // Tipo de letra da app, com o nome do que os testes usam por omissão: na
  // letra de teste cada carácter tem a largura do tamanho.
  setUpAll(() async {
    final letra = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
    await (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(letra)))).load();
  });

  testWidgets('o "+" é coral com o ícone branco, nos dois temas', (t) async {
    for (final brilho in Brightness.values) {
      final tema = construirTema(brilho, fontesGoogle: false);
      final cores = tema.extension<CoresCabaz>()!;
      await t.pumpWidget(
        MaterialApp(
          theme: tema,
          home: Center(child: BotaoMais(aoTocar: () {})),
        ),
      );
      await t.pumpAndSettle();
      final botao = t.widget<FloatingActionButton>(
        find.byType(FloatingActionButton),
      );
      expect(botao.backgroundColor, cores.realce);
      expect(botao.foregroundColor, cores.sobreRealce);
    }
  });

  group('nomes dos destinos', () {
    double alturaDaBarra(WidgetTester t) =>
        t.getSize(find.byType(BarraInferior)).height;

    for (final letra in [1.0, 1.3]) {
      testWidgets('360 px, letra ×$letra: os 4 inteiros, numa linha', (
        t,
      ) async {
        await _abrir(t, '/painel', letra: letra);
        for (final d in destinosBarraInferior) {
          final texto = _naBarra(find.text(d.rotuloCurto));
          expect(texto, findsOneWidget);
          expect(t.getSize(texto).height, lessThan(12 * letra * 2));
        }
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('360 px, letra ×2: nenhum nome, ícones de 28 px, nomes para '
        'o leitor de ecrã e ao manter premido', (t) async {
      final semantica = t.ensureSemantics();
      await _abrir(t, '/painel', letra: 2);
      expect(_naBarra(find.byType(Text)), findsNothing);
      for (final icone in t.widgetList<Icon>(_naBarra(find.byType(Icon)))) {
        expect(icone.size, 28);
      }
      for (final d in destinosBarraInferior) {
        expect(_naBarra(find.bySemanticsLabel(d.rotuloCurto)), findsOneWidget);
      }
      expect(alturaDaBarra(t), 64);

      await t.longPress(find.byTooltip('Histórico'));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Histórico'), findsOneWidget);
      expect(t.takeException(), isNull);
      semantica.dispose();
    });

    testWidgets('decide a largura e não a letra: com ×1,5 não cabem a '
        '360 px e cabem a 480 px', (t) async {
      await _abrir(t, '/painel', letra: 1.5);
      expect(_naBarra(find.byType(Text)), findsNothing);
      await _abrir(t, '/painel', letra: 1.5, tamanho: const Size(480, 800));
      expect(_naBarra(find.byType(Text)), findsNWidgets(4));
    });

    testWidgets('com o espaço "Amplo" conta a largura já alargada', (t) async {
      Future<void> mostrar(double letra) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            theme: construirTema(Brightness.light, fontesGoogle: false),
            builder: (contexto, filho) => MediaQuery(
              data: MediaQuery.of(contexto)
                  .copyWith(textScaler: TextScaler.linear(letra)),
              child: MediaQuery.applyTextStyleOverrides(
                lineHeightScaleFactorOverride: 1.5,
                letterSpacingOverride: 1.5,
                wordSpacingOverride: 3,
                paragraphSpacingOverride: null,
                child: filho!,
              ),
            ),
            home: const AppShell(localizacao: '/painel', child: SizedBox()),
          ),
        );
        await t.pumpAndSettle();
      }

      await mostrar(1);
      expect(_naBarra(find.byType(Text)), findsNWidgets(4));
      expect(t.takeException(), isNull);
      // Com espaço "Normal", ×1,3 ainda cabe.
      await mostrar(1.3);
      expect(_naBarra(find.byType(Text)), findsNothing);
    });
  });

  testWidgets('o ativo distingue-se pela forma: pílula e ícone preenchido', (
    t,
  ) async {
    for (final letra in [1.0, 2.0]) {
      await _abrir(t, '/historico', letra: letra);
      final pilulas = t
          .widgetList<Container>(_naBarra(find.byType(Container)))
          .where((c) => (c.decoration as ShapeDecoration?)?.color != null);
      expect(pilulas, hasLength(1));
      expect(_naBarra(find.byIcon(Icons.receipt_long)), findsOneWidget);
      expect(_naBarra(find.byIcon(Icons.insights_outlined)), findsOneWidget);
      expect(_naBarra(find.byIcon(Icons.insights)), findsNothing);
    }
  });

  testWidgets('leitor de ecrã: ordem, botões, selecionado e 48 px', (t) async {
    final semantica = t.ensureSemantics();
    await _abrir(t, '/lista');
    final nos = t.semantics.simulatedAccessibilityTraversal().toList();
    final nomes = [for (final n in nos) n.label.isEmpty ? n.tooltip : n.label];
    expect(nomes.sublist(nomes.length - 5), [
      'Painel',
      'Lista',
      'Adicionar talão ou preço',
      'Histórico',
      'Artigos',
    ]);
    for (final d in destinosBarraInferior) {
      final f = _naBarra(find.bySemanticsLabel(d.rotuloCurto));
      expect(
        t.getSemantics(f),
        isSemantics(
          isButton: true,
          isSelected: d.caminho == '/lista',
          hasTapAction: true,
        ),
      );
      expect(t.getSize(f).width, greaterThanOrEqualTo(48));
      expect(t.getSize(f).height, greaterThanOrEqualTo(48));
    }
    semantica.dispose();
  });

  group('"+"', () {
    const noAndroid = [
      'Talão em PDF',
      'Fotografar talão',
      'Talão da galeria',
      'Outro ficheiro',
      'Preço visto na loja',
    ];
    const foraDoAndroid = [
      'Talão em PDF',
      'Outro ficheiro',
      'Preço visto na loja',
    ];
    for (final (plataforma, opcoes) in [
      (TargetPlatform.android, noAndroid),
      (TargetPlatform.windows, foraDoAndroid),
    ]) {
      testWidgets('${plataforma.name}: todas as opções, pela ordem', (t) async {
        debugDefaultTargetPlatformOverride = plataforma;
        try {
          await _abrir(t, '/artigos');
          await t.tap(find.byType(BotaoMais));
          await t.pumpAndSettle();
          final textos = t.widgetList<Text>(
            find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byType(Text),
            ),
          );
          expect([for (final x in textos) x.data], opcoes);
        } finally {
          debugDefaultTargetPlatformOverride = null;
        }
      });
    }

    testWidgets('folga de 36 px só com o "+" à vista', (t) async {
      await _abrir(t, '/lista');
      expect(find.byType(BotaoMais), findsOneWidget);
      expect(_folga, 36);

      for (final caminho in ['/comparar', '/importar', '/definicoes']) {
        await _abrir(t, caminho);
        expect(find.byType(BotaoMais), findsNothing, reason: caminho);
        expect(_folga, 0, reason: caminho);
      }

      await _abrir(t, '/lista', tamanho: const Size(800, 800));
      expect(find.byType(BotaoMais), findsNothing);
      expect(_folga, 0);
    });

    testWidgets('com o teclado aberto sai, sem deixar folga, e volta', (
      t,
    ) async {
      await _abrir(t, '/lista');
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      expect(find.byType(BotaoMais), findsNothing);
      expect(_folga, 0);

      t.view.viewInsets = FakeViewPadding.zero;
      await t.pumpAndSettle();
      expect(find.byType(BotaoMais), findsOneWidget);
      expect(_folga, 36);
    });
  });

  group('ecrãs sem barra: voltar sempre à vista', () {
    for (final caminho in ['/comparar', '/importar', '/definicoes']) {
      for (final altura in [800.0, 360.0]) {
        testWidgets('$caminho, $altura px de altura, depois de rolar', (
          t,
        ) async {
          await _abrir(t, caminho, tamanho: Size(360, altura));
          await t.drag(find.text('linha 1'), const Offset(0, -600));
          await t.pumpAndSettle();
          expect(find.text('linha 0').hitTestable(), findsNothing);

          final painel = find.byTooltip('Painel e estatísticas').hitTestable();
          expect(painel, findsOneWidget);
          await t.tap(painel);
          await t.pumpAndSettle();
          expect(find.byType(BarraInferior), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }
    }

    testWidgets('Comparar: a pesquisa mantém o foco e o texto ao abrir o '
        'teclado', (t) async {
      await _abrir(t, '/comparar', tamanho: const Size(360, 640));
      await t.enterText(find.byType(TextField), 'leite');
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      final campo = t.widget<EditableText>(find.byType(EditableText));
      expect(campo.focusNode.hasFocus, isTrue);
      expect(campo.controller.text, 'leite');
      expect(
        find.byTooltip('Painel e estatísticas').hitTestable(),
        findsOneWidget,
      );
    });
  });

  group('EntalheBarra', () {
    const forma = EntalheBarra(canto: 18);
    const barra = Rect.fromLTWH(0, 0, 360, 72);
    final mais = Rect.fromCircle(center: const Offset(180, 0), radius: 34);

    test('sem bicos: a direção do contorno nunca salta', () {
      final linha = forma.getOuterPath(barra, mais).computeMetrics().single;
      double? anterior;
      var maior = 0.0;
      for (var d = 0.0; d < linha.length; d += 0.5) {
        final ponto = linha.getTangentForOffset(d)!;
        // Só o topo e o entalhe: os cantos de baixo são retos.
        if (ponto.position.dy > 40) {
          anterior = null;
          continue;
        }
        final angulo = ponto.vector.direction;
        if (anterior case final a?) {
          final salto = (angulo - a).abs();
          maior = max(maior, min(salto, 2 * pi - salto));
        }
        anterior = angulo;
      }
      expect(maior * 180 / pi, lessThan(6));
    });

    test('deixa o "+" de fora e arredonda os cantos', () {
      final f = forma.getOuterPath(barra, mais);
      expect(f.contains(const Offset(180, 30)), isFalse);
      expect(f.contains(const Offset(180, 38)), isTrue);
      expect(f.contains(const Offset(2, 2)), isFalse);
      expect(f.contains(const Offset(358, 2)), isFalse);
    });

    test('sem "+" é uma barra inteira com os cantos redondos', () {
      final f = forma.getOuterPath(barra, null);
      expect(f.contains(const Offset(180, 1)), isTrue);
      expect(f.contains(const Offset(2, 2)), isFalse);
    });
  });
}
