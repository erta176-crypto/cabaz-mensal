import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/orcamento.dart';
import 'package:cabaz_mensal/domain/preferencias.dart';
import 'package:cabaz_mensal/features/lista/lista_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const _lidl = Loja(id: 'lidl', slug: 'lidl', nome: 'Lidl');
const _pd = Loja(id: 'pd', slug: 'pingo-doce', nome: 'Pingo Doce');
const _fruta = Categoria(id: 'fruta', nome: 'Fruta', ordem: 1);

const _leite = Artigo(
  id: 'leite',
  nome: 'Leite',
  categoriaId: 'fruta',
  unidade: Unidade.un,
);
const _leiteGordo = Artigo(
  id: 'leite-gordo',
  nome: 'Leite gordo',
  categoriaId: 'fruta',
  unidade: Unidade.un,
);
const _pao = Artigo(
  id: 'pao',
  nome: 'Pão',
  categoriaId: 'fruta',
  unidade: Unidade.un,
);

const _artigos = [_leite, _pao];
const _lojas = [_lidl, _pd];

/// Pão fora da lista, com 3 un habituais.
const _itens = [
  ItemLista(
    id: 'i1',
    lojaId: 'lidl',
    artigoId: 'pao',
    qtdPadrao: 3,
    qtd: 3,
    incluido: false,
  ),
];

