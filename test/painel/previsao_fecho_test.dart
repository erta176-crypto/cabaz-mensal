import 'dart:async';

import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/orcamento.dart';
import 'package:cabaz_mensal/domain/produto_online.dart';
import 'package:cabaz_mensal/features/painel/painel_page.dart';
import 'package:cabaz_mensal/features/painel/previsao_fecho.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final _hoje = DateTime(2026, 12, 22);

const _lojas = [
  Loja(id: 'l1', slug: 'continente', nome: 'Continente', cor: '#eb6834'),
  Loja(id: 'l2', slug: 'lidl', nome: 'Lidl'),
];
const _categorias = [Categoria(id: 'c1', nome: 'Laticínios', ordem: 1)];
const _artigos = [
  Artigo(id: 'a1', nome: 'Leite', categoriaId: 'c1', unidade: Unidade.un),
];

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

List<CompraResumo> _exemplo() => [
  _compra(DateTime(2026, 12, 5), 10000),
  _compra(DateTime(2026, 12, 22), 8000),
  _compra(DateTime(2026, 6, 24), 3000),
  _compra(DateTime(2026, 7, 25), 12000),
  _compra(DateTime(2026, 8, 23), 7500),
  _compra(DateTime(2026, 9, 26), 21000),
  _compra(DateTime(2026, 10, 24), 5500),
  _compra(DateTime(2026, 11, 25), 9000),
];

Orcamento _orc(DateTime mes, String? categoria, int valorCent) => Orcamento(
  id: idOrcamento('u1', mes, categoria),
  mes: mes,
  categoriaId: categoria,
  valorCent: valorCent,
);

const _rotuloBase =
    'Previsão para o fim de dezembro, cerca de 262,50 euros, normalmente '
    'entre 235,00 euros e 300,00 euros, com base em 6 meses.';

