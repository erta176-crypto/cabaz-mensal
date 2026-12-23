import 'dart:async';
import 'dart:io';

import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/preferencias.dart';
import 'package:cabaz_mensal/features/artigos/artigos_page.dart';
import 'package:cabaz_mensal/features/artigos/ver_artigo.dart';
import 'package:cabaz_mensal/features/historico/detalhe_compra.dart';
import 'package:cabaz_mensal/features/historico/historico_page.dart';
import 'package:cabaz_mensal/features/lista/concluir_compra_page.dart';
import 'package:cabaz_mensal/features/lista/lista_page.dart';
import 'package:cabaz_mensal/features/painel/painel_page.dart';
import 'package:cabaz_mensal/features/shell/barra_inferior.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

// Fase 33, P2B: nada fica tapado pelo "+" e as folhas abrem por cima dele.
// Os quatro ecrãs reais, com o router e o shell da app. Valores fictícios.

String _n(int i) => i.toString().padLeft(2, '0');

final _lojas = [
  for (var i = 0; i < 20; i++)
    Loja(id: 'l$i', slug: 'loja-$i', nome: 'Loja ${_n(i)}'),
];
final _categorias = [
  for (var i = 0; i < 20; i++)
    Categoria(id: 'c$i', nome: 'Categoria ${_n(i)}', ordem: i),
];
final _artigos = [
  for (var i = 0; i < 20; i++)
    Artigo(
      id: 'a$i',
      nome: 'Artigo ${_n(i)}',
      categoriaId: 'c0',
      unidade: Unidade.un,
    ),
];
final _itens = [
  for (var i = 0; i < 20; i++)
    ItemLista(
      id: 'i$i',
      lojaId: 'l0',
      artigoId: 'a$i',
      qtdPadrao: 1,
      incluido: true,
      comprado: i >= 10,
    ),
];

class _Estatisticas implements EstatisticasRepository {
  @override
  Future<ResultadoPainel> painel(FiltroCompras filtro, {DateTime? hoje}) async {
    final mes = DateTime(DateTime.now().year, DateTime.now().month);
    return ResultadoPainel(
      DadosPainel(
        totalCent: 10000,
        nCompras: 4,
        poupancaCent: 500,
        porMes: [TotalMes(mes, 10000, 4)],
        porLoja: const [TotalLoja('l0', 10000, 4)],
        porCategoria: const [TotalCategoria('c0', 10000)],
        artigos: [
          for (var i = 0; i < 5; i++) TotalArtigo('a$i', 1000 - i * 100, 4),
        ],
      ),
    );
  }

  @override
  Future<List<CompraResumo>> compras(
    FiltroCompras filtro, {
    List<String>? artigoIds,
    String? texto,
    DateTime? hoje,
  }) async => [
    for (var i = 0; i < 20; i++)
      CompraResumo(
        id: 'x$i',
        lojaId: 'l$i',
        data: DateTime(2026, 10, 28 - i),
        totalCent: 1000,
        poupancaCent: 0,
        origem: 'talao',
        rever: false,
        nLinhas: 20,
      ),
  ];

  @override
  Future<List<LinhaCompra>> linhas(String compraId) async => [
    for (var i = 0; i < 20; i++)
      LinhaCompra(
        id: 'n$i',
        compraId: compraId,
        artigoId: 'a$i',
        textoOriginal: 'ARTIGO ${_n(i)}',
        quantidade: 1,
        pesoG: null,
        precoUnitCent: 50,
        brutoCent: 50,
        descontoCent: 0,
        pagoCent: 50,
      ),
  ];

  @override
  Future<DetalhePainel> artigosDoPainel(
    FiltroCompras filtro, {
    String? lojaId,
    List<String>? categoriaIds,
    bool semCategoria = false,
    DateTime? hoje,
  }) async =>
      const DetalhePainel(artigos: [], semArtigoCent: 0, diferencaCent: 0);

