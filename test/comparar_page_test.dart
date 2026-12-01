import 'dart:async';

import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/medida.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/produto_online.dart';
import 'package:cabaz_mensal/features/artigos/ver_artigo.dart';
import 'package:cabaz_mensal/features/comparar/comparar_page.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

final _hoje = DateTime.now();
// Data de calendário de 30 dias atrás (conta).
final _ha30Dias = DateTime(_hoje.year, _hoje.month, _hoje.day - 30);

const _lojas = [
  Loja(id: 'l1', slug: 'pingo-doce', nome: 'Pingo Doce'),
  Loja(id: 'l2', slug: 'lidl', nome: 'Lidl'),
];

final _artigos = [
  _artigo('a1', 'Atum em azeite (pack 4)'),
  _artigo('a2', 'Atum em óleo Pingo Doce 85 g'),
  _artigo('a3', 'Filetes de atum ao natural Pingo Doce 85 g'),
  _artigo('b1', 'Banana', unidade: Unidade.kg),
  _artigo('b2', 'Banana da Madeira', unidade: Unidade.kg),
  _artigo('m1', 'Molho bechamel 200 ml'),
];

final _registos = [
  _registo('r1', 'a1', 'l2', DateTime(2024, 9, 22), 379),
  _registo('r2', 'a2', 'l1', DateTime(2025, 6, 8), 93),
  _registo(
    'r3',
    'a3',
    'l1',
    DateTime(2025, 12, 26),
    179,
    texto: 'FIL ATUM NAT PD85G',
  ),
  _registo('r4', 'b1', 'l1', _ha30Dias, 119),
  _registo('r5', 'b2', 'l2', _ha30Dias, 150),
  _registo('r6', 'm1', 'l1', _ha30Dias, 89),
];

final _online = [
  _produtoOnline(
    'Atum Posta em Óleo',
    99,
    medida: '0.085 Kg | 11,65 €/Kg',
    promocao: 'Promoção até 30/11',
  ),
  _produtoOnline('Banana Bio', 149, porKg: true),
  _produtoOnline(
    'Molho bechamel',
    89,
    medida: '0.2 L | 4,45 €/L',
    desatualizado: true,
  ),
];

Artigo _artigo(String id, String nome, {Unidade unidade = Unidade.un}) =>
    Artigo(id: id, nome: nome, categoriaId: null, unidade: unidade);

RegistoPreco _registo(
  String id,
  String artigoId,
  String lojaId,
  DateTime data,
  int precoCent, {
  String? texto,
}) => RegistoPreco(
  id: id,
  artigoId: artigoId,
  lojaId: lojaId,
  data: data,
  precoCent: precoCent,
  origem: OrigemPreco.manual,
  texto: texto,
);

ProdutoOnline _produtoOnline(
  String nome,
  int precoCent, {
  bool porKg = false,
  String? medida,
  bool desatualizado = false,
  String? promocao,
}) => ProdutoOnline(
  cadeia: 'pingo-doce',
  codigo: 'c-$nome',
  nome: nome,
  precoCent: precoCent,
  porKg: porKg,
  medida: medida,
  promocao: promocao,
  obtidoEm: DateTime.now(),
  desatualizado: desatualizado,
);