final _folha = find.byType(FractionallySizedBox);
Finder naFolha(Finder f) => find.descendant(of: _folha, matching: f);
final _campoTexto = naFolha(find.byKey(const ValueKey('texto-lista')));

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  Future<_ListaFalsa> abrir(
    WidgetTester tester, {
    List<Artigo> artigos = _artigos,
    List<ItemLista> itens = _itens,
    Size tamanho = const Size(500, 1400),
    double escalaTexto = 1,
    Brightness brilho = Brightness.light,
  }) async {
    final lista = _ListaFalsa(itens);
    tester.view.physicalSize = tamanho;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (escalaTexto != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = escalaTexto;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lojasProvider.overrideWith((_) => Stream.value(_lojas)),
          categoriasProvider.overrideWith((_) => Stream.value(const [_fruta])),
          artigosProvider.overrideWith((_) => Stream.value(artigos)),
          aliasesProvider.overrideWith(
            (_) => Stream.value(const <String, List<String>>{}),
          ),
          precosAtuaisProvider.overrideWith(
            (_) => Stream.value(const <PrecoAtual>[]),
          ),
          listaRepositoryProvider.overrideWithValue(lista),
          preferenciasProvider.overrideWith(
            (_) => Stream.value(const Preferencias(lojaId: 'lidl')),
          ),
          estadoSyncProvider.overrideWith(
            (_) => Stream.value(const EstadoSync()),
          ),
          orcamentosProvider.overrideWith(
            (_) => Stream.value(const <Orcamento>[]),
          ),
          painelProvider.overrideWith(
            (_, _) async => ResultadoPainel(
              const DadosPainel(
                totalCent: 0,
                nCompras: 1,
                poupancaCent: 0,
                porMes: [],
                porLoja: [],
                porCategoria: [],
                artigos: [],
              ),
            ),
          ),
        ],
        child: MaterialApp(
          theme: construirTema(brilho, fontesGoogle: false),
          home: const ListaPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return lista;
  }

  Future<void> abrirFolha(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Lista a partir de texto'));
    await tester.pumpAndSettle();
  }

  Future<void> procurar(WidgetTester tester, String texto) async {
    await tester.enterText(_campoTexto, texto);
    await tester.pump();
    await tester.tap(naFolha(find.text('Procurar artigos')));
    await tester.pumpAndSettle();
  }

  testWidgets('o botão abre a folha e "Procurar artigos" começa desligado', (
    tester,
  ) async {
    await abrir(tester);
    await abrirFolha(tester);

    expect(naFolha(find.text('Lista a partir de texto')), findsOneWidget);
    expect(naFolha(find.text('Lidl')), findsWidgets);
    FilledButton botao() => tester.widget<FilledButton>(
      naFolha(find.widgetWithText(FilledButton, 'Procurar artigos')),
    );
    expect(botao().onPressed, isNull);

    await tester.enterText(_campoTexto, '2 leite');
    await tester.pump();
    expect(botao().onPressed, isNotNull);
  });

  testWidgets('"2 leites", "pão" e "xyz": resultados e aviso', (tester) async {
    await abrir(tester);
    await abrirFolha(tester);
    await procurar(tester, '2 leites\npão\nxyz');

    expect(naFolha(find.text('Escreveste: «2 leites»')), findsOneWidget);
    expect(naFolha(find.text('Leite')), findsOneWidget);
    expect(naFolha(find.text('Pão')), findsOneWidget);
    expect(naFolha(find.textContaining('Quantidade: 2 un')), findsOneWidget);
    expect(naFolha(find.textContaining('Quantidade: 3 un')), findsOneWidget);
    expect(naFolha(find.text('Não encontrei «xyz»')), findsOneWidget);
  });

  testWidgets('artigo no carrinho começa desmarcado e diz "no carrinho"', (
    tester,
  ) async {
    await abrir(
      tester,
      itens: const [
        ItemLista(
          id: 'i1',
          lojaId: 'lidl',
          artigoId: 'leite',
          qtdPadrao: 1,
          qtd: 1,
          incluido: true,
          comprado: true,
        ),
      ],
    );
    await abrirFolha(tester);
    await procurar(tester, '2 leite');

    expect(naFolha(find.textContaining('no carrinho: 1 un')), findsOneWidget);
    final caixa = tester.widget<Checkbox>(naFolha(find.byType(Checkbox)));
    expect(caixa.value, isFalse);
  });

  testWidgets('"Alterar" a quantidade marca a linha e diz de que artigo é', (
    tester,
  ) async {
    await abrir(
      tester,
      itens: const [
        ItemLista(
          id: 'i1',
          lojaId: 'lidl',
          artigoId: 'leite',
          qtdPadrao: 1,
          qtd: 1,
          incluido: true,
          comprado: true,
        ),
      ],
    );
    await abrirFolha(tester);
    await procurar(tester, '2 leite');

    expect(
      naFolha(find.bySemanticsLabel('Alterar a quantidade de Leite')),
      findsOneWidget,
    );
    await tester.tap(naFolha(find.text('Alterar')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '4');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final caixa = tester.widget<Checkbox>(naFolha(find.byType(Checkbox)));
    expect(caixa.value, isTrue);
    expect(naFolha(find.text('Juntar 1 à lista')), findsOneWidget);
  });

  testWidgets('escolher outro artigo muda o que é junto', (tester) async {
    final lista = await abrir(
      tester,
      artigos: const [_leite, _leiteGordo, _pao],
    );
    await abrirFolha(tester);
    await procurar(tester, 'leite');

    final dropdown = naFolha(find.byType(DropdownMenu<String>)).last;
    await tester.tap(dropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leite gordo').last);
    await tester.pumpAndSettle();
    await tester.tap(naFolha(find.text('Juntar 1 à lista')));
    await tester.pumpAndSettle();

    expect(lista.chamadas, ['incluir lidl leite-gordo 1']);
  });

  testWidgets('juntar soma as linhas do mesmo artigo', (tester) async {
    final lista = await abrir(tester);
    await abrirFolha(tester);
    await procurar(tester, '2 leite\n1 leite\npão');

    // O botão conta artigos, como a mensagem (revisão do bloco B).
    await tester.tap(naFolha(find.text('Juntar 2 à lista')));
    await tester.pumpAndSettle();

    expect(lista.chamadas, ['incluir lidl leite 3', 'incluir lidl pao 3']);
    expect(find.text('2 artigos juntos à lista.'), findsOneWidget);
  });

  testWidgets('"Anular" repõe o que existia e tira o que era novo', (
    tester,
  ) async {
    final lista = await abrir(tester);
    await abrirFolha(tester);
    await procurar(tester, 'leite\npão');
    await tester.tap(naFolha(find.text('Juntar 2 à lista')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anular'));
    await tester.pumpAndSettle();

    expect(lista.chamadas, contains('repor pao'));
    expect(lista.chamadas, contains('incluido leite false'));
    expect(lista.chamadas, isNot(contains('repor leite')));
  });

  testWidgets('360×640 com letra ×2: a folha não transborda', (tester) async {
    await abrir(tester, tamanho: const Size(360, 640), escalaTexto: 2);
    await abrirFolha(tester);
    await procurar(tester, '2 leite\npão\nxyz');

    expect(naFolha(find.text('Lista a partir de texto')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

/// Lista em memória que só regista as chamadas (o ecrã não precisa de mudar).
class _ListaFalsa implements ListaRepository {
  _ListaFalsa(List<ItemLista> inicial) : _itens = [...inicial];

  final List<ItemLista> _itens;
  final chamadas = <String>[];

  @override
  Stream<List<ItemLista>> observarItens() => Stream.value([..._itens]);

  @override
  Future<void> incluir({
    required String lojaId,
    required String artigoId,
    num? qtd,
  }) async => chamadas.add('incluir $lojaId $artigoId $qtd');

  @override
  Future<void> marcarComprado(ItemLista item, {required bool comprado}) async =>
      chamadas.add('comprado ${item.artigoId} $comprado');

  @override
  Future<void> alterarQtd(ItemLista item, num qtd) async =>
      chamadas.add('qtd ${item.artigoId} $qtd');

  @override
  Future<void> alterarQtdPadrao(ItemLista item, num qtd) async =>
      chamadas.add('padrao ${item.artigoId} $qtd');

  @override
  Future<void> definirIncluido(
    ItemLista item, {
    required bool incluido,
  }) async => chamadas.add('incluido ${item.artigoId} $incluido');

  @override
  Future<void> repor(ItemLista anterior) async =>
      chamadas.add('repor ${anterior.artigoId}');
}
