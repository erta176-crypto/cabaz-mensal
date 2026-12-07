import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/produto_online.dart';
import 'package:cabaz_mensal/features/historico/detalhe_compra.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const _lojas = [
  Loja(id: 'l1', slug: 'continente', nome: 'Continente'),
  Loja(id: 'l2', slug: 'lidl', nome: 'Lidl'),
];
const _artigos = [
  Artigo(id: 'a1', nome: 'Leite', categoriaId: null, unidade: Unidade.un),
  Artigo(id: 'a2', nome: 'Arroz', categoriaId: null, unidade: Unidade.un),
];

final _compra = CompraResumo(
  id: 'c1',
  lojaId: 'l1',
  data: DateTime(2026, 10, 20),
  local: 'Alvalade',
  totalCent: 412,
  poupancaCent: 50,
  origem: 'talao',
  rever: true,
  nLinhas: 3,
);

const _linhas = [
  LinhaCompra(
    id: 'x1',
    compraId: 'c1',
    artigoId: 'a1',
    textoOriginal: 'LEITE UHT MG',
    quantidade: 2,
    pesoG: null,
    precoUnitCent: 80,
    brutoCent: 160,
    descontoCent: 0,
    pagoCent: 160,
  ),
  LinhaCompra(
    id: 'x2',
    compraId: 'c1',
    artigoId: null,
    textoOriginal: 'BANANA',
    quantidade: null,
    pesoG: 794,
    precoUnitCent: 129,
    brutoCent: 102,
    descontoCent: 0,
    pagoCent: 102,
  ),
  LinhaCompra(
    id: 'x3',
    compraId: 'c1',
    artigoId: null,
    textoOriginal: 'CAFE',
    quantidade: 1,
    pesoG: null,
    precoUnitCent: 200,
    brutoCent: 200,
    descontoCent: 50,
    pagoCent: 150,
  ),
];

/// Compra com um "bom preço", um "mais caro" e uma linha sem base.
final _compraAnalise = CompraResumo(
  id: 'c2',
  lojaId: 'l1',
  data: DateTime(2026, 10, 20),
  totalCent: 231,
  poupancaCent: 50,
  origem: 'talao',
  rever: false,
  nLinhas: 3,
);

const _linhasAnalise = [
  LinhaCompra(
    id: 'y1',
    compraId: 'c2',
    artigoId: 'a1',
    textoOriginal: 'LEITE UHT MG',
    quantidade: 1,
    pesoG: null,
    precoUnitCent: 100,
    brutoCent: 100,
    descontoCent: 0,
    pagoCent: 100,
  ),
  LinhaCompra(
    id: 'y2',
    compraId: 'c2',
    artigoId: 'a2',
    textoOriginal: 'ARROZ',
    quantidade: 1,
    pesoG: null,
    precoUnitCent: 106,
    brutoCent: 106,
    descontoCent: 0,
    pagoCent: 106,
  ),
  LinhaCompra(
    id: 'y3',
    compraId: 'c2',
    artigoId: null,
    textoOriginal: 'BANANA',
    quantidade: null,
    pesoG: 500,
    precoUnitCent: 50,
    brutoCent: 25,
    descontoCent: 0,
    pagoCent: 25,
  ),
];

RegistoPreco _registo(
  String id,
  String artigoId,
  String lojaId,
  DateTime data,
  int precoCent,
) => RegistoPreco(
  id: id,
  artigoId: artigoId,
  lojaId: lojaId,
  data: data,
  precoCent: precoCent,
  origem: OrigemPreco.talao,
);

final _registosAnalise = {
  'a1': [
    _registo('r1', 'a1', 'l1', DateTime(2026, 8, 1), 120),
    _registo('r2', 'a1', 'l1', DateTime(2026, 9, 1), 150),
  ],
  'a2': [
    _registo('r3', 'a2', 'l2', DateTime(2026, 9, 1), 100),
    _registo('r4', 'a2', 'l1', DateTime(2026, 10, 1), 120),
  ],
};