Future<void> _mostrarCartao(
  WidgetTester t, {
  List<CompraResumo>? compras,
  List<Orcamento> orcamentos = const [],
  bool erro = false,
  bool carregando = false,
  Brightness brilho = Brightness.light,
  double largura = 500,
  double escalaTexto = 1,
}) async {
  t.view.physicalSize = Size(largura, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        comprasPrevisaoProvider.overrideWith((_) {
          if (carregando) return Completer<List<CompraResumo>>().future;
          if (erro) {
            return Future<List<CompraResumo>>.error(
              const ErroDados('Sem rede.'),
            );
          }
          return Future.value(compras ?? _exemplo());
        }),
        orcamentosProvider.overrideWith((_) => Stream.value(orcamentos)),
      ],
      child: MaterialApp(
        theme: construirTema(brilho, fontesGoogle: false),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(escalaTexto)),
                child: PrevisaoFechoCartao(hoje: _hoje),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

class _EstatisticasPainel implements EstatisticasRepository {
  _EstatisticasPainel({
    required this.dados,
    this.guardadoEm,
    this.comprasResposta = const [],
    this.erroCompras = false,
  });

  final DadosPainel dados;
  DateTime? guardadoEm;
  final List<CompraResumo> comprasResposta;
  bool erroCompras;

  /// Se não for null, os pedidos de compras esperam por ele.
  Completer<void>? espera;
  final filtrosPainel = <FiltroCompras>[];
  final filtrosCompras = <FiltroCompras>[];
  int pedidosCompras = 0;

  @override
  Future<ResultadoPainel> painel(FiltroCompras filtro, {DateTime? hoje}) async {
    filtrosPainel.add(filtro);
    return ResultadoPainel(dados, guardadoEm: guardadoEm);
  }

  @override
  Future<List<CompraResumo>> compras(
    FiltroCompras filtro, {
    List<String>? artigoIds,
    String? texto,
    DateTime? hoje,
  }) async {
    pedidosCompras++;
    filtrosCompras.add(filtro);
    await espera?.future;
    if (erroCompras) {
      throw const ErroDados('Sem rede: o histórico precisa do servidor.');
    }
    return comprasResposta;
  }

  @override
  Future<List<LinhaCompra>> linhas(String compraId) async => const [];

  @override
  Future<DetalhePainel> artigosDoPainel(
    FiltroCompras filtro, {
    String? lojaId,
    List<String>? categoriaIds,
    bool semCategoria = false,
    DateTime? hoje,
  }) => throw UnimplementedError();

  @override
  Future<List<MediaCompra>> sugestaoLista({DateTime? hoje}) =>
      throw UnimplementedError();

  @override
  Future<List<ProdutoOnline>> produtosOnline() => throw UnimplementedError();
}

DadosPainel _dadosPainel(DateTime hoje) => DadosPainel(
  totalCent: 12345,
  nCompras: 3,
  poupancaCent: 250,
  porMes: [TotalMes(DateTime(hoje.year, hoje.month), 12345, 3)],
  porLoja: const [TotalLoja('l1', 10000, 2), TotalLoja('l2', 2345, 1)],
  porCategoria: const [TotalCategoria('c1', 9000), TotalCategoria(null, 3345)],
  artigos: const [TotalArtigo('a1', 900, 4)],
);

List<CompraResumo> _baseRelativa(DateTime hoje) {
  final compras = <CompraResumo>[
    _compra(DateTime(hoje.year, hoje.month, 1), 10000),
  ];
  for (var i = 1; i <= 6; i++) {
    final mes = DateTime(hoje.year, hoje.month - i);
    final ultimoDia = DateTime(mes.year, mes.month + 1, 0).day;
    compras.add(_compra(DateTime(mes.year, mes.month, ultimoDia), 5000));
  }
  return compras;
}

Future<void> _abrirPainel(
  WidgetTester t,
  _EstatisticasPainel repo, {
  double largura = 500,
}) async {
  t.view.physicalSize = Size(largura, 3000);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        estatisticasRepositoryProvider.overrideWithValue(repo),
        lojasProvider.overrideWith((_) => Stream.value(_lojas)),
        categoriasProvider.overrideWith((_) => Stream.value(_categorias)),
        artigosProvider.overrideWith((_) => Stream.value(_artigos)),
        precosAtuaisProvider.overrideWith((_) => Stream.value(const [])),
        registosPrecoProvider.overrideWith((_, _) => Stream.value(const [])),
        orcamentosProvider.overrideWith(
          (_) => Stream.value(const <Orcamento>[]),
        ),
      ],
      child: MaterialApp(
        theme: construirTema(Brightness.light, fontesGoogle: false),
        home: const PainelPage(),
      ),
    ),
  );
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  group('PrevisaoFechoCartao', () {
    testWidgets('linhas 1 e 2 com o valor a negrito', (t) async {
      await _mostrarCartao(t);
      final linha1 =
          'Previsão para o fim de dezembro: ≈\u00A0${formatarCent(26250)}';
      final linha2 =
          'Normalmente entre ${formatarCent(23500)} e '
          '${formatarCent(30000)} · com base em 6 meses (jun.–nov.)';
      expect(find.text(linha1), findsOneWidget);
      expect(find.text(linha2), findsOneWidget);

      final texto = t.widget<Text>(find.text(linha1));
      final spans = (texto.textSpan! as TextSpan).children!;
      expect(spans, hasLength(1));
      final valor = spans.single as TextSpan;
      expect(valor.style?.fontWeight, FontWeight.bold);
      expect(
        valor.style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );

      expect(
        find.bySemanticsLabel(
          'Previsão para o fim de dezembro, cerca de 262,50 euros, normalmente '
          'entre 235,00 euros e 300,00 euros, com base em 6 meses.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('mínimo igual ao máximo: só "Com base em…"', (t) async {
      final compras = [
        _compra(DateTime(2026, 12, 10), 10000),
        _compra(DateTime(2026, 9, 25), 3000),
        _compra(DateTime(2026, 10, 25), 3000),
        _compra(DateTime(2026, 11, 25), 3000),
      ];
      await _mostrarCartao(t, compras: compras);
      expect(find.text('Com base em 3 meses (set.–nov.)'), findsOneWidget);
      expect(find.textContaining('Normalmente entre'), findsNothing);
      expect(
        find.bySemanticsLabel(
          'Previsão para o fim de dezembro, cerca de 130,00 euros, com base '
          'em 3 meses.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('orçamento: dentro, com ícone e frase completa', (t) async {
      await _mostrarCartao(
        t,
        orcamentos: [_orc(DateTime(2026, 12), null, 30000)],
      );
      expect(find.text('Deve ficar dentro do orçamento'), findsOneWidget);
      final icone = t.widget<Icon>(find.byIcon(Icons.check_circle_outline));
      expect(icone.color, CoresCabaz.claro.ok);
      expect(
        find.bySemanticsLabel('$_rotuloBase Deve ficar dentro do orçamento.'),
        findsOneWidget,
      );
    });

    testWidgets('orçamento: pode passar, com ícone e frase completa', (
      t,
    ) async {
      await _mostrarCartao(
        t,
        orcamentos: [_orc(DateTime(2026, 12), null, 29999)],
      );
      expect(find.text('Pode passar o orçamento'), findsOneWidget);
      final tema = construirTema(Brightness.light, fontesGoogle: false);
      final icone = t.widget<Icon>(find.byIcon(Icons.warning_amber));
      expect(icone.color, tema.colorScheme.tertiary);
      expect(
        find.bySemanticsLabel('$_rotuloBase Pode passar o orçamento.'),
        findsOneWidget,
      );
    });

    testWidgets('orçamento: deve passar, com diferença e frase completa', (
      t,
    ) async {
      await _mostrarCartao(
        t,
        orcamentos: [_orc(DateTime(2026, 12), null, 25000)],
      );
      expect(
        find.text('Deve passar o orçamento em ≈\u00A0${formatarCent(1250)}'),
        findsOneWidget,
      );
      final tema = construirTema(Brightness.light, fontesGoogle: false);
      final icone = t.widget<Icon>(find.byIcon(Icons.error_outline));
      expect(icone.color, tema.colorScheme.error);
      expect(
        find.bySemanticsLabel(
          '$_rotuloBase Deve passar o orçamento em cerca de 12,50 euros.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('só com orçamento por categoria: sem linha 3', (t) async {
      await _mostrarCartao(
        t,
        orcamentos: [_orc(DateTime(2026, 12), 'c1', 12000)],
      );
      expect(find.textContaining('orçamento'), findsNothing);
      expect(find.byIcon(Icons.check_circle_outline), findsNothing);
      expect(find.byIcon(Icons.warning_amber), findsNothing);
      expect(find.byIcon(Icons.error_outline), findsNothing);
      expect(
        find.text(
          'Previsão para o fim de dezembro: ≈\u00A0${formatarCent(26250)}',
        ),
        findsOneWidget,
      );
    });

    for (final brilho in Brightness.values) {
      testWidgets('tema ${brilho.name}: cartão e cor ok', (t) async {
        await _mostrarCartao(
          t,
          brilho: brilho,
          orcamentos: [_orc(DateTime(2026, 12), null, 30000)],
        );
        expect(
          find.descendant(
            of: find.byType(PrevisaoFechoCartao),
            matching: find.byType(Card),
          ),
          findsOneWidget,
        );
        expect(find.text('Deve ficar dentro do orçamento'), findsOneWidget);
        final cor = brilho == Brightness.light
            ? CoresCabaz.claro.ok
            : CoresCabaz.escuro.ok;
        expect(
          t.widget<Icon>(find.byIcon(Icons.check_circle_outline)).color,
          cor,
        );
      });
    }

    testWidgets('360 px com letra ×2 sem transbordo', (t) async {
      await _mostrarCartao(
        t,
        largura: 360,
        escalaTexto: 2,
        orcamentos: [_orc(DateTime(2026, 12), null, 29999)],
      );
      expect(t.takeException(), isNull);
      expect(find.text('Pode passar o orçamento'), findsOneWidget);
      final cartao = find.byType(PrevisaoFechoCartao);
      expect(
        find.descendant(of: cartao, matching: find.byType(FittedBox)),
        findsNothing,
      );
      for (final texto in t.widgetList<Text>(
        find.descendant(of: cartao, matching: find.byType(Text)),
      )) {
        expect(texto.maxLines, isNull);
        expect(texto.overflow, isNull);
      }
    });

    testWidgets('sem base: não ocupa espaço', (t) async {
      await _mostrarCartao(t, compras: const []);
      expect(find.byType(Card), findsNothing);
      expect(
        find.descendant(
          of: find.byType(PrevisaoFechoCartao),
          matching: find.byType(Semantics),
        ),
        findsNothing,
      );
    });

    testWidgets('com erro: não ocupa espaço', (t) async {
      await _mostrarCartao(t, erro: true);
      expect(find.byType(Card), findsNothing);
    });

    testWidgets('a carregar: não ocupa espaço', (t) async {
      await _mostrarCartao(t, carregando: true);
      expect(find.byType(Card), findsNothing);
    });
  });

  group('PainelPage', () {
    testWidgets(
      'aparece com "Este mês" e "Todas as lojas", acima do Orçamento',
      (t) async {
        final hoje = DateTime.now();
        final repo = _EstatisticasPainel(
          dados: _dadosPainel(hoje),
          comprasResposta: _baseRelativa(hoje),
        );
        await _abrirPainel(t, repo);

        expect(find.byType(PrevisaoFechoCartao), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(PrevisaoFechoCartao),
            matching: find.byType(Card),
          ),
          findsOneWidget,
        );
        expect(find.text('Orçamento'), findsOneWidget);
        expect(
          t.getTopLeft(find.byType(PrevisaoFechoCartao)).dy,
          lessThan(t.getTopLeft(find.text('Orçamento')).dy),
        );
        expect(
          repo.filtrosCompras,
          contains((periodo: Periodo.ultimos12Meses, lojaId: null)),
        );
      },
    );

    testWidgets('desaparece com outro período', (t) async {
      final hoje = DateTime.now();
      final repo = _EstatisticasPainel(
        dados: _dadosPainel(hoje),
        comprasResposta: _baseRelativa(hoje),
      );
      await _abrirPainel(t, repo);
      expect(find.byType(PrevisaoFechoCartao), findsOneWidget);

      await t.tap(find.text('Este mês'));
      await t.pumpAndSettle();
      await t.tap(find.text('Este ano').last);
      await t.pumpAndSettle();
      expect(find.byType(PrevisaoFechoCartao), findsNothing);
    });

    testWidgets('desaparece com uma loja', (t) async {
      final hoje = DateTime.now();
      final repo = _EstatisticasPainel(
        dados: _dadosPainel(hoje),
        comprasResposta: _baseRelativa(hoje),
      );
      await _abrirPainel(t, repo);
      expect(find.byType(PrevisaoFechoCartao), findsOneWidget);

      await t.tap(find.text('Todas as lojas'));
      await t.pumpAndSettle();
      await t.tap(find.text('Lidl').last);
      await t.pumpAndSettle();
      expect(find.byType(PrevisaoFechoCartao), findsNothing);
    });

    testWidgets('sem base: não aparece e o resto do Painel fica igual', (
      t,
    ) async {
      final hoje = DateTime.now();
      final repo = _EstatisticasPainel(dados: _dadosPainel(hoje));
      await _abrirPainel(t, repo);

      expect(repo.pedidosCompras, 1);
      expect(
        find.descendant(
          of: find.byType(PrevisaoFechoCartao),
          matching: find.byType(Card),
        ),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel(RegExp('^Previsão para o fim de ')),
        findsNothing,
      );
      expect(find.text(formatarCent(12345)), findsOneWidget);
      expect(find.text('Média por compra'), findsOneWidget);
      expect(find.text('Orçamento'), findsOneWidget);
    });

    testWidgets('compras com erro: não aparece, sem mensagem de erro', (
      t,
    ) async {
      final hoje = DateTime.now();
      final repo = _EstatisticasPainel(
        dados: _dadosPainel(hoje),
        erroCompras: true,
      );
      await _abrirPainel(t, repo);

      expect(
        find.descendant(
          of: find.byType(PrevisaoFechoCartao),
          matching: find.byType(Card),
        ),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel(RegExp('^Previsão para o fim de ')),
        findsNothing,
      );
      expect(
        find.text('Sem rede: o histórico precisa do servidor.'),
        findsNothing,
      );
      expect(find.text('Tentar outra vez'), findsNothing);
      expect(find.text(formatarCent(12345)), findsOneWidget);
      expect(find.text('Média por compra'), findsOneWidget);
      expect(find.text('Orçamento'), findsOneWidget);
    });

    testWidgets('Painel da cache: não aparece e compras não é chamado', (
      t,
    ) async {
      final hoje = DateTime.now();
      final repo = _EstatisticasPainel(
        dados: _dadosPainel(hoje),
        guardadoEm: DateTime(2026, 12, 1, 9),
        comprasResposta: _baseRelativa(hoje),
      );
      await _abrirPainel(t, repo);

      expect(repo.pedidosCompras, 0);
      expect(
        find.descendant(
          of: find.byType(PrevisaoFechoCartao),
          matching: find.byType(Card),
        ),
        findsNothing,
      );
      expect(
        find.bySemanticsLabel(RegExp('^Previsão para o fim de ')),
        findsNothing,
      );
      expect(find.textContaining('sem rede'), findsOneWidget);
      expect(find.text('Orçamento'), findsOneWidget);
    });

    group('atualizar com a previsão já visível', () {
      final cartao = find.descendant(
        of: find.byType(PrevisaoFechoCartao),
        matching: find.byType(Card),
      );

      Future<_EstatisticasPainel> abrirComPrevisao(WidgetTester t) async {
        final hoje = DateTime.now();
        final repo = _EstatisticasPainel(
          dados: _dadosPainel(hoje),
          comprasResposta: _baseRelativa(hoje),
        );
        await _abrirPainel(t, repo);
        expect(cartao, findsOneWidget);
        return repo;
      }

      /// O mesmo que puxar para atualizar.
      void puxar(WidgetTester t) => unawaited(
        t.state<RefreshIndicatorState>(find.byType(RefreshIndicator)).show(),
      );

      void restoDoPainelIgual() {
        expect(find.text(formatarCent(12345)), findsOneWidget);
        expect(find.text('Média por compra'), findsOneWidget);
        expect(find.text('Orçamento'), findsOneWidget);
        expect(find.text('Por categoria'), findsOneWidget);
        expect(find.text('Tentar outra vez'), findsNothing);
      }

      testWidgets('com rede: o cartão não desaparece enquanto espera', (
        t,
      ) async {
        final repo = await abrirComPrevisao(t);
        final espera = repo.espera = Completer<void>();
        puxar(t);
        for (var i = 0; i < 20; i++) {
          await t.pump(const Duration(milliseconds: 100));
          expect(cartao, findsOneWidget);
        }
        expect(repo.pedidosCompras, 2);
        espera.complete();
        await t.pumpAndSettle();
        expect(cartao, findsOneWidget);
      });

      testWidgets('sem rede: a previsão antiga sai e o Painel fica', (t) async {
        final repo = await abrirComPrevisao(t);
        repo
          ..guardadoEm = DateTime(2026, 12, 1, 9)
          ..erroCompras = true;
        puxar(t);
        await t.pumpAndSettle();
        expect(repo.filtrosPainel, hasLength(2));
        expect(find.textContaining('sem rede'), findsOneWidget);
        expect(cartao, findsNothing);
        expect(repo.pedidosCompras, 1);
        restoDoPainelIgual();
      });

      testWidgets('a rede falha só nas compras: a previsão antiga sai', (
        t,
      ) async {
        final repo = await abrirComPrevisao(t);
        repo.erroCompras = true;
        puxar(t);
        await t.pumpAndSettle();
        expect(repo.pedidosCompras, greaterThanOrEqualTo(2));
        expect(cartao, findsNothing);
        restoDoPainelIgual();
      });
    });

    testWidgets('invalidar o painelProvider volta a pedir as compras', (
      t,
    ) async {
      final hoje = DateTime.now();
      final repo = _EstatisticasPainel(
        dados: _dadosPainel(hoje),
        comprasResposta: _baseRelativa(hoje),
      );
      await _abrirPainel(t, repo);
      expect(repo.pedidosCompras, 1);

      final container = ProviderScope.containerOf(
        t.element(find.byType(PainelPage)),
      );
      container.invalidate(
        painelProvider((periodo: Periodo.esteMes, lojaId: null)),
      );
      await t.pumpAndSettle();
      expect(repo.pedidosCompras, 2);
    });
  });
}