/// App com a shell e o menu lateral reais, com a rota /comparar a mostrar a
/// [CompararPage] e as outras destinos com páginas falsas.
Widget _appComMenu() {
  final router = GoRouter(
    initialLocation: '/lista',
    routes: [
      ShellRoute(
        builder: (_, estado, filho) =>
            AppShell(localizacao: estado.matchedLocation, child: filho),
        routes: [
          for (final d in destinos)
            GoRoute(
              path: d.caminho,
              builder: (_, _) => d.caminho == '/comparar'
                  ? const CompararPage()
                  : Pagina(
                      titulo: d.rotuloCurto,
                      corpo: Text('pagina ${d.caminho}'),
                    ),
            ),
        ],
      ),
    ],
  );
  return MaterialApp.router(
    theme: construirTema(Brightness.light, fontesGoogle: false),
    routerConfig: router,
  );
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  Future<void> abrir(
    WidgetTester tester, {
    Brightness brilho = Brightness.light,
    Size tamanho = const Size(500, 1200),
    double letra = 1,
    Future<List<ProdutoOnline>> Function()? online,
    Widget? app,
  }) async {
    tester.view.physicalSize = tamanho;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    if (letra != 1) {
      tester.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    }
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          lojasProvider.overrideWith((_) => Stream.value(_lojas)),
          categoriasProvider.overrideWith((_) => Stream.value(const [])),
          artigosProvider.overrideWith((_) => Stream.value(_artigos)),
          precosAtuaisProvider.overrideWith(
            (_) => Stream.value(const <PrecoAtual>[]),
          ),
          ultimosRegistosProvider.overrideWith((_) => Stream.value(_registos)),
          produtosOnlineProvider.overrideWith(
            (_) => online == null ? Future.value(_online) : online(),
          ),
          registosPrecoProvider.overrideWith((_, _) => Stream.value(_registos)),
        ],
        child:
            app ??
            MaterialApp(
              theme: construirTema(brilho, fontesGoogle: false),
              home: const CompararPage(),
            ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pesquisar(WidgetTester tester, String texto) async {
    await tester.enterText(find.byType(TextField), texto);
    await tester.pump();
  }

  testWidgets('o menu lateral abre o ecrã Comparar', (tester) async {
    await abrir(tester, tamanho: const Size(400, 900), app: _appComMenu());
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comparar preços'));
    await tester.pumpAndSettle();
    expect(
      find.text('Escreve o nome de um produto, por exemplo atum.'),
      findsOneWidget,
    );
  });

  testWidgets('sem pesquisa mostra a dica', (tester) async {
    await abrir(tester);
    expect(
      find.text('Escreve o nome de um produto, por exemplo atum.'),
      findsOneWidget,
    );

    await pesquisar(tester, 'a');
    await tester.pumpAndSettle();
    expect(
      find.text('Escreve o nome de um produto, por exemplo atum.'),
      findsOneWidget,
    );
  });

  testWidgets('sem resultados mostra a pesquisa', (tester) async {
    await abrir(tester);
    await pesquisar(tester, 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('Nada encontrado para "zzz".'), findsOneWidget);
  });

  testWidgets('"atum": secções Por kg e Por unidade, a ordem e o antigo', (
    tester,
  ) async {
    await abrir(tester);
    await pesquisar(tester, 'atum');
    await tester.pumpAndSettle();

    expect(find.text('Por kg'), findsOneWidget);
    expect(find.text('Por litro'), findsNothing);
    expect(find.text('Por unidade'), findsOneWidget);

    // Kg: o online (o único que conta) em primeiro, os meus antigos depois,
    // por preço.
    double y(String texto) => tester.getCenter(find.text(texto)).dy;
    expect(
      y('Atum Posta em Óleo'),
      lessThan(y('Atum em óleo Pingo Doce 85 g')),
    );
    expect(
      y('Atum em óleo Pingo Doce 85 g'),
      lessThan(y('Filetes de atum ao natural Pingo Doce 85 g')),
    );
    // Só um conta: não há "Mais barata".
    expect(find.textContaining('Mais barata'), findsNothing);
    // Os três registos são antigos (Q3 A) e dizem-no no subtítulo.
    expect(find.textContaining(' · antigo'), findsNWidgets(3));
    // A promoção aparece só no online que a tem; sem promoção nem
    // percentagem não sai texto a mais (bug: " · null · +null %").
    expect(find.textContaining(' · Promoção até 30/11'), findsOneWidget);
    expect(find.textContaining('null'), findsNothing);
    // O preço pago aparece por baixo do preço da escala (o espaço antes do
    // € é um espaço não separável, por isso os textos esperados saem das
    // funções de formato).
    expect(find.text(formatarCent(99)), findsOneWidget);
    expect(find.text(formatarPorMedida(1165, TipoMedida.g)), findsOneWidget);
  });

  testWidgets('"banana": a mais barata e o +N % com 3 que contam', (
    tester,
  ) async {
    await abrir(tester);
    await pesquisar(tester, 'banana');
    await tester.pumpAndSettle();

    expect(find.text('Por kg'), findsOneWidget);
    // A minha a 1,19 € é a mais barata; a online e a do Lidl ficam acima.
    expect(find.textContaining('Mais barata'), findsOneWidget);
    expect(find.textContaining('online · hoje'), findsOneWidget);
    expect(find.textContaining('+25 %'), findsOneWidget);
    expect(find.textContaining('+26 %'), findsOneWidget);
  });

  testWidgets('"molho": o desatualizado fica no fim com o texto certo', (
    tester,
  ) async {
    await abrir(tester);
    await pesquisar(tester, 'molho');
    await tester.pumpAndSettle();

    expect(find.text('Por litro'), findsOneWidget);
    expect(find.textContaining(' · desatualizado'), findsOneWidget);
    // O meu (que conta) fica à frente do online desatualizado.
    expect(
      tester.getCenter(find.text('Molho bechamel 200 ml')).dy,
      lessThan(tester.getCenter(find.text('Molho bechamel')).dy),
    );
  });

  testWidgets('online com erro: os meus preços e a mensagem', (tester) async {
    await abrir(
      tester,
      online: () =>
          Future.error(const ErroDados('Sem rede: sem os preços online.')),
    );
    await pesquisar(tester, 'banana');
    await tester.pumpAndSettle();

    expect(find.text('Sem rede: sem os preços online.'), findsOneWidget);
    expect(find.textContaining('Mais barata'), findsOneWidget);
    expect(find.textContaining(' · online · '), findsNothing);
  });

  testWidgets('online a carregar: os meus preços e a linha a dizer', (
    tester,
  ) async {
    await abrir(tester, online: () => Completer<List<ProdutoOnline>>().future);
    await pesquisar(tester, 'banana');
    await tester.pumpAndSettle();

    expect(find.text('A procurar preços online…'), findsOneWidget);
    expect(find.textContaining('Mais barata'), findsOneWidget);
  });

  testWidgets('tocar numa oferta minha abre o Ver artigo', (tester) async {
    await abrir(tester);
    await pesquisar(tester, 'banana');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Banana'));
    await tester.pumpAndSettle();
    expect(find.byType(DialogoVerArtigo), findsOneWidget);
  });

  testWidgets('360×760 com letra ×2: sem transbordos', (tester) async {
    await abrir(tester, tamanho: const Size(360, 760), letra: 2);
    await pesquisar(tester, 'atum');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('tema escuro: sem exceções', (tester) async {
    await abrir(tester, brilho: Brightness.dark);
    await pesquisar(tester, 'atum');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  group('semântica das linhas (TalkBack)', () {
    testWidgets('"banana": cada linha é um só nó, com o nome, o subtítulo '
        'e o preço', (tester) async {
      await abrir(tester);
      await pesquisar(tester, 'banana');
      await tester.pumpAndSettle();

      final minha = tester.getSemantics(find.text('Banana'));
      expect(minha.label, contains('Banana'));
      expect(minha.label, contains('Mais barata'));
      expect(minha.label, contains(formatarPorMedida(119, TipoMedida.g)));
      expect(
        tester.getSemantics(find.text(formatarPorMedida(119, TipoMedida.g))).id,
        minha.id,
      );
      expect(minha.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);

      final online = tester.getSemantics(find.text('Banana Bio'));
      expect(online.label, contains('online · hoje'));
      expect(online.label, contains('+25 %'));
      expect(online.label, contains(formatarPorMedida(149, TipoMedida.g)));
      expect(online.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
      expect(online.id, isNot(minha.id));
    });

    testWidgets('"atum": o preço pago fica no mesmo nó da linha', (
      tester,
    ) async {
      await abrir(tester);
      await pesquisar(tester, 'atum');
      await tester.pumpAndSettle();

      final no = tester.getSemantics(find.text('Atum Posta em Óleo'));
      expect(no.label, contains('Promoção até 30/11'));
      expect(no.label, contains(formatarPorMedida(1165, TipoMedida.g)));
      expect(no.label, contains(formatarCent(99)));
      expect(tester.getSemantics(find.text(formatarCent(99))).id, no.id);
    });
  });
}
