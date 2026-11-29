import 'package:cabaz_mensal/core/formatos.dart';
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
const _pao = Artigo(
  id: 'pao',
  nome: 'Pão',
  categoriaId: 'fruta',
  unidade: Unidade.un,
);
const _banana = Artigo(
  id: 'banana',
  nome: 'Banana',
  categoriaId: 'fruta',
  unidade: Unidade.kg,
);
const _arroz = Artigo(
  id: 'arroz',
  nome: 'Arroz',
  categoriaId: 'fruta',
  unidade: Unidade.un,
);

const _artigos = [_leite, _pao, _banana, _arroz];
const _lojas = [_lidl, _pd];

/// Janela de 2026-08-01 a 2026-11-30: Leite 5 un, Pão 2 un, Arroz 2 un,
/// Banana 1,6 kg.
const _medias = [
  MediaCompra(artigoId: 'leite', lojaId: 'lidl', meses: 3, media: 4.5),
  MediaCompra(artigoId: 'pao', lojaId: 'lidl', meses: 4, media: 2.25),
  MediaCompra(artigoId: 'banana', lojaId: 'pd', meses: 3, media: 1.641),
  MediaCompra(artigoId: 'arroz', lojaId: 'pd', meses: 2, media: 2.25),
];

/// Pão fora da lista (habitual), Banana no carrinho, Arroz já na lista com
/// 6 un (maior que a sugestão). O Leite não está na lista.
const _itens = [
  ItemLista(
    id: 'i1',
    lojaId: 'lidl',
    artigoId: 'pao',
    qtdPadrao: 1,
    qtd: 1,
    incluido: false,
  ),
  ItemLista(
    id: 'i2',
    lojaId: 'pd',
    artigoId: 'banana',
    qtdPadrao: 1,
    qtd: 1,
    incluido: true,
    comprado: true,
  ),
  ItemLista(
    id: 'i3',
    lojaId: 'pd',
    artigoId: 'arroz',
    qtdPadrao: 6,
    qtd: 6,
    incluido: true,
  ),
];

final _precos = [
  PrecoAtual(
    artigoId: 'leite',
    lojaId: 'lidl',
    precoCent: 99,
    data: DateTime(2026),
  ),
  PrecoAtual(
    artigoId: 'pao',
    lojaId: 'lidl',
    precoCent: 150,
    data: DateTime(2026),
  ),
  PrecoAtual(
    artigoId: 'banana',
    lojaId: 'pd',
    precoCent: 119,
    data: DateTime(2026),
  ),
  PrecoAtual(
    artigoId: 'arroz',
    lojaId: 'pd',
    precoCent: 89,
    data: DateTime(2026),
  ),
];