  @override
  Future<List<MediaCompra>> sugestaoLista({DateTime? hoje}) async => const [
    MediaCompra(artigoId: 'a0', lojaId: 'l0', meses: 4, media: 2),
  ];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Lista implements ListaRepository {
  final repostos = <String>[];

  @override
  Stream<List<ItemLista>> observarItens() => Stream.value(_itens);

  @override
  Future<void> definirIncluido(
    ItemLista item, {
    required bool incluido,
  }) async {}

  @override
  Future<void> repor(ItemLista anterior) async =>
      repostos.add(anterior.artigoId);

  @override
  Future<void> incluir({
    required String lojaId,
    required String artigoId,
    num? qtd,
  }) async {}

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

class _Preferencias implements PreferenciasRepository {
  @override
  Stream<Preferencias> observar() =>
      Stream.value(const Preferencias(lojaId: 'l0'));

  @override
  Future<void> guardar(Preferencias p) async {}
}

class _Compras implements ComprasRepository {
  @override
  Future<List<String>> locaisUsados(String lojaId) async => const [];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Falha ao guardar as primeiras [falhas] vezes.
class _Artigos implements ArtigosRepository {
  int falhas = 1;
  Completer<void>? espera;

  @override
  Future<List<Artigo>> apagados() async => const [];

  @override
  Future<void> guardar(
    Artigo artigo, {
    Map<String, int?> precosCent = const {},
    bool novo = false,
  }) async {
    await espera?.future;
    if (falhas-- > 0) throw const ErroDados('Não foi possível guardar.');
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

late _Lista _lista;
late _Artigos _repoArtigos;

Future<void> _abrir(
  WidgetTester t,
  String caminho, {
  Size tamanho = const Size(360, 760),
  double letra = 1,
}) async {
  t.view.physicalSize = tamanho;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  _lista = _Lista();
  _repoArtigos = _Artigos();
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        estatisticasRepositoryProvider.overrideWithValue(_Estatisticas()),
        listaRepositoryProvider.overrideWithValue(_lista),
        preferenciasRepositoryProvider.overrideWithValue(_Preferencias()),
        comprasRepositoryProvider.overrideWithValue(_Compras()),
        artigosRepositoryProvider.overrideWithValue(_repoArtigos),
        lojasProvider.overrideWith((_) => Stream.value(_lojas)),
        categoriasProvider.overrideWith((_) => Stream.value(_categorias)),
        artigosProvider.overrideWith((_) => Stream.value(_artigos)),
        aliasesProvider.overrideWith((_) => Stream.value(const {})),
        precosAtuaisProvider.overrideWith((_) => Stream.value(const [])),
        registosPrecoProvider.overrideWith((_, _) => Stream.value(const [])),
        orcamentosProvider.overrideWith((_) => Stream.value(const [])),
        estadoSyncProvider.overrideWith(
          (_) => Stream.value(const EstadoSync()),
        ),
      ],
      child: MaterialApp.router(
        theme: construirTema(Brightness.light, fontesGoogle: false),
        routerConfig: GoRouter(
          initialLocation: caminho,
          routes: [
            ShellRoute(
              builder: (_, estado, filho) =>
                  AppShell(localizacao: estado.matchedLocation, child: filho),
              routes: [
                for (final (caminho, pagina) in const [
                  ('/painel', PainelPage()),
                  ('/lista', ListaPage()),
                  ('/historico', HistoricoPage()),
                  ('/artigos', ArtigosPage()),
                ])
                  GoRoute(path: caminho, builder: (_, _) => pagina),
              ],
            ),
          ],
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

final _mais = find.byType(BotaoMais);
double _topoMais(WidgetTester t) => t.getRect(_mais).top;

Future<void> _ateAoFim(WidgetTester t, Type pagina) async {
  final meio = t.getCenter(find.byType(pagina));
  for (var i = 0; i < 12; i++) {
    await t.dragFrom(meio, const Offset(0, -900));
    await t.pumpAndSettle();
  }
}

/// Inteiro acima do "+" e a receber o toque.
void _livre(WidgetTester t, Finder f, {String? razao}) {
  expect(f.hitTestable(), findsOneWidget, reason: razao);
  expect(t.getRect(f).bottom, lessThanOrEqualTo(_topoMais(t)), reason: razao);
}

Future<void> _mostrar(WidgetTester t, String opcao) async {
  await t.tap(find.text('Artigos').hitTestable().first);
  await t.pumpAndSettle();
  await t.tap(find.text(opcao).last);
  await t.pumpAndSettle();
}

Finder _concluir() => find.widgetWithText(FilledButton, 'Concluir compra');

void main() {
  setUpAll(() async {
    await initializeDateFormatting('pt_PT');
    // Tipo de letra da app, com o nome do que os testes usam por omissão.
    final letra = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
    await (FontLoader(
      'Roboto',
    )..addFont(Future.value(ByteData.sublistView(letra)))).load();
  });

  for (final letra in [1.0, 2.0]) {
    group('360 px, letra ×$letra, rolado até ao fim:', () {
      testWidgets('Painel', (t) async {
        await _abrir(t, '/painel', letra: letra);
        await _ateAoFim(t, PainelPage);
        final ultimo = find.text('Artigo 04');
        _livre(t, ultimo);
        await t.tap(ultimo);
        await t.pumpAndSettle();
        expect(find.byType(DialogoVerArtigo), findsOneWidget);
        expect(t.takeException(), isNull);
      });

      testWidgets('Lista: último artigo e rodapé', (t) async {
        await _abrir(t, '/lista', letra: letra);
        await _ateAoFim(t, ListaPage);
        _livre(t, find.widgetWithText(ListTile, 'Artigo 19'));
        _livre(t, find.byTooltip('Adicionar artigo'));
        _livre(t, _concluir());
        expect(t.takeException(), isNull);
      });

      testWidgets('Histórico', (t) async {
        await _abrir(t, '/historico', letra: letra);
        await _ateAoFim(t, HistoricoPage);
        final ultimo = find.text('Loja 19');
        _livre(t, ultimo);
        await t.tap(ultimo);
        await t.pumpAndSettle();
        expect(find.byType(DetalheCompra), findsOneWidget);
        expect(t.takeException(), isNull);
      });

      for (final (opcao, ultimo, botao) in [
        ('Artigos', 'Artigo 19', 'Novo artigo'),
        ('Categorias', 'Categoria 19', 'Nova categoria'),
        ('Lojas', 'Loja 19', 'Nova loja'),
      ]) {
        testWidgets('Artigos, $opcao: última linha e "$botao"', (t) async {
          await _abrir(t, '/artigos', letra: letra);
          if (opcao != 'Artigos') await _mostrar(t, opcao);
          final fab = find.widgetWithText(FloatingActionButton, botao);
          _livre(t, fab, razao: 'antes de rolar');

          await _ateAoFim(t, ArtigosPage);
          final linha = find.widgetWithText(ListTile, ultimo);
          _livre(t, linha);
          _livre(t, fab);
          expect(
            t.getRect(linha).bottom,
            lessThanOrEqualTo(t.getRect(fab).top),
          );
          await t.tap(fab);
          await t.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(t.takeException(), isNull);
        });
      }

      testWidgets('"Concluir compra": "Gravar compra"', (t) async {
        await _abrir(t, '/lista', letra: letra);
        await t.tap(_concluir());
        await t.pumpAndSettle();
        await _ateAoFim(t, ConcluirCompraPage);
        _livre(
          t,
          find.ancestor(
            of: find.textContaining('Gravar compra de'),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          ),
        );
        expect(t.takeException(), isNull);
      });

      testWidgets('detalhe da compra: 16 px entre o fim e o "+"', (t) async {
        await _abrir(t, '/historico', letra: letra);
        await t.ensureVisible(find.text('Loja 00'));
        await t.pumpAndSettle();
        await t.tap(find.text('Loja 00'));
        await t.pumpAndSettle();
        await _ateAoFim(t, DetalheCompra);
        final filhos = find.descendant(
          of: find.byType(DetalheCompra),
          matching: find.byType(Text),
        );
        final fim = [
          for (final e in filhos.evaluate())
            t.getRect(find.byWidget(e.widget)).bottom,
        ].reduce((a, b) => a > b ? a : b);
        expect(fim, lessThanOrEqualTo(_topoMais(t)));
        expect(t.takeException(), isNull);
      });
    });
  }

  group('folhas: por cima do "+"; recuar fecha só a folha', () {
    final folhas =
        <(String, String, Future<void> Function(WidgetTester), Type)>[
          (
            'Adicionar artigo',
            '/lista',
            (t) => t.tap(find.byTooltip('Adicionar artigo')),
            ListaPage,
          ),
          (
            'Lista a partir de texto',
            '/lista',
            (t) => t.tap(find.byTooltip('Lista a partir de texto')),
            ListaPage,
          ),
          (
            'Sugerir lista do mês',
            '/lista',
            (t) => t.tap(find.byTooltip('Sugerir lista do mês')),
            ListaPage,
          ),
          (
            'detalhe do Painel',
            '/painel',
            (t) async {
              final loja = find.text('Loja 00');
              await t.ensureVisible(loja);
              await t.pumpAndSettle();
              await t.tap(loja);
            },
            PainelPage,
          ),
          ('"+"', '/artigos', (t) => t.tap(_mais), ArtigosPage),
        ];
    for (final (nome, caminho, abrir, pagina) in folhas) {
      testWidgets(nome, (t) async {
        await _abrir(t, caminho);
        await abrir(t);
        await t.pumpAndSettle();
        final folha = find.byType(BottomSheet);
        expect(folha, findsOneWidget);
        expect(_mais, findsOneWidget);
        expect(_mais.hitTestable(), findsNothing);
        expect(find.byType(BarraInferior).hitTestable(), findsNothing);
        expect(t.getRect(folha).bottom, 760);

        expect(await t.binding.handlePopRoute(), isTrue);
        await t.pumpAndSettle();
        expect(folha, findsNothing);
        expect(find.byType(pagina), findsOneWidget);
        expect(_mais.hitTestable(), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('com a barra de gestos do sistema, o botão de baixo fica '
        'acima dela', (t) async {
      t.view.padding = const FakeViewPadding(top: 24, bottom: 30);
      t.view.viewPadding = const FakeViewPadding(top: 24, bottom: 30);
      await _abrir(t, '/lista');
      await t.tap(find.byTooltip('Lista a partir de texto'));
      await t.pumpAndSettle();
      final procurar = find.widgetWithText(FilledButton, 'Procurar artigos');
      expect(t.getRect(procurar).bottom, 760 - 30 - 16);
    });
  });

  group('teclado', () {
    testWidgets('o "+" sai sem deixar espaço vazio e volta', (t) async {
      await _abrir(t, '/lista');
      expect(t.getRect(_concluir()).bottom, _topoMais(t) - 8);

      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      expect(_mais, findsNothing);
      expect(t.getRect(_concluir()).bottom, 760 - 300 - 12);

      t.view.viewInsets = FakeViewPadding.zero;
      await t.pumpAndSettle();
      expect(_mais.hitTestable(), findsOneWidget);
      expect(t.getRect(_concluir()).bottom, _topoMais(t) - 8);
    });

    testWidgets('na folha "Adicionar artigo", o conteúdo acaba acima do '
        'teclado', (t) async {
      await _abrir(t, '/lista');
      await t.tap(find.byTooltip('Adicionar artigo'));
      await t.pumpAndSettle();
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await t.pumpAndSettle();
      final campo = find.widgetWithText(TextField, 'Pesquisar no catálogo');
      expect(campo.hitTestable(), findsOneWidget);
      await t.enterText(campo, 'Artigo');
      await t.pumpAndSettle();
      final lista = find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(ListView),
      );
      expect(t.getRect(lista).bottom, 760 - 300 - 16);
      expect(t.takeException(), isNull);
    });
  });

  for (final letra in [1.0, 2.0]) {
    testWidgets('letra ×$letra: mensagem com "Anular" e "+" não se tapam', (
      t,
    ) async {
      await _abrir(t, '/lista', letra: letra);
      final linha = find.widgetWithText(ListTile, 'Artigo 00');
      await t.ensureVisible(linha);
      await t.pumpAndSettle();
      await t.drag(linha, const Offset(400, 0));
      await t.pumpAndSettle();
      final caixa = find.descendant(
        of: find.byType(SnackBar),
        matching: find.byType(Material),
      );
      expect(t.getRect(caixa.first).bottom, lessThanOrEqualTo(_topoMais(t)));
      expect(_mais.hitTestable(), findsOneWidget);
      final anular = find.text('Anular').hitTestable();
      expect(anular, findsOneWidget);
      await t.tap(anular);
      await t.pumpAndSettle();
      expect(_lista.repostos, ['a0']);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('criar artigo com erro: a mensagem fica na folha e sai na '
      'tentativa seguinte', (t) async {
    await _abrir(t, '/lista');
    await t.tap(find.byTooltip('Adicionar artigo'));
    await t.pumpAndSettle();
    await t.enterText(
      find.widgetWithText(TextField, 'Pesquisar no catálogo'),
      'Novidade',
    );
    await t.pumpAndSettle();
    final criar = find.text('Criar artigo «Novidade»');
    await t.ensureVisible(criar);
    await t.tap(criar);
    await t.pumpAndSettle();
    final erro = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Não foi possível guardar.'),
    );
    expect(erro.hitTestable(), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);

    _repoArtigos.espera = Completer();
    await t.ensureVisible(criar);
    await t.tap(criar);
    await t.pump();
    expect(erro, findsNothing);
    _repoArtigos.espera!.complete();
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(
      find.text('Artigo "Novidade" criado e juntado à lista.'),
      findsOneWidget,
    );
  });

  testWidgets('ecrã largo: as margens de sempre', (t) async {
    await _abrir(t, '/lista', tamanho: const Size(1000, 760));
    expect(_mais, findsNothing);
    expect(t.getRect(_concluir()).bottom, 760 - 12);

    await _abrir(t, '/artigos', tamanho: const Size(1000, 760));
    expect(t.getRect(find.byType(FloatingActionButton)).bottom, 760 - 16);
  });
}
