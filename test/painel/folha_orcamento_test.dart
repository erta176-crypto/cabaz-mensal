import 'dart:async';
import 'dart:io';

import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/orcamento.dart';
import 'package:cabaz_mensal/features/painel/folha_orcamento.dart';
import 'package:cabaz_mensal/features/painel/painel_page.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../escala_android.dart';
import '../palavras.dart';

final _hoje = DateTime(2026, 12, 22);
final _dezembro = DateTime(2026, 12);

const _categorias = [
  Categoria(id: 'c1', nome: 'Laticínios e ovos', ordem: 1),
  Categoria(id: 'c2', nome: 'Padaria e pastelaria', ordem: 2),
];

const _dados = DadosPainel(
  totalCent: 42000,
  nCompras: 5,
  poupancaCent: 1000,
  porMes: [],
  porLoja: [],
  porCategoria: [TotalCategoria('c1', 11000), TotalCategoria('c2', 2500)],
  artigos: [],
);

CompraResumo _compra(DateTime data, int cent) => CompraResumo(
  id: 'c',
  lojaId: 'l1',
  data: data,
  totalCent: cent,
  poupancaCent: 0,
  origem: 'talao',
  rever: false,
  nLinhas: 1,
);

/// Previsão de 262,50 €, entre 235,00 € e 300,00 € (a de previsao_fecho_test).
final _comprasPrevisao = [
  _compra(DateTime(2026, 12, 5), 10000),
  _compra(DateTime(2026, 12, 22), 8000),
  _compra(DateTime(2026, 6, 24), 3000),
  _compra(DateTime(2026, 7, 25), 12000),
  _compra(DateTime(2026, 8, 23), 7500),
  _compra(DateTime(2026, 9, 26), 21000),
  _compra(DateTime(2026, 10, 24), 5500),
  _compra(DateTime(2026, 11, 25), 9000),
];

/// Guarda em memória e avisa quem observa, como a cache da app.
class _Orcamentos implements OrcamentosRepository {
  _Orcamentos(this.lista);

  List<Orcamento> lista;
  final _mudou = StreamController<void>.broadcast();

  @override
  Stream<List<Orcamento>> observar() async* {
    yield lista;
    yield* _mudou.stream.map((_) => lista);
  }

  @override
  Future<void> definir(DateTime mes, String? c, int? v) async {
    lista = [
      for (final o in lista)
        if (o.mes != mes || o.categoriaId != c) o,
      if (v != null) _orc(c, v, mes),
    ];
    _mudou.add(null);
  }

  @override
  Future<void> copiar(DateTime de, DateTime para) async {}
}