final _folha = find.byType(FractionallySizedBox);
Finder naFolha(Finder f) => find.descendant(of: _folha, matching: f);

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  Future<_ListaFalsa> abrir(
    WidgetTester tester, {
    List<MediaCompra> medias = _medias,
    Object? erro,
    Size tamanho = const Size(500, 1400),
    Brightness brilho = Brightness.light,
    double escalaTexto = 1,
  }) async {
    final lista = _ListaFalsa(_itens);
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
          artigosProvider.overrideWith((_) => Stream.value(_artigos)),
          precosAtuaisProvider.overrideWith((_) => Stream.value(_precos)),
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
          sugestaoListaProvider.overrideWith(
            (ref) async => erro != null ? throw erro : medias,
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
    await tester.tap(find.byTooltip('Sugerir lista do mês'));
    await tester.pumpAndSettle();
  }

  testWidgets('o ícone abre a folha com as linhas agrupadas pelas 2 lojas', (
    tester,
  ) async {
    await abrir(tester);
    await abrirFolha(tester);

    expect(naFolha(find.text('Sugerir lista do mês')), findsOneWidget);
    expect(
      naFolha(find.text('Média das compras de 20 a 27 dos últimos 4 meses.')),
      findsOneWidget,
    );
    expect(naFolha(find.text('Lidl')), findsOneWidget);
    expect(naFolha(find.text('Pingo Doce')), findsOneWidget);
    for (final nome in ['Leite', 'Pão', 'Arroz', 'Banana']) {
      expect(naFolha(find.text(nome)), findsOneWidget);
    }
  });

  testWidgets('desmarcar um artigo e juntar: só os marcados', (tester) async {
    final lista = await abrir(tester);
    await abrirFolha(tester);

    await tester.tap(naFolha(find.text('Leite')));
    await tester.pump();
    await tester.tap(naFolha(find.text('Juntar à lista')));
    await tester.pumpAndSettle();

    expect(lista.chamadas, ['incluir lidl pao 2']);
    expect(find.text('1 artigo junto à lista.'), findsOneWidget);
  });

  testWidgets('alterar a quantidade no diálogo muda o que é incluído', (
    tester,
  ) async {
    final lista = await abrir(tester);
    await abrirFolha(tester);

    await tester.tap(naFolha(find.widgetWithText(TextButton, '5 un')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '7');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(naFolha(find.text('Juntar à lista')));
    await tester.pumpAndSettle();

    expect(lista.chamadas, contains('incluir lidl leite 7'));
    expect(lista.chamadas, contains('incluir lidl pao 2'));
  });

  testWidgets('artigo já na lista com qtd maior: desmarcado e "na lista"', (
    tester,
  ) async {
    await abrir(tester);
    await abrirFolha(tester);

    expect(naFolha(find.textContaining('na lista: 6 un')), findsOneWidget);
    final caixas = naFolha(find.byType(Checkbox));
    // Ordem das linhas: Leite, Pão, Arroz, Banana.
    expect(tester.widget<Checkbox>(caixas.at(2)).value, isFalse);
  });

  testWidgets('artigo no carrinho: desmarcado e "no carrinho"', (tester) async {
    final lista = await abrir(tester);
    await abrirFolha(tester);

    expect(naFolha(find.textContaining('no carrinho: 1 kg')), findsOneWidget);
    final caixas = naFolha(find.byType(Checkbox));
    expect(tester.widget<Checkbox>(caixas.at(3)).value, isFalse);

    await tester.tap(naFolha(find.text('Banana')));
    await tester.pump();
    await tester.tap(naFolha(find.text('Juntar à lista')));
    await tester.pumpAndSettle();

    expect(lista.chamadas, contains('incluir pd banana 1.6'));
  });

  testWidgets('"Anular" repõe o que existia e tira o que era novo', (
    tester,
  ) async {
    final lista = await abrir(tester);
    await abrirFolha(tester);
    await tester.tap(naFolha(find.text('Juntar à lista')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Anular'));
    await tester.pumpAndSettle();

    expect(lista.chamadas, contains('repor pao'));
    expect(lista.chamadas, contains('incluido leite false'));
    expect(lista.chamadas, isNot(contains('repor leite')));
  });

  testWidgets('erro sem rede: mensagem, sem rodapé e "Tentar de novo"', (
    tester,
  ) async {
    final lista = await abrir(
      tester,
      erro: const ErroDados('Sem rede: a sugestão precisa do servidor.'),
    );
    await abrirFolha(tester);

    expect(
      naFolha(find.text('Sem rede: a sugestão precisa do servidor.')),
      findsOneWidget,
    );
    expect(naFolha(find.text('Tentar de novo')), findsOneWidget);
    expect(naFolha(find.text('Juntar à lista')), findsNothing);
    expect(lista.chamadas, isEmpty);
  });

  testWidgets('vazio: a mensagem de nada a sugerir', (tester) async {
    await abrir(tester, medias: const []);
    await abrirFolha(tester);

    expect(
      naFolha(
        find.text(
          'Nada a sugerir: nenhum artigo foi comprado entre os dias 20 e 27 '
          'em pelo menos 2 dos últimos 4 meses.',
        ),
      ),
      findsOneWidget,
    );
    expect(naFolha(find.text('Juntar à lista')), findsNothing);
  });

  testWidgets('360×760 com letra ×2: abre e percorre sem transbordos', (
    tester,
  ) async {
    await abrir(tester, tamanho: const Size(360, 760), escalaTexto: 2);
    await abrirFolha(tester);

    expect(naFolha(find.text('Sugerir lista do mês')), findsOneWidget);
    await tester.drag(naFolha(find.byType(ListView)), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tema escuro: abre sem exceções e o rodapé usa o colorScheme', (
    tester,
  ) async {
    await abrir(tester, brilho: Brightness.dark);
    await abrirFolha(tester);

    final rodape = naFolha(find.textContaining('estimado'));
    expect(rodape, findsOneWidget);
    final texto = tester.widget<Text>(rodape);
    final cor = Theme.of(tester.element(rodape)).colorScheme.onSurface;
    expect(texto.style?.color, cor);
    expect(tester.takeException(), isNull);
  });

  testWidgets('o rodapé muda o número e o estimado ao desmarcar', (
    tester,
  ) async {
    await abrir(tester);
    await abrirFolha(tester);

    expect(
      naFolha(find.text('2 artigos · estimado ${formatarCent(795)}')),
      findsOneWidget,
    );
    await tester.tap(naFolha(find.text('Leite')));
    await tester.pump();
    expect(
      naFolha(find.text('1 artigo · estimado ${formatarCent(300)}')),
      findsOneWidget,
    );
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