String get _textoCaroArroz =>
    'Mais caro +6 % · mais baixo: ${formatarCent(100)} no Lidl a '
    '${formatarData(DateTime(2026, 9, 1))}';

class _Estatisticas implements EstatisticasRepository {
  _Estatisticas(this._linhasCompra);

  final List<LinhaCompra> _linhasCompra;

  @override
  Future<ResultadoPainel> painel(FiltroCompras filtro, {DateTime? hoje}) =>
      throw UnimplementedError();

  @override
  Future<List<CompraResumo>> compras(
    FiltroCompras filtro, {
    List<String>? artigoIds,
    String? texto,
    DateTime? hoje,
  }) async => const [];

  @override
  Future<List<LinhaCompra>> linhas(String compraId) async => _linhasCompra;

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

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  Future<void> abrir(
    WidgetTester t, {
    CompraResumo? compra,
    List<LinhaCompra> linhas = _linhas,
    List<Artigo> artigos = _artigos,
    Map<String, List<RegistoPreco>> registos = const {},
    Brightness brilho = Brightness.light,
    Size tamanho = const Size(500, 1600),
    bool semRede = false,
  }) async {
    t.view.physicalSize = tamanho;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          estatisticasRepositoryProvider.overrideWithValue(
            _Estatisticas(linhas),
          ),
          lojasProvider.overrideWith((_) => Stream.value(_lojas)),
          artigosProvider.overrideWith((_) => Stream.value(artigos)),
          registosPrecoProvider.overrideWith(
            (_, artigoId) => Stream.value(registos[artigoId] ?? const []),
          ),
          if (semRede)
            linhasCompraProvider.overrideWith(
              (_, _) => Future.error('Sem rede'),
            ),
        ],
        child: MaterialApp(
          theme: construirTema(brilho, fontesGoogle: false),
          home: DetalheCompraPage(compra: compra ?? _compra),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> abrirAnalise(
    WidgetTester t, {
    Map<String, List<RegistoPreco>>? registos,
    Brightness brilho = Brightness.light,
    Size tamanho = const Size(500, 1600),
  }) => abrir(
    t,
    compra: _compraAnalise,
    linhas: _linhasAnalise,
    registos: registos ?? _registosAnalise,
    brilho: brilho,
    tamanho: tamanho,
  );

  testWidgets('sem rede, a poupança continua à vista', (t) async {
    await abrir(t, semRede: true);

    expect(find.text('Sem rede'), findsOneWidget);
    expect(
      find.text('Poupaste ${formatarCent(50)} em descontos'),
      findsOneWidget,
    );
  });

  testWidgets('cabeçalho, linhas, peso, desconto e soma', (t) async {
    await abrir(t);

    expect(find.text('Talão'), findsOneWidget);
    expect(find.text('A soma das linhas não bate com o total'), findsOneWidget);
    // Nome do artigo e, por baixo, o texto do talão.
    expect(find.text('Leite'), findsOneWidget);
    expect(find.text('LEITE UHT MG'), findsOneWidget);
    // Sem artigo: o texto do talão é o título.
    expect(find.text('BANANA'), findsOneWidget);
    expect(find.text('0,794 kg · ${formatarCent(129)}/kg'), findsOneWidget);
    expect(find.text('2 un · ${formatarCent(80)}'), findsOneWidget);
    expect(find.text('-${formatarCent(50)}'), findsOneWidget);
    expect(
      find.text('Soma das linhas: ${formatarCent(160 + 102 + 150)}'),
      findsOneWidget,
    );
  });

  testWidgets('linha com desconto diz "Bom preço com desconto"', (t) async {
    const tomate = Artigo(
      id: 'a3',
      nome: 'Tomate cherry 500 g',
      categoriaId: null,
      unidade: Unidade.un,
    );
    final compra = CompraResumo(
      id: 'c3',
      lojaId: 'l1',
      data: DateTime(2026, 10, 20),
      totalCent: 179,
      poupancaCent: 70,
      origem: 'talao',
      rever: false,
      nLinhas: 1,
    );
    const linhas = [
      LinhaCompra(
        id: 'z1',
        compraId: 'c3',
        artigoId: 'a3',
        textoOriginal: 'TOMATE CHERRY 500 G',
        quantidade: 1,
        pesoG: null,
        precoUnitCent: 249,
        brutoCent: 249,
        descontoCent: 70,
        pagoCent: 179,
      ),
    ];
    final registos = {
      'a3': [
        _registo('r5', 'a3', 'l1', DateTime(2026, 9, 19), 225),
        _registo('r6', 'a3', 'l1', DateTime(2026, 8, 19), 230),
      ],
    };

    await abrir(
      t,
      compra: compra,
      linhas: linhas,
      artigos: const [tomate],
      registos: registos,
    );

    expect(
      find.text('Bom preço com desconto · o mais baixo em 6 meses'),
      findsOneWidget,
    );
  });

  testWidgets('marca o bom preço e o mais caro, com o resumo', (t) async {
    await abrirAnalise(t);

    expect(find.text('Bom preço · o mais baixo em 6 meses'), findsOneWidget);
    expect(find.text(_textoCaroArroz), findsOneWidget);
    expect(find.text('Bom preço em 1 de 2 artigos'), findsOneWidget);
    expect(find.text('Mais caro em 1'), findsOneWidget);
    expect(
      find.text('Poupaste ${formatarCent(50)} em descontos'),
      findsOneWidget,
    );
  });

  testWidgets('linha sem base não leva etiqueta', (t) async {
    await abrirAnalise(t);

    final no = t.getSemantics(find.text('BANANA'));
    expect(no.label, isNot(contains('Bom preço')));
    expect(no.label, isNot(contains('Mais caro')));
    // Só a linha do leite e a do arroz levam estado.
    expect(find.textContaining('Bom preço ·'), findsOneWidget);
    expect(find.textContaining('Mais caro +'), findsOneWidget);
  });

  testWidgets('sem registos: resumo "ainda sem preços" e sem filtro', (
    t,
  ) async {
    await abrirAnalise(t, registos: const {});

    expect(
      find.text('Ainda sem preços anteriores para comparar.'),
      findsOneWidget,
    );
    expect(find.text('Mostrar'), findsNothing);
    expect(find.textContaining('Bom preço em'), findsNothing);
  });

  testWidgets('filtro "Mais caro" esconde as outras e não muda a soma', (
    t,
  ) async {
    await abrirAnalise(t);

    expect(find.text('Leite'), findsOneWidget);
    expect(find.text('BANANA'), findsOneWidget);

    await t.tap(find.text('Todos (3)'));
    await t.pumpAndSettle();
    await t.tap(find.text('Mais caro (1)'));
    await t.pumpAndSettle();

    expect(find.text('Arroz'), findsOneWidget);
    expect(find.text('Leite'), findsNothing);
    expect(find.text('BANANA'), findsNothing);
    expect(
      find.text('Soma das linhas: ${formatarCent(100 + 106 + 25)}'),
      findsOneWidget,
    );
  });

  testWidgets('a linha é um só nó com o nome, o valor e o estado', (t) async {
    await abrirAnalise(t);

    final no = t.getSemantics(find.text('Arroz'));
    expect(no.label, contains('Arroz'));
    expect(no.label, contains(formatarCent(106)));
    expect(no.label, contains('Mais caro +6 %'));
    expect(t.getSemantics(find.text(_textoCaroArroz)).id, no.id);
  });

  testWidgets('tema escuro a 900 px sem transbordos', (t) async {
    await abrirAnalise(
      t,
      brilho: Brightness.dark,
      tamanho: const Size(900, 1400),
    );

    expect(t.takeException(), isNull);
    expect(find.text('Bom preço em 1 de 2 artigos'), findsOneWidget);
    expect(find.text(_textoCaroArroz), findsOneWidget);
  });
}
