import 'dart:async';
import 'dart:io';

import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/core/valor_destaque.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/orcamento.dart';
import 'package:cabaz_mensal/features/shell/faixa_sync.dart';
import 'package:cabaz_mensal/features/shell/menu_lateral.dart';
import 'package:cabaz_mensal/features/shell/resumo_menu.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'palavras.dart';

// Fase 33, P2C: menu lateral e títulos com letra grande. Valores fictícios.

final _hoje = DateTime.now();
final _mes = DateTime(_hoje.year, _hoje.month);

ResultadoPainel _gasto(int cent) => ResultadoPainel(
  DadosPainel(
    totalCent: cent,
    nCompras: 1,
    poupancaCent: 0,
    porMes: const [],
    porLoja: const [],
    porCategoria: const [],
    artigos: const [],
  ),
);

Future<void> _abrir(
  WidgetTester t, {
  Size tamanho = const Size(360, 800),
  double letra = 1,
  String caminho = '/lista',
  Future<ResultadoPainel> Function()? painel,
  int? orcamento,
  Stream<EstadoSync>? sync,
  Brightness brilho = Brightness.light,
}) async {
  t.view.physicalSize = tamanho;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  await t.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        painelProvider.overrideWith(
          (_, _) => painel?.call() ?? Future.value(_gasto(10000)),
        ),
        orcamentosProvider.overrideWith(
          (_) => Stream.value([
            if (orcamento != null)
              Orcamento(id: 'o', mes: _mes, valorCent: orcamento),
          ]),
        ),
        estadoSyncProvider.overrideWith(
          (_) => sync ?? Stream.value(const EstadoSync()),
        ),
        pendentesProvider.overrideWith((_) => Stream.value(const [])),
      ],
      child: MaterialApp(
        theme: construirTema(brilho, fontesGoogle: false),
        home: AppShell(
          localizacao: caminho,
          acaoMenu: const IconButton(
            onPressed: null,
            icon: Icon(Icons.dark_mode),
          ),
          resumoMenu: const ResumoMenu(),
          estadoMenu: const EstadoMenu(),
          child: const Pagina(titulo: 'Lista do mês', corpo: SizedBox()),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  if (tamanho.width < larguraEcraLargo) {
    await t.tap(find.byTooltip('Menu'));
    await t.pumpAndSettle();
  }
}

final _menu = find.byType(NavigationDrawer);
Finder _noMenu(Finder f) => find.descendant(of: _menu, matching: f);

/// Percorre o menu até ao fim: a lista só constrói o que está à vista.
Future<void> _verTudo(WidgetTester t, void Function() ver) async {
  for (var i = 0; i < 12; i++) {
    ver();
    await t.drag(_noMenu(find.byType(ListView)), const Offset(0, -150));
    await t.pumpAndSettle();
  }
  ver();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_PT');
    // Tipo de letra da app, com o nome do que os testes usam por omissão.
    final letra = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
    await (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(letra)))).load();
  });

  for (final largura in [360.0, 1000.0]) {
    testWidgets('$largura px: grupos e destinos pela ordem; o ativo é '
        'selecionado', (t) async {
      final semantica = t.ensureSemantics();
      await _abrir(t, tamanho: Size(largura, 900));
      const ordem = [
        'Compras',
        'Painel e estatísticas',
        'Lista do mês',
        'Histórico',
        'Preços e artigos',
        'Artigos e lojas',
        'Comparar preços',
        'Dados e app',
        'Importar e exportar',
        'Definições',
        'Tudo enviado',
      ];
      double? anterior;
      for (final nome in ordem) {
        final y = t.getCenter(_noMenu(find.text(nome))).dy;
        if (anterior != null) expect(y, greaterThan(anterior), reason: nome);
        anterior = y;
      }
      for (final titulo in ['Compras', 'Preços e artigos', 'Dados e app']) {
        expect(
          t.getSemantics(_noMenu(find.text(titulo))),
          isSemantics(isHeader: true),
        );
      }
      for (final d in destinos) {
        final item = find.ancestor(
          of: _noMenu(find.text(d.rotulo)),
          matching: find.byType(ItemMenu),
        );
        expect(
          t.getSemantics(_noMenu(find.text(d.rotulo))),
          isSemantics(
            label: d.rotulo,
            isButton: true,
            isSelected: d.caminho == '/lista',
            hasTapAction: true,
          ),
        );
        expect(t.getSize(item).height, 52);
      }
      semantica.dispose();
    });
  }

  testWidgets('ecrã estreito: resumo e sem "Importar talão"; ecrã largo: o '
      'contrário', (t) async {
    await _abrir(t);
    expect(find.byType(ValorDestaque), findsOneWidget);
    expect(_noMenu(find.text('Importar talão')), findsNothing);

    await _abrir(t, tamanho: const Size(1000, 900));
    expect(find.byType(ValorDestaque), findsNothing);
    expect(_noMenu(find.text('Importar talão')), findsOneWidget);
  });

  group('resumo do mês', () {
    final barra = _noMenu(find.byType(LinearProgressIndicator));

    testWidgets('com orçamento', (t) async {
      final semantica = t.ensureSemantics();
      await _abrir(t, orcamento: 40000);
      expect(find.textContaining('Gasto em '), findsOneWidget);
      expect(find.bySemanticsLabel(formatarCent(10000)), findsOneWidget);
      expect(find.text('de ${formatarCent(40000)}'), findsOneWidget);
      final b = t.widget<LinearProgressIndicator>(barra);
      expect(b.value, 0.25);
      expect(b.color, CoresCabaz.claro.anelOk);
      semantica.dispose();
    });

    testWidgets('ultrapassado: em texto e com a barra cheia', (t) async {
      await _abrir(t, orcamento: 8000);
      expect(
        find.text('de ${formatarCent(8000)} · passou ${formatarCent(2000)}'),
        findsOneWidget,
      );
      final b = t.widget<LinearProgressIndicator>(barra);
      expect(b.value, 1);
      expect(b.color, CoresCabaz.claro.anelPassou);
    });

    testWidgets('sem orçamento: só o total', (t) async {
      await _abrir(t);
      expect(find.byType(ValorDestaque), findsOneWidget);
      expect(barra, findsNothing);
    });

    testWidgets('a carregar ou com erro: não ocupa espaço', (t) async {
      for (final painel in [
        () => Completer<ResultadoPainel>().future,
        () => Future<ResultadoPainel>.error('Sem rede'),
      ]) {
        await t.pumpWidget(const SizedBox());
        await _abrir(t, painel: painel);
        expect(t.getSize(find.byType(ResumoMenu)).height, 0);
        expect(t.takeException(), isNull);
      }
    });
  });

  group('estado da sincronização', () {
    for (final (estado, texto) in [
      (const EstadoSync(), 'Tudo enviado'),
      (const EstadoSync(pendentes: 2), 'A sincronizar…'),
      (const EstadoSync(online: false), 'Sem rede'),
      (
        const EstadoSync(online: false, pendentes: 1),
        'Sem rede · 1 alteração por enviar',
      ),
      (const EstadoSync(comErro: 2), '2 alterações com erro'),
    ]) {
      testWidgets('$texto: abre a lista do que falta enviar', (t) async {
        await _abrir(t, sync: Stream.value(estado));
        final linha = _noMenu(find.text(texto));
        await t.tap(linha);
        await t.pumpAndSettle();
        expect(find.byType(DialogoPendentes), findsOneWidget);
      });
    }

    testWidgets('sem valor ainda: não aparece', (t) async {
      await _abrir(t, sync: const Stream.empty());
      expect(t.getSize(find.byType(EstadoMenu)).height, 0);
    });
  });

  for (final tamanho in const [
    Size(360, 800),
    Size(1000, 800),
    Size(640, 360),
  ]) {
    testWidgets('letra ×2 a ${tamanho.width}×${tamanho.height}: nenhum nome '
        'cortado nem partido', (t) async {
      await _abrir(t, tamanho: tamanho, letra: 2, orcamento: 8000);
      final vistos = <String>{};
      await _verTudo(t, () {
        for (final e in _noMenu(find.byType(Text)).evaluate()) {
          final w = e.widget as Text;
          vistos.add(w.data ?? w.textSpan!.toPlainText());
          expect(w.maxLines, isNull, reason: w.data);
          expect(w.overflow, isNull, reason: w.data);
          expect(
            palavrasPartidas(t, find.byWidget(w)),
            isEmpty,
            reason: w.data,
          );
        }
      });
      expect(vistos, containsAll([for (final d in destinos) d.rotulo]));
      if (tamanho.width < larguraEcraLargo) {
        expect(vistos, contains(formatarCent(10000)));
      }
      expect(vistos, contains('Tudo enviado'));
      expect(t.takeException(), isNull);
    });
  }

  group('títulos dos ecrãs a 360 px', () {
    // Título de cada ecrã, nº de ações e se tem o botão do Painel.
    const ecras = [
      ('Painel', 0, false),
      ('Lista do mês', 3, false),
      ('Histórico', 1, false),
      ('Artigos e lojas', 0, false),
      ('Comparar preços', 0, true),
      ('Importar e exportar', 0, true),
      ('Definições', 0, true),
    ];
    for (final letra in [1.0, 1.25, 1.3, 1.5, 2.0]) {
      testWidgets('letra ×$letra: nenhuma palavra partida', (t) async {
        t.view.physicalSize = const Size(360, 800);
        t.view.devicePixelRatio = 1;
        t.platformDispatcher.textScaleFactorTestValue = letra;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        for (final (titulo, acoes, painel) in ecras) {
          await t.pumpWidget(
            MaterialApp(
              theme: construirTema(Brightness.light, fontesGoogle: false),
              home: ShellScope(
                abrirMenu: () {},
                irPainel: painel ? () {} : null,
                child: Pagina(
                  titulo: titulo,
                  acoes: [
                    for (var i = 0; i < acoes; i++)
                      IconButton(onPressed: () {}, icon: const Icon(Icons.add)),
                  ],
                  corpo: const SizedBox(),
                ),
              ),
            ),
          );
          final texto = find.text(titulo);
          expect(palavrasPartidas(t, texto), isEmpty, reason: titulo);
          // Até 130 %, o título continua ao lado dos botões.
          if (letra <= 1.3) {
            expect(
              t.getTopLeft(texto).dx,
              greaterThan(t.getTopRight(find.byTooltip('Menu')).dx),
              reason: titulo,
            );
          }
          expect(t.takeException(), isNull, reason: titulo);
        }
      });
    }

    testWidgets('"Comparar preços" a ×2 fica por baixo dos botões', (t) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpWidget(
        MaterialApp(
          theme: construirTema(Brightness.light, fontesGoogle: false),
          home: ShellScope(
            abrirMenu: () {},
            irPainel: () {},
            child: const Pagina(titulo: 'Comparar preços', corpo: SizedBox()),
          ),
        ),
      );
      expect(
        t.getTopLeft(find.text('Comparar preços')).dy,
        greaterThanOrEqualTo(t.getBottomLeft(find.byTooltip('Menu')).dy),
      );
    });
  });
}
