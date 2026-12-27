import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/features/shell/barra_inferior.dart';
import 'package:cabaz_mensal/features/shell/entalhe_barra.dart';
import 'package:cabaz_mensal/features/shell/filtro_pilula.dart';
import 'package:cabaz_mensal/features/shell/menu_lateral.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

Widget _app(
  String inicial, {
  Widget? acaoMenu,
  Brightness brilho = Brightness.light,
}) {
  final router = GoRouter(
    initialLocation: inicial,
    routes: [
      ShellRoute(
        builder: (_, estado, filho) => AppShell(
          localizacao: estado.matchedLocation,
          acaoMenu: acaoMenu,
          child: filho,
        ),
        routes: [
          for (final d in destinos)
            GoRoute(
              path: d.caminho,
              builder: (_, estado) => Pagina(
                titulo: d.rotuloCurto,
                corpo: Text(
                  'pagina ${d.caminho}'
                  '${estado.uri.hasQuery ? '?${estado.uri.query}' : ''}',
                ),
              ),
            ),
        ],
      ),
    ],
  );
  return MaterialApp.router(
    theme: construirTema(brilho, fontesGoogle: false),
    routerConfig: router,
  );
}

Future<void> _tamanho(WidgetTester tester, double largura) async {
  tester.view.physicalSize = Size(largura, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('recuar do Android', () {
    /// O último aviso do Flutter ao Android: true = o recuar é da app, false =
    /// o sistema trata dele (fecha a app).
    List<bool> avisos(WidgetTester tester) {
      final lista = <bool>[];
      // Só avisa com a app em primeiro plano.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final canais = tester.binding.defaultBinaryMessenger;
      canais.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'SystemNavigator.setFrameworkHandlesBack') {
          lista.add(c.arguments as bool);
        }
        return null;
      });
      addTearDown(
        () => canais.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      return lista;
    }

    for (final d in destinos.skip(1)) {
      testWidgets('${d.caminho}: vai para o Painel; aí, sai da app', (
        tester,
      ) async {
        await _tamanho(tester, 400);
        final daApp = avisos(tester);
        await tester.pumpWidget(_app(d.caminho));
        await tester.pumpAndSettle();
        expect(daApp.last, isTrue);

        expect(await tester.binding.handlePopRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(find.text('pagina /painel'), findsOneWidget);
        expect(daApp.last, isFalse);
        expect(await tester.binding.handlePopRoute(), isFalse);
      }, variant: TargetPlatformVariant.only(TargetPlatform.android));
    }

    testWidgets('no Painel não é intercetado, também depois de voltar pelo '
        'menu', (tester) async {
      await _tamanho(tester, 400);
      await tester.pumpWidget(_app('/painel'));
      await tester.pumpAndSettle();
      expect(await tester.binding.handlePopRoute(), isFalse);
      await tester.pumpAndSettle();
      expect(find.text('pagina /painel'), findsOneWidget);
    });

    testWidgets('ecrã largo: também vai para o Painel', (tester) async {
      await _tamanho(tester, 1200);
      await tester.pumpWidget(_app('/comparar'));
      await tester.pumpAndSettle();
      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('pagina /painel'), findsOneWidget);
    });

    for (final caminho in ['/painel', '/lista', '/comparar']) {
      testWidgets('$caminho com o menu aberto: só fecha o menu', (
        tester,
      ) async {
        await _tamanho(tester, 400);
        await tester.pumpWidget(_app(caminho));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Menu'));
        await tester.pumpAndSettle();
        expect(find.byType(NavigationDrawer), findsOneWidget);

        expect(await tester.binding.handlePopRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(find.byType(NavigationDrawer), findsNothing);
        expect(find.text('pagina $caminho'), findsOneWidget);
      });
    }

    testWidgets('com a folha do "+" aberta: só fecha a folha', (tester) async {
      await _tamanho(tester, 400);
      await tester.pumpWidget(_app('/lista'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BotaoMais));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);

      expect(await tester.binding.handlePopRoute(), isTrue);
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      expect(find.text('pagina /lista'), findsOneWidget);
    });

    testWidgets('com um diálogo ou uma página por cima: só fecha isso', (
      tester,
    ) async {
      await _tamanho(tester, 400);
      await tester.pumpWidget(_app('/comparar'));
      await tester.pumpAndSettle();
      final contexto = tester.element(find.text('pagina /comparar'));
      for (final abrir in <void Function()>[
        () => showDialog<void>(
          context: contexto,
          builder: (_) => const AlertDialog(title: Text('por cima')),
        ),
        () => Navigator.of(contexto).push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('por cima')),
          ),
        ),
      ]) {
        abrir();
        await tester.pumpAndSettle();
        expect(find.text('por cima'), findsOneWidget);
        expect(await tester.binding.handlePopRoute(), isTrue);
        await tester.pumpAndSettle();
        expect(find.text('por cima'), findsNothing);
        expect(find.text('pagina /comparar'), findsOneWidget);
      }
    });
  });

  // O que o Flutter manda mesmo ao Android, escolhido pelo que está por trás
  // do centro da barra de estado e da faixa dos botões.
  group('faixa dos botões do Android', () {
    Future<void> abrir(
      WidgetTester tester,
      String caminho,
      Brightness brilho, {
      double largura = 400,
    }) async {
      await _tamanho(tester, largura);
      tester.view.padding = const FakeViewPadding(top: 24, bottom: 48);
      tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 48);
      await tester.pumpWidget(_app(caminho, brilho: brilho));
      await tester.pumpAndSettle();
    }

    void confirmar(Brightness icones, {String? onde}) {
      final e = SystemChrome.latestStyle!;
      expect(e.systemNavigationBarIconBrightness, icones, reason: onde);
      expect(e.systemNavigationBarColor, Colors.transparent, reason: onde);
      expect(e.systemNavigationBarContrastEnforced, isFalse, reason: onde);
      expect(e.statusBarIconBrightness, Brightness.light, reason: onde);
    }

    final android = TargetPlatformVariant.only(TargetPlatform.android);

    for (final brilho in Brightness.values) {
      // Sobre areia ou creme, ícones escuros; no tema escuro, claros.
      final sobreFundo = brilho == Brightness.light
          ? Brightness.dark
          : Brightness.light;

      testWidgets('${brilho.name}: por ecrã, com e sem barra azul', (
        tester,
      ) async {
        for (final d in destinos) {
          await abrir(tester, d.caminho, brilho);
          confirmar(
            d.naBarraInferior ? Brightness.light : sobreFundo,
            onde: d.caminho,
          );
        }
        await abrir(tester, '/painel', brilho, largura: 1200);
        confirmar(sobreFundo, onde: 'ecrã largo');
      }, variant: android);

      testWidgets('${brilho.name}: menu lateral sobre a barra azul', (
        tester,
      ) async {
        await abrir(tester, '/painel', brilho);
        await tester.tap(find.byTooltip('Menu'));
        await tester.pumpAndSettle();
        confirmar(sobreFundo);
        expect(tester.getRect(find.byType(Drawer)).bottom, 900);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        confirmar(Brightness.light);
      }, variant: android);

      testWidgets('${brilho.name}: folha e diálogo sobre a barra azul', (
        tester,
      ) async {
        await abrir(tester, '/painel', brilho);
        await tester.tap(find.byType(BotaoMais));
        await tester.pumpAndSettle();
        confirmar(sobreFundo, onde: 'folha');
        expect(tester.getRect(find.byType(BottomSheet)).bottom, 900);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        confirmar(Brightness.light, onde: 'folha fechada');

        // O diálogo só escurece a barra azul, que continua por trás.
        showDialog<void>(
          context: tester.element(find.text('pagina /painel')),
          builder: (_) => const AlertDialog(title: Text('por cima')),
        );
        await tester.pumpAndSettle();
        confirmar(Brightness.light, onde: 'diálogo');
      }, variant: android);
    }
  });

  group('voltar ao Painel nas páginas sem barra', () {
    final painel = find.byTooltip('Painel e estatísticas');

    for (final caminho in ['/comparar', '/importar', '/definicoes']) {
      testWidgets('telemóvel, $caminho: botão no cabeçalho vai ao Painel', (
        tester,
      ) async {
        await _tamanho(tester, 400);
        await tester.pumpWidget(_app(caminho));
        await tester.pumpAndSettle();
        expect(find.byType(BarraInferior), findsNothing);
        await tester.tap(painel);
        await tester.pumpAndSettle();
        expect(find.text('pagina /painel'), findsOneWidget);
      });
    }

    testWidgets('com barra ou em ecrã largo não aparece', (tester) async {
      await _tamanho(tester, 400);
      await tester.pumpWidget(_app('/lista'));
      await tester.pumpAndSettle();
      expect(painel, findsNothing);

      await _tamanho(tester, 1200);
      await tester.pumpWidget(_app('/importar'));
      await tester.pumpAndSettle();
      expect(painel, findsNothing);
    });
  });

  group('"+" da barra e "Importar talão" do menu fixo', () {
    final botao = find.byType(BotaoMais);

    Future<void> abrirFolha(WidgetTester tester) async {
      await tester.tap(botao);
      await tester.pumpAndSettle();
    }

    testWidgets('telemóvel: ao centro nos quatro ecrãs com barra, metade por '
        'cima dela; os ecrãs não têm outro botão', (tester) async {
      await _tamanho(tester, 400);
      for (final d in destinosBarraInferior) {
        await tester.pumpWidget(_app(d.caminho));
        await tester.pumpAndSettle();
        expect(find.byType(FloatingActionButton), findsOneWidget);
        final r = tester.getRect(botao);
        final barra = tester.getRect(find.byType(BarraInferior));
        expect(r.center.dx, 200, reason: d.caminho);
        expect(r.center.dy, closeTo(barra.top, 0.5), reason: d.caminho);
        expect(r.size, const Size.square(56));
      }
    });

    testWidgets('telemóvel: abre os atalhos', (tester) async {
      await _tamanho(tester, 400);
      await tester.pumpWidget(_app('/painel'));
      await tester.pumpAndSettle();

      await abrirFolha(tester);
      expect(find.text('Talão em PDF'), findsOneWidget);
      expect(find.text('Fotografar talão'), findsOneWidget);
      expect(find.text('Talão da galeria'), findsOneWidget);
      expect(find.text('Outro ficheiro'), findsOneWidget);

      await tester.tap(find.text('Talão em PDF'));
      await tester.pumpAndSettle();
      expect(find.text('pagina /importar?tipo=taloes'), findsOneWidget);
    });

    testWidgets('cada atalho vai para o seu tipo', (tester) async {
      await _tamanho(tester, 400);
      for (final (rotulo, destino) in [
        ('Fotografar talão', 'pagina /importar?tipo=camera'),
        ('Talão da galeria', 'pagina /importar?tipo=galeria'),
        ('Outro ficheiro', 'pagina /importar'),
      ]) {
        await tester.pumpWidget(_app('/painel'));
        await tester.pumpAndSettle();
        await abrirFolha(tester);
        await tester.tap(find.text(rotulo));
        await tester.pumpAndSettle();
        expect(find.text(destino), findsOneWidget, reason: rotulo);
      }
    });

    testWidgets('fora do Android: sem atalhos de fotografia', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await _tamanho(tester, 400);
        await tester.pumpWidget(_app('/historico'));
        await tester.pumpAndSettle();
        await abrirFolha(tester);
        expect(find.text('Talão em PDF'), findsOneWidget);
        expect(find.text('Fotografar talão'), findsNothing);
        expect(find.text('Talão da galeria'), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('ecrã largo: só no topo do menu, sem botão flutuante', (
      tester,
    ) async {
      await _tamanho(tester, 1200);
      await tester.pumpWidget(_app('/painel'));
      await tester.pumpAndSettle();
      expect(find.byType(BarraInferior), findsNothing);
      expect(botao, findsNothing);
      await tester.tap(find.text('Importar talão'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Talão em PDF'));
      await tester.pumpAndSettle();
      expect(find.text('pagina /importar?tipo=taloes'), findsOneWidget);
    });

    testWidgets('telemóvel: o "+" central voltou à barra (0029) e o texto '
        '"Importar talão" saiu dos ecrãs', (tester) async {
      await _tamanho(tester, 400);
      await tester.pumpWidget(_app('/lista'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Adicionar talão ou preço'), findsOneWidget);
      expect(find.text('Importar talão'), findsNothing);
    });

    testWidgets('telemóvel: os 4 nomes da barra ficam numa só linha', (
      tester,
    ) async {
      // Na fonte de teste cada letra tem a largura do tamanho: 560 px dão
      // para "Histórico" nas 4 posições, com o espaço do "+".
      await _tamanho(tester, 560);
      await tester.pumpWidget(_app('/lista'));
      await tester.pumpAndSettle();
      final alturas = {
        for (final d in destinosBarraInferior)
          tester
              .getSize(
                find.descendant(
                  of: find.byType(BarraInferior),
                  matching: find.text(d.rotuloCurto),
                ),
              )
              .height,
      };
      expect(alturas, hasLength(1), reason: 'alturas: $alturas');
    });

    testWidgets('telemóvel: os destinos da direita da barra navegam', (
      tester,
    ) async {
      await _tamanho(tester, 400);
      await tester.pumpWidget(_app('/lista'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Histórico'));
      await tester.pumpAndSettle();
      expect(find.text('pagina /historico'), findsOneWidget);
      await tester.tap(find.byTooltip('Painel'));
      await tester.pumpAndSettle();
      expect(find.text('pagina /painel'), findsOneWidget);
    });
  });

  testWidgets('telemóvel (< 800 px): barra inferior com 4 e ☰ com 7', (
    tester,
  ) async {
    await _tamanho(tester, 400);
    await tester.pumpWidget(_app('/lista'));
    await tester.pumpAndSettle();

    expect(find.byType(BarraInferior), findsOneWidget);
    for (final d in destinosBarraInferior) {
      expect(find.byTooltip(d.rotuloCurto), findsOneWidget);
    }
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(NavigationDrawer), findsNothing, reason: 'fechado');

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.byType(ItemMenu), findsNWidgets(7));

    await tester.tap(find.text('Importar e exportar'));
    await tester.pumpAndSettle();
    expect(find.text('pagina /importar'), findsOneWidget);
    expect(find.byType(BarraInferior), findsNothing);
  });

  testWidgets('telemóvel: a barra inferior navega', (tester) async {
    await _tamanho(tester, 400);
    await tester.pumpWidget(_app('/lista'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Artigos'));
    await tester.pumpAndSettle();
    expect(find.text('pagina /artigos'), findsOneWidget);
  });

  testWidgets('ecrã largo (≥ 800 px): menu fixo, sem barra nem ☰', (
    tester,
  ) async {
    await _tamanho(tester, 1200);
    await tester.pumpWidget(_app('/artigos'));
    await tester.pumpAndSettle();

    expect(find.byType(BarraInferior), findsNothing);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byIcon(Icons.menu), findsNothing);
    expect(find.byType(ItemMenu), findsNWidgets(7));

    await tester.tap(find.text('Definições'));
    await tester.pumpAndSettle();
    expect(find.text('pagina /definicoes'), findsOneWidget);
  });

  testWidgets('telemóvel deitado com a barra do sistema à direita: menu sem '
      'transbordos', (tester) async {
    tester.view.physicalSize = const Size(820, 360);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(right: 48);
    tester.view.viewPadding = const FakeViewPadding(right: 48);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app('/lista'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final escala in [1.0, 1.3, 1.5, 2.0]) {
    testWidgets(
      'telemóvel deitado (820×360, recorte à esquerda, letra ×$escala): '
      'menu sem transbordos',
      (tester) async {
        tester.view.physicalSize = const Size(820, 360);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = escala;
        // Telemóvel deitado: o recorte da câmara fica de um dos lados.
        tester.view.padding = const FakeViewPadding(left: 45);
        tester.view.viewPadding = const FakeViewPadding(left: 45);
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          _app(
            '/lista',
            acaoMenu: const IconButton(
              onPressed: null,
              icon: Icon(Icons.dark_mode),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  test('Painel e estatísticas é o primeiro destino', () {
    expect(destinos.first.caminho, '/painel');
    expect(destinosBarraInferior.first.caminho, '/painel');
  });

  testWidgets('o corte é exatamente nos 800 px', (tester) async {
    await _tamanho(tester, 799);
    await tester.pumpWidget(_app('/lista'));
    await tester.pumpAndSettle();
    expect(find.byType(BarraInferior), findsOneWidget);

    await _tamanho(tester, 800);
    await tester.pumpAndSettle();
    expect(find.byType(BarraInferior), findsNothing);
  });

  for (final brilho in Brightness.values) {
    testWidgets('cabeçalho em gradiente do CoresCabaz (${brilho.name})', (
      tester,
    ) async {
      await _tamanho(tester, 400);
      await tester.pumpWidget(_app('/lista', brilho: brilho));
      await tester.pumpAndSettle();
      final cores = brilho == Brightness.light
          ? CoresCabaz.claro
          : CoresCabaz.escuro;

      final caixa = tester.widget<DecoratedBox>(
        find.descendant(
          of: find.byType(CabecalhoPagina),
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).gradient is LinearGradient,
          ),
        ),
      );
      final gradiente =
          (caixa.decoration as BoxDecoration).gradient! as LinearGradient;
      // O gradiente tem de ocupar o cabeçalho todo (na T2 um DecoratedBox
      // sem filho ficou com altura 0 dentro do AppBar).
      expect(
        tester.getSize(find.byWidget(caixa)),
        tester.getSize(find.byType(CabecalhoPagina)),
      );
      expect(tester.getSize(find.byWidget(caixa)).height, greaterThan(56));
      expect(gradiente.colors, [cores.gradienteInicio, cores.gradienteFim]);

      final titulo = tester.widget<Text>(
        find.descendant(
          of: find.byType(CabecalhoPagina),
          matching: find.text('Lista'),
        ),
      );
      expect(titulo.style?.color, cores.sobreGradiente);

      expect(
        tester.getSize(find.widgetWithIcon(IconButton, Icons.menu)).width,
        greaterThanOrEqualTo(48),
      );
    });
  }

  testWidgets('gaveta: separador antes de Importar e os 7 navegam', (
    tester,
  ) async {
    await _tamanho(tester, 400);
    await tester.pumpWidget(_app('/lista'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    final separador = find.descendant(
      of: find.byType(NavigationDrawer),
      matching: find.byType(Divider),
    );
    expect(separador, findsOneWidget);
    final y = tester.getCenter(separador).dy;
    // O separador fica imediatamente antes de "Importar e exportar".
    final iImportar = destinos.indexWhere((d) => d.caminho == '/importar');
    expect(
      y,
      greaterThan(
        tester.getCenter(find.text(destinos[iImportar - 1].rotulo)).dy,
      ),
    );
    expect(
      y,
      lessThan(tester.getCenter(find.text(destinos[iImportar].rotulo)).dy),
    );

    for (final d in destinos.reversed) {
      if (find.byType(NavigationDrawer).evaluate().isEmpty) {
        await tester.tap(find.byIcon(Icons.menu));
        await tester.pumpAndSettle();
      }
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationDrawer),
          matching: find.text(d.rotulo),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('pagina ${d.caminho}'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      final ativos = [
        for (final item in tester.widgetList<ItemMenu>(find.byType(ItemMenu)))
          if (item.ativo) item.rotulo,
      ];
      expect(ativos, [d.rotulo], reason: d.caminho);
    }
  });

  testWidgets('gaveta: cabeçalho em gradiente cobre a margem de cima', (
    tester,
  ) async {
    await _tamanho(tester, 400);
    tester.view.padding = const FakeViewPadding(top: 24);
    await tester.pumpWidget(_app('/lista'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    final cabecalho = find.descendant(
      of: find.byType(NavigationDrawer),
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).gradient is LinearGradient,
      ),
    );
    expect(cabecalho, findsOneWidget);
    expect(tester.getTopLeft(cabecalho).dy, 0);
    expect(
      tester.getTopLeft(find.text('Cabaz Mensal')).dy,
      greaterThanOrEqualTo(24),
    );
  });

  testWidgets('barra inferior com a cor e a forma da decisão 0029', (
    tester,
  ) async {
    await _tamanho(tester, 400);
    await tester.pumpWidget(_app('/lista'));
    await tester.pumpAndSettle();

    final barra = tester.widget<BottomAppBar>(find.byType(BottomAppBar));
    expect(barra.color, CoresCabaz.claro.barraInferior);
    expect(barra.shape, isA<EntalheBarra>());
  });

  group('Pagina com filtros no cabeçalho', () {
    Future<void> abrir(
      WidgetTester t,
      Size tamanho, {
      List<Widget> filtros = const [],
      Widget? pesquisa,
      double letra = 1,
      double margemCima = 0,
      bool encolhe = false,
      Widget? botao,
      String titulo = 'Histórico',
      List<Widget> acoes = const [],
      bool menu = false,
      bool painel = false,
    }) async {
      t.view.physicalSize = tamanho;
      t.view.devicePixelRatio = 1;
      t.view.padding = FakeViewPadding(top: margemCima);
      t.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(
        MaterialApp(
          theme: construirTema(Brightness.light, fontesGoogle: false),
          // [menu] e [painel]: os botões que a AppShell dá em ecrã estreito.
          builder: (_, filho) => ShellScope(
            abrirMenu: menu ? () {} : null,
            irPainel: painel ? () {} : null,
            child: filho!,
          ),
          home: Pagina(
            titulo: titulo,
            acoes: acoes,
            filtros: filtros,
            pesquisa: pesquisa,
            encolheAoRolar: encolhe,
            botao: botao,
            corpo: ListView(
              children: [
                for (var i = 0; i < 40; i++)
                  SizedBox(height: 48, child: Text('linha $i')),
              ],
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
    }

    final pilulas = [
      FiltroPilula<int>(
        rotulo: 'Período',
        icone: Icons.calendar_month,
        valor: 1,
        opcoes: const {1: 'Este mês', 2: 'Este ano'},
        aoMudar: (_) {},
      ),
      FiltroPilula<String?>(
        rotulo: 'Loja',
        icone: Icons.storefront,
        valor: null,
        opcoes: const {null: 'Todas as lojas', 'l1': 'Supermercado A'},
        aoMudar: (_) {},
      ),
    ];

    final acao = IconButton(onPressed: () {}, icon: const Icon(Icons.search));

    for (final titulo in ['Lista do mês', 'Histórico']) {
      for (final letra in [1.0, 1.3]) {
        testWidgets('$titulo, letra ×$letra: ☰ e título com o mesmo centro '
            'vertical', (t) async {
          await abrir(
            t,
            const Size(400, 800),
            titulo: titulo,
            acoes: [acao],
            menu: true,
            letra: letra,
          );
          final menu = t.getRect(find.widgetWithIcon(IconButton, Icons.menu));
          final texto = t.getRect(find.text(titulo));
          expect(texto.center.dy, closeTo(menu.center.dy, 1));
          expect(texto.left, greaterThanOrEqualTo(menu.right));
          expect(menu.width, greaterThanOrEqualTo(48));
          expect(menu.height, greaterThanOrEqualTo(48));
        });
      }
    }

    testWidgets('sem filtros nem herói o cabeçalho tem menos de 72 px mais a '
        'margem', (t) async {
      await abrir(
        t,
        const Size(400, 800),
        titulo: 'Definições',
        menu: true,
        painel: true,
        margemCima: 24,
      );
      expect(t.getSize(find.byType(CabecalhoPagina)).height, lessThan(72 + 24));
    });

    testWidgets('letra ×2 a 360 px: o título aparece inteiro, sem '
        'transbordos', (t) async {
      await abrir(
        t,
        const Size(360, 800),
        titulo: 'Importar e exportar',
        menu: true,
        painel: true,
        acoes: [acao],
        letra: 2,
      );
      final texto = t.widget<Text>(find.text('Importar e exportar'));
      expect(texto.maxLines, isNull);
      expect(texto.overflow, isNull);
      expect(t.takeException(), isNull);
    });

    testWidgets('ecrã largo: sem ☰, título e ações na mesma linha', (t) async {
      await abrir(t, const Size(1200, 800), acoes: [acao]);
      expect(find.byIcon(Icons.menu), findsNothing);
      expect(
        t.getCenter(find.text('Histórico')).dy,
        closeTo(t.getCenter(find.byIcon(Icons.search)).dy, 1),
      );
    });

    testWidgets('pílulas e pesquisa ficam dentro do cabeçalho', (t) async {
      await abrir(
        t,
        const Size(400, 800),
        filtros: pilulas,
        pesquisa: CampoPesquisa(dica: 'Pesquisar', aoEscrever: (_) {}),
      );
      for (final f in [
        find.text('Este mês'),
        find.text('Todas as lojas'),
        find.byType(CampoPesquisa),
      ]) {
        expect(
          find.descendant(of: find.byType(CabecalhoPagina), matching: f),
          findsOneWidget,
        );
      }
    });

    testWidgets('sem filtros o cabeçalho só tem o título', (t) async {
      await abrir(t, const Size(400, 800));
      expect(
        find.descendant(
          of: find.byType(CabecalhoPagina),
          matching: find.byType(Wrap),
        ),
        findsNothing,
      );
      expect(find.byType(CampoPesquisa), findsNothing);
    });

    testWidgets('o gradiente cobre a margem de cima do sistema', (t) async {
      await abrir(t, const Size(400, 800), margemCima: 24);
      expect(t.getTopLeft(find.byType(CabecalhoPagina)).dy, 0);
      expect(t.getTopLeft(find.text('Histórico')).dy, greaterThanOrEqualTo(24));
    });

    testWidgets('com altura: cabeçalho fixo enquanto a lista rola', (t) async {
      await abrir(t, const Size(400, 800), filtros: pilulas);
      await t.drag(find.text('linha 3'), const Offset(0, -400));
      await t.pumpAndSettle();
      expect(find.text('Este mês'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('lista comprida: o cabeçalho sai ao rolar para baixo e volta '
        'ao rolar para cima, sem chegar ao topo', (t) async {
      await abrir(t, const Size(400, 800), filtros: pilulas, encolhe: true);
      expect(find.text('Este mês'), findsOneWidget);
      await t.drag(find.text('linha 3'), const Offset(0, -600));
      await t.pumpAndSettle();
      expect(find.text('Este mês'), findsNothing);
      expect(find.text('linha 0'), findsNothing);

      await t.drag(find.text('linha 15'), const Offset(0, 150));
      await t.pumpAndSettle();
      expect(find.text('Este mês'), findsOneWidget);
      expect(find.text('linha 0'), findsNothing, reason: 'a lista não voltou');
      expect(t.takeException(), isNull);
    });

    for (final (caso, tamanho, encolhe) in [
      ('lista comprida', const Size(400, 800), true),
      ('pouca altura', const Size(820, 360), false),
    ]) {
      testWidgets('$caso: com o cabeçalho fora, as linhas ficam abaixo da '
          'barra de estado, sobre uma faixa azul', (t) async {
        await abrir(
          t,
          tamanho,
          filtros: pilulas,
          encolhe: encolhe,
          margemCima: 24,
        );
        await t.drag(find.text('linha 1'), const Offset(0, -600));
        await t.pumpAndSettle();
        expect(find.text('Este mês'), findsNothing);
        expect(
          t.getTopLeft(find.byType(NestedScrollView)).dy,
          greaterThanOrEqualTo(24),
        );
        final faixa = find.byWidgetPredicate(
          (w) => w is ColoredBox && w.color == CoresCabaz.claro.gradienteInicio,
        );
        expect(t.getRect(faixa), Rect.fromLTWH(0, 0, tamanho.width, 24));
      });
    }

    testWidgets('o botão flutuante esconde-se ao rolar para baixo e volta ao '
        'rolar para cima', (t) async {
      var tocado = 0;
      await abrir(
        t,
        const Size(400, 800),
        botao: FloatingActionButton.extended(
          onPressed: () => tocado++,
          label: const Text('Importar talão'),
        ),
      );
      IgnorePointer ignora() => t.widget<IgnorePointer>(
        find
            .ancestor(
              of: find.byType(FloatingActionButton),
              matching: find.byType(IgnorePointer),
            )
            .first,
      );
      expect(ignora().ignoring, isFalse);

      await t.drag(find.text('linha 3'), const Offset(0, -300));
      await t.pumpAndSettle();
      expect(ignora().ignoring, isTrue);

      await t.drag(find.text('linha 10'), const Offset(0, 100));
      await t.pumpAndSettle();
      expect(ignora().ignoring, isFalse);
      await t.tap(find.text('Importar talão'));
      expect(tocado, 1);
    });

    testWidgets('com pouca altura (deitado, teclado aberto): sem transbordos '
        'e o cabeçalho rola com a lista', (t) async {
      await abrir(t, const Size(475, 300), filtros: pilulas);
      expect(t.takeException(), isNull);
      await t.drag(find.text('linha 0'), const Offset(0, -600));
      await t.pumpAndSettle();
      expect(find.text('Este mês'), findsNothing);
      expect(find.textContaining('linha'), findsWidgets);
    });

    testWidgets('a pesquisa não perde o foco quando a altura baixa', (t) async {
      await abrir(
        t,
        const Size(400, 800),
        pesquisa: CampoPesquisa(dica: 'Pesquisar', aoEscrever: (_) {}),
      );
      await t.tap(find.byType(TextField));
      await t.enterText(find.byType(TextField), 'leite');
      await t.pump();
      // O teclado tira altura: o cabeçalho passa a rolar.
      t.view.physicalSize = const Size(400, 450);
      await t.pumpAndSettle();
      expect(find.byType(NestedScrollView), findsOneWidget);
      final campo = t.widget<EditableText>(find.byType(EditableText));
      expect(campo.focusNode.hasFocus, isTrue);
      expect(campo.controller.text, 'leite');
    });

    for (final largura in [360.0, 820.0]) {
      testWidgets('letra ×2 a $largura px: sem transbordos', (t) async {
        await abrir(
          t,
          Size(largura, 800),
          filtros: pilulas,
          pesquisa: CampoPesquisa(dica: 'Pesquisar', aoEscrever: (_) {}),
          letra: 2,
        );
        expect(t.takeException(), isNull);
      });
    }
  });
}