Orcamento _orc(String? categoria, int valor, [DateTime? mes]) => Orcamento(
  id: idOrcamento('u1', mes ?? _dezembro, categoria),
  mes: mes ?? _dezembro,
  categoriaId: categoria,
  valorCent: valor,
);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_PT');
    final fonte = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
    await (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(fonte)))).load();
  });

  Future<void> mostrar(
    WidgetTester t,
    List<Orcamento> orcamentos, {
    Widget? pagina,
    List<CompraResumo>? compras,
    bool semRede = false,
    double largura = 400,
    double altura = 1400,
    double letra = 1,
    Brightness brilho = Brightness.light,
  }) async {
    t.view.physicalSize = Size(largura, altura);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          painelProvider.overrideWith(
            (_, _) => Future.value(const ResultadoPainel(_dados)),
          ),
          comprasPrevisaoProvider.overrideWith(
            (_) => semRede
                ? Future<List<CompraResumo>>.error(const ErroDados('Sem rede.'))
                : Future.value(compras ?? _comprasPrevisao),
          ),
          orcamentosRepositoryProvider.overrideWithValue(
            _Orcamentos(orcamentos),
          ),
          lojasProvider.overrideWith((_) => Stream.value(const [])),
          categoriasProvider.overrideWith((_) => Stream.value(_categorias)),
          artigosProvider.overrideWith((_) => Stream.value(const [])),
        ],
        child: MaterialApp(
          theme: construirTema(brilho, fontesGoogle: false),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: EscalaAndroid(letra)),
            child: child!,
          ),
          home: AppShell(
            localizacao: '/painel',
            child:
                pagina ??
                Builder(
                  builder: (context) => TextButton(
                    onPressed: () => abrirFolhaOrcamento(context, _hoje),
                    child: const Text('abrir'),
                  ),
                ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> abrir(
    WidgetTester t,
    List<Orcamento> orcamentos, {
    List<CompraResumo>? compras,
    bool semRede = false,
    double largura = 400,
    double altura = 1400,
    double letra = 1,
    Brightness brilho = Brightness.light,
  }) async {
    await mostrar(
      t,
      orcamentos,
      compras: compras,
      semRede: semRede,
      largura: largura,
      altura: altura,
      letra: letra,
      brilho: brilho,
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  final folha = find.byType(FolhaOrcamento);
  Finder naFolha(Finder f) => find.descendant(of: folha, matching: f);
  List<CircularProgressIndicator> aneis(WidgetTester t) => t
      .widgetList<CircularProgressIndicator>(
        naFolha(find.byType(CircularProgressIndicator)),
      )
      .toList();

  group('conteúdo', () {
    testWidgets('dentro do orçamento: o que sobra ao centro do anel', (
      t,
    ) async {
      await abrir(t, [_orc(null, 60000)]);
      expect(naFolha(find.text('Orçamento de dezembro')), findsOneWidget);
      expect(naFolha(find.text('Total do mês')), findsOneWidget);
      expect(naFolha(find.text(formatarCent(18000))), findsOneWidget);
      expect(
        naFolha(find.text('disponíveis de ${formatarCent(60000)}')),
        findsOneWidget,
      );
      expect(naFolha(find.text('passou')), findsNothing);
      expect(aneis(t).single.value, closeTo(0.7, 0.001));
      expect(aneis(t).single.color, CoresCabaz.claro.ok);
      expect(
        find.bySemanticsLabel(
          'Sobram ${formatarCent(18000)}, disponíveis de '
          '${formatarCent(60000)}, 70 % gasto',
        ),
        findsOneWidget,
      );
      expect(naFolha(find.text('Limites')), findsNothing);
    });

    testWidgets('quase no limite: também em texto', (t) async {
      await abrir(t, [_orc(null, 50000)]);
      expect(
        naFolha(
          find.text('disponíveis de ${formatarCent(50000)} · quase no limite'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('ultrapassado: anel cheio, cor de erro e "passou"', (t) async {
      await abrir(t, [_orc(null, 40000)]);
      expect(naFolha(find.text('passou')), findsOneWidget);
      expect(naFolha(find.text(formatarCent(2000))), findsOneWidget);
      expect(
        naFolha(
          find.text('gastos ${formatarCent(42000)} de ${formatarCent(40000)}'),
        ),
        findsOneWidget,
      );
      expect(aneis(t).single.value, 1);
      expect(
        aneis(t).single.color,
        Theme.of(t.element(folha)).colorScheme.error,
      );
    });

    testWidgets('só com categorias: sem anel do total, com os limites', (
      t,
    ) async {
      await abrir(t, [_orc('c1', 10000), _orc('c2', 4000)]);
      expect(
        naFolha(find.text('Sem total definido para dezembro.')),
        findsOneWidget,
      );
      expect(naFolha(find.text('Por categoria')), findsOneWidget);
      expect(naFolha(find.text('Limites')), findsOneWidget);
      expect(
        naFolha(find.text('passou ${formatarCent(1000)}')),
        findsOneWidget,
      );
      expect(
        naFolha(find.text('sobram ${formatarCent(1500)}')),
        findsOneWidget,
      );
      expect(aneis(t), hasLength(2));
      expect(aneis(t).first.value, 1);
      expect(
        find.bySemanticsLabel(
          'Laticínios e ovos: ${formatarCent(11000)} de '
          '${formatarCent(10000)}, passou ${formatarCent(1000)}',
        ),
        findsOneWidget,
      );
      // Sem total, a previsão não tem com que se comparar.
      expect(
        naFolha(find.text('Previsão ≈\u00A0${formatarCent(26250)}')),
        findsOneWidget,
      );
      expect(naFolha(find.textContaining('o orçamento')), findsNothing);
    });

    testWidgets('sem orçamento: o estado vazio do cartão', (t) async {
      await abrir(t, [_orc(null, 30000, DateTime(2026, 11))]);
      expect(
        naFolha(find.text('Sem orçamento para dezembro.')),
        findsOneWidget,
      );
      expect(naFolha(find.text('Definir orçamento')), findsOneWidget);
      expect(naFolha(find.text('Copiar de novembro')), findsOneWidget);
      expect(aneis(t), isEmpty);
    });
  });

  group('previsão', () {
    for (final (total, texto) in [
      (30000, 'Deve ficar dentro do orçamento'),
      (27000, 'Pode passar o orçamento'),
      (25000, 'Deve passar o orçamento em ≈\u00A0${formatarCent(1250)}'),
    ]) {
      testWidgets(texto, (t) async {
        await abrir(t, [_orc(null, total)]);
        expect(
          naFolha(find.text('Previsão ≈\u00A0${formatarCent(26250)}')),
          findsOneWidget,
        );
        expect(naFolha(find.text(texto)), findsOneWidget);
      });
    }

    testWidgets('sem base ou sem rede: nada', (t) async {
      await abrir(t, [_orc(null, 30000)], compras: const []);
      expect(naFolha(find.textContaining('Previsão')), findsNothing);
    });

    testWidgets('com erro: nada', (t) async {
      await abrir(t, [_orc(null, 30000)], semRede: true);
      expect(naFolha(find.textContaining('Previsão')), findsNothing);
      expect(naFolha(find.text('Total do mês')), findsOneWidget);
    });
  });

  testWidgets('"Importar talão" fecha a folha e abre os atalhos', (t) async {
    await abrir(t, [_orc(null, 60000)]);
    await t.tap(naFolha(find.text('Importar talão')));
    await t.pumpAndSettle();
    expect(folha, findsNothing);
    expect(find.text('Talão em PDF'), findsOneWidget);
  });

  testWidgets('editar atualiza a folha aberta; apagar tudo mostra o vazio', (
    t,
  ) async {
    await abrir(t, [_orc(null, 60000)]);
    Future<void> gravar(String valor) async {
      await t.tap(naFolha(find.text('Editar orçamento')));
      await t.pumpAndSettle();
      await t.enterText(
        find.widgetWithText(TextField, 'Total do mês (€)'),
        valor,
      );
      await t.tap(find.text('Guardar'));
      await t.pumpAndSettle();
    }

    await gravar('500');
    expect(naFolha(find.text(formatarCent(8000))), findsOneWidget);
    await gravar('');
    expect(naFolha(find.text('Sem orçamento para dezembro.')), findsOneWidget);
  });

  testWidgets('recuar fecha só a folha', (t) async {
    await abrir(t, [_orc(null, 60000)]);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(folha, findsNothing);
    expect(find.text('abrir'), findsOneWidget);
  });

  group('entradas do Painel', () {
    final agora = DateTime.now();
    final mes = DateTime(agora.year, agora.month);

    testWidgets('tocar no anel abre a folha', (t) async {
      await mostrar(t, [_orc(null, 60000, mes)], pagina: const PainelPage());
      final anel = find.bySemanticsLabel(
        'Orçamento: 70 % gasto. Abrir orçamento',
      );
      expect(t.getSize(anel).height, greaterThanOrEqualTo(48));
      await t.tap(anel);
      await t.pumpAndSettle();
      expect(folha, findsOneWidget);
    });

    testWidgets('só com categorias: o título do cartão abre a folha', (
      t,
    ) async {
      await mostrar(t, [_orc('c1', 10000, mes)], pagina: const PainelPage());
      final titulo = find.bySemanticsLabel('Orçamento. Abrir orçamento');
      expect(t.getSize(titulo).height, greaterThanOrEqualTo(48));
      await t.tap(titulo);
      await t.pumpAndSettle();
      expect(folha, findsOneWidget);
    });

    testWidgets('sem orçamento, o título não é um botão', (t) async {
      await mostrar(t, const [], pagina: const PainelPage());
      expect(find.text('Orçamento'), findsOneWidget);
      expect(find.bySemanticsLabel('Orçamento. Abrir orçamento'), findsNothing);
    });

    for (final letra in [1.0, 1.25, 2.0]) {
      testWidgets('Painel ultrapassado a 360 px, letra ×$letra: nada parte '
          'nem transborda', (t) async {
        await mostrar(
          t,
          [_orc(null, 40000, mes)],
          pagina: const PainelPage(),
          largura: 360,
          altura: 3000,
          letra: letra,
        );
        expect(find.text('Ultrapassado'), findsOneWidget);
        expect(t.takeException(), isNull);
        expect(todasPartidas(t, find.byType(PainelPage)), isEmpty);
      });
    }
  });

  group('tamanhos', () {
    testWidgets('a 400 px é uma folha; a 1000 px, um diálogo até 480 px', (
      t,
    ) async {
      await abrir(t, [_orc(null, 60000)]);
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();

      await abrir(t, [_orc(null, 60000)], largura: 1000);
      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);
      expect(t.getSize(folha).width, lessThanOrEqualTo(480));
    });

    for (final letra in [1.0, 1.25, 2.0]) {
      for (final (nome, orcamentos) in [
        ('dentro', [_orc(null, 160000), _orc('c1', 10000), _orc('c2', 4000)]),
        ('ultrapassado', [_orc(null, 25000), _orc('c1', 10000)]),
        ('sem orçamento', [_orc(null, 30000, DateTime(2026, 11))]),
      ]) {
        testWidgets('360×640, letra ×$letra, $nome: nada parte nem transborda '
            'e o texto cabe no anel', (t) async {
          await abrir(t, orcamentos, largura: 360, altura: 640, letra: letra);
          expect(t.takeException(), isNull);
          expect(todasPartidas(t, folha), isEmpty);
          if (orcamentos.first.mes != _dezembro) return;
          final anel = t.getRect(
            naFolha(find.byType(CircularProgressIndicator)).first,
          );
          final texto = t.getRect(
            naFolha(
              find.text(
                formatarCent((orcamentos.first.valorCent - 42000).abs()),
              ),
            ),
          );
          for (final canto in [
            texto.topLeft,
            texto.topRight,
            texto.bottomLeft,
            texto.bottomRight,
          ]) {
            expect(
              (canto - anel.center).distance,
              lessThanOrEqualTo(anel.width / 2 - 8),
            );
          }
        });
      }
    }
  });
}
