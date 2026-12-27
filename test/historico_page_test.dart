import 'dart:io';

import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/produto_online.dart';
import 'package:cabaz_mensal/features/historico/detalhe_compra.dart';
import 'package:cabaz_mensal/features/historico/grafico_historico.dart';
import 'package:cabaz_mensal/features/historico/historico_page.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'palavras.dart';

const _lojas = [
  Loja(id: 'l1', slug: 'continente', nome: 'Continente', cor: '#eb6834'),
  Loja(id: 'l2', slug: 'lidl', nome: 'Lidl'),
];
const _artigos = [
  Artigo(id: 'm1', nome: 'Maçã', categoriaId: null, unidade: Unidade.kg),
];

CompraResumo _compra(
  String id,
  String loja,
  DateTime data,
  int cent, {
  String? local,
  int poupanca = 0,
  String origem = 'talao',
  bool espera = false,
}) => CompraResumo(
  id: id,
  lojaId: loja,
  data: data,
  local: local,
  totalCent: cent,
  poupancaCent: poupanca,
  origem: origem,
  rever: false,
  nLinhas: 3,
  esperaTalao: espera,
);

final _compras = [
  _compra('c1', 'l1', DateTime(2026, 10, 20), 4000),
  _compra('c2', 'l2', DateTime(2026, 10, 5), 1500),
  _compra('c3', 'l1', DateTime(2026, 9, 28), 2000),
];

class _EstatisticasFalsas implements EstatisticasRepository {
  _EstatisticasFalsas(this.resposta);

  Future<List<CompraResumo>> Function() resposta;
  final pedidos =
      <({FiltroCompras filtro, List<String>? ids, String? texto})>[];

  @override
  Future<ResultadoPainel> painel(FiltroCompras filtro, {DateTime? hoje}) =>
      throw UnimplementedError();

  @override
  Future<List<CompraResumo>> compras(
    FiltroCompras filtro, {
    List<String>? artigoIds,
    String? texto,
    DateTime? hoje,
  }) {
    pedidos.add((filtro: filtro, ids: artigoIds, texto: texto));
    return resposta();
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

/// Só o que o Histórico usa para eliminar e repor talões (Fase 15).
class _Dados implements DadosRepository {
  final eliminadas = <String>{};
  final pedidos = <String>[];
  bool semRede = false;

  @override
  Future<void> eliminarCompra(String id) async {
    if (semRede) {
      throw const ErroDados('Sem rede: liga-te para eliminar o talão.');
    }
    pedidos.add('eliminar $id');
    eliminadas.add(id);
  }

  @override
  Future<void> reporCompra(String id) async {
    pedidos.add('repor $id');
    eliminadas.remove(id);
  }

  /// Compras marcadas como à espera (id → último valor pedido).
  final espera = <String, bool>{};

  @override
  Future<void> definirEsperaTalao(String id, bool valor) async {
    if (semRede) {
      throw const ErroDados('Sem rede: liga-te para alterar a compra.');
    }
    pedidos.add('espera $id $valor');
    espera[id] = valor;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  Future<void> abrir(
    WidgetTester t,
    _EstatisticasFalsas repo, {
    double largura = 400,
    double altura = 1600,
    double menu = 0,
    _Dados? dados,
    double letra = 1,
    bool amplo = false,
    Brightness brilho = Brightness.light,
  }) async {
    t.view.physicalSize = Size(largura, altura);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final ecra = Row(
      children: [
        SizedBox(width: menu),
        const Expanded(child: HistoricoPage()),
      ],
    );
    // [menu] simula o menu fixo do ecrã largo, ao lado da página.
    final home = amplo
        ? Builder(
            builder: (context) => MediaQuery.applyTextStyleOverrides(
              lineHeightScaleFactorOverride: 1.5,
              letterSpacingOverride: 1.5,
              wordSpacingOverride: 3,
              paragraphSpacingOverride: null,
              child: ecra,
            ),
          )
        : ecra;
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          estatisticasRepositoryProvider.overrideWithValue(repo),
          lojasProvider.overrideWith((_) => Stream.value(_lojas)),
          artigosProvider.overrideWith((_) => Stream.value(_artigos)),
          aliasesProvider.overrideWith((_) => Stream.value(const {})),
          if (dados != null) dadosRepositoryProvider.overrideWithValue(dados),
        ],
        child: MaterialApp(
          theme: construirTema(brilho, fontesGoogle: false),
          home: home,
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  testWidgets('no escuro, os grupos por mês têm contorno (0024)', (t) async {
    final repo = _EstatisticasFalsas(() async => _compras);
    await abrir(t, repo, brilho: Brightness.dark);

    final decorado = t.widget<DecoratedSliver>(
      find.byType(DecoratedSliver).first,
    );
    final decoracao = decorado.decoration as BoxDecoration;
    expect(decoracao.border, Border.all(color: Cores.contornoCartaoEscuro));
  });

  testWidgets('no claro, os grupos por mês não têm contorno', (t) async {
    final repo = _EstatisticasFalsas(() async => _compras);
    await abrir(t, repo);

    final decorado = t.widget<DecoratedSliver>(
      find.byType(DecoratedSliver).first,
    );
    final decoracao = decorado.decoration as BoxDecoration;
    expect(decoracao.border, isNull);
  });

  testWidgets('agrupa por mês com o cabeçalho certo', (t) async {
    final repo = _EstatisticasFalsas(() async => _compras);
    await abrir(t, repo);
    expect(repo.pedidos.single.filtro, (
      periodo: Periodo.ultimos12Meses,
      lojaId: null,
    ));
    // Cabeçalho do mês num cartão: mês (sem o ano, se é este ano), nº de
    // compras por baixo e o total à direita.
    Finder cartaoDoMes(String mes) =>
        find.ancestor(of: find.text(mes), matching: find.byType(Row));
    final mesOutubro = DateTime.now().year == 2026
        ? 'outubro'
        : 'outubro de 2026';
    final mesSetembro = DateTime.now().year == 2026
        ? 'setembro'
        : 'setembro de 2026';
    expect(
      find.descendant(
        of: cartaoDoMes(mesOutubro).first,
        matching: find.text(formatarCent(5500)),
      ),
      findsOneWidget,
    );
    expect(find.text('2 compras'), findsOneWidget);
    expect(find.text(mesSetembro), findsOneWidget);
    expect(find.text('1 compra'), findsOneWidget);
    expect(find.text('Lidl'), findsWidgets);
  });

  Future<void> abrirPesquisa(WidgetTester t) async {
    await t.tap(find.byTooltip('Pesquisar'));
    await t.pumpAndSettle();
  }

  testWidgets('a pesquisa está atrás da lupa; fechar limpa a pesquisa', (
    t,
  ) async {
    final repo = _EstatisticasFalsas(() async => _compras);
    await abrir(t, repo);
    expect(find.byType(TextField), findsNothing);
    await abrirPesquisa(t);
    expect(find.byType(TextField), findsOneWidget);
    await t.enterText(find.byType(TextField), 'maca');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    expect(repo.pedidos.last.texto, 'maca');

    await t.tap(find.byTooltip('Fechar a pesquisa'));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(repo.pedidos.last.texto, isNull);
  });

  testWidgets('escrever "maca" e esperar 400 ms envia o id da Maçã', (t) async {
    final repo = _EstatisticasFalsas(() async => _compras);
    await abrir(t, repo);
    await abrirPesquisa(t);
    await t.enterText(find.byType(TextField), 'maca');
    await t.pump(const Duration(milliseconds: 300));
    expect(repo.pedidos, hasLength(1));
    await t.pump(const Duration(milliseconds: 150));
    await t.pumpAndSettle();
    expect(repo.pedidos.last.ids, ['m1']);
    expect(repo.pedidos.last.texto, 'maca');
  });

  testWidgets('sem resultados com pesquisa', (t) async {
    final repo = _EstatisticasFalsas(() async => const []);
    await abrir(t, repo);
    expect(find.text('Não há compras neste período.'), findsOneWidget);
    await abrirPesquisa(t);
    await t.enterText(find.byType(TextField), 'xyz');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    expect(find.text('Nenhuma compra encontrada.'), findsOneWidget);
  });

  testWidgets('a 400 px tocar numa compra abre o DetalheCompraPage', (t) async {
    await abrir(t, _EstatisticasFalsas(() async => _compras));
    await t.tap(find.text(formatarCent(1500)));
    await t.pumpAndSettle();
    expect(find.byType(DetalheCompraPage), findsOneWidget);
  });

  testWidgets('a 1000 px o detalhe aparece ao lado', (t) async {
    await abrir(t, _EstatisticasFalsas(() async => _compras), largura: 1000);
    await t.tap(find.text(formatarCent(1500)));
    await t.pumpAndSettle();
    expect(find.byType(DetalheCompraPage), findsNothing);
    expect(find.byType(DetalheCompra), findsOneWidget);
    expect(find.byType(HistoricoPage), findsOneWidget);
  });

  testWidgets('ecrã estreito: as linhas não têm estado de seleção', (t) async {
    await abrir(t, _EstatisticasFalsas(() async => _compras));
    for (final valor in [1500, 4000]) {
      final sem = t.widget<Semantics>(
        find.ancestor(
          of: find.text(formatarCent(valor)),
          matching: find.byWidgetPredicate(
            (w) => w is Semantics && w.child is Material,
          ),
        ),
      );
      expect(sem.properties.selected, isNull, reason: '$valor');
    }
  });

  testWidgets('a 1000 px a compra aberta tem contorno e é selecionada', (
    t,
  ) async {
    await abrir(t, _EstatisticasFalsas(() async => _compras), largura: 1000);
    await t.tap(find.text(formatarCent(1500)));
    await t.pumpAndSettle();

    final esquema = construirTema(
      Brightness.light,
      fontesGoogle: false,
    ).colorScheme;
    final semAberta = t.widget<Semantics>(
      find.ancestor(
        of: find.text(formatarCent(1500)),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.selected == true,
        ),
      ),
    );
    final materialAberto = semAberta.child! as Material;
    expect(materialAberto.color, esquema.secondaryContainer);
    final forma = materialAberto.shape! as RoundedRectangleBorder;
    expect(forma.side.color, esquema.primary);
    expect(forma.side.width, 2);

    // A compra que não está aberta não é selecionada nem tem contorno.
    expect(
      find.ancestor(
        of: find.text(formatarCent(4000)),
        matching: find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.selected == true,
        ),
      ),
      findsNothing,
    );
    final semFechada = t.widget<Semantics>(
      find.ancestor(
        of: find.text(formatarCent(4000)),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.selected == false &&
              w.child is Material &&
              (w.child! as Material).color == Colors.transparent,
        ),
      ),
    );
    expect((semFechada.child! as Material).shape, isNull);
  });

  testWidgets('ecrã largo mas pouco espaço ao lado do menu: uma coluna', (
    t,
  ) async {
    await abrir(
      t,
      _EstatisticasFalsas(() async => _compras),
      largura: 900,
      altura: 600,
      menu: 380,
    );
    expect(t.takeException(), isNull);
    await t.tap(find.text(formatarCent(1500)));
    await t.pumpAndSettle();
    expect(find.byType(DetalheCompraPage), findsOneWidget);
  });

  testWidgets('deitado com o teclado aberto (475×200): sem transbordos', (
    t,
  ) async {
    await abrir(
      t,
      _EstatisticasFalsas(() async => _compras),
      largura: 475,
      altura: 200,
    );
    expect(t.takeException(), isNull);
  });

  group('linha da compra', () {
    final compras = [
      _compra(
        'p1',
        'l1',
        DateTime(2026, 10, 22),
        4560,
        local: 'Continente Entroncamento Lameira',
        poupanca: 400,
      ),
      _compra('p2', 'l2', DateTime(2026, 10, 5), 1500, local: 'Tomar'),
    ];

    testWidgets('loja no título sem a repetir no local; poupança só > 0', (
      t,
    ) async {
      await abrir(t, _EstatisticasFalsas(() async => compras));
      expect(find.text('Continente'), findsOneWidget);
      expect(find.textContaining('Continente Entroncamento'), findsNothing);
      expect(
        find.text(
          '${DateFormat('d MMM', 'pt_PT').format(DateTime(2026, 10, 22))} · '
          'Entroncamento Lameira · 3 art.',
        ),
        findsOneWidget,
      );
      expect(find.text('−${formatarCent(400)}'), findsOneWidget);
      expect(find.textContaining('−'), findsOneWidget);
      // Logótipo com as iniciais.
      expect(find.text('Co'), findsOneWidget);
      expect(find.text('Li'), findsOneWidget);
    });

    testWidgets('letra a 130 % a 360 px: cada compra em 3 linhas no máximo', (
      t,
    ) async {
      await abrir(
        t,
        _EstatisticasFalsas(() async => compras),
        largura: 360,
        letra: 1.3,
      );
      expect(t.takeException(), isNull);
      final titulo = find.text('Continente');
      final subtitulo = find.textContaining('Entroncamento Lameira');
      final linha = t.getSize(titulo).height;
      final total = t.getBottomLeft(subtitulo).dy - t.getTopLeft(titulo).dy;
      // O subtítulo tem letra mais pequena: 3 linhas do título é o limite.
      expect(total, lessThanOrEqualTo(linha * 3 + 1));
    });

    // Com o tipo de letra da app: na letra de teste cada carácter tem a
    // largura do tamanho.
    Future<void> abrirComLetra(WidgetTester t, double letra) async {
      final fonte = File('assets/fonts/InstrumentSans.ttf').readAsBytesSync();
      await t.runAsync(
        (FontLoader(
          'Roboto',
        )..addFont(Future.value(ByteData.sublistView(fonte)))).load,
      );
      await abrir(
        t,
        _EstatisticasFalsas(
          () async => [
            _compra(
              'p1',
              'l1',
              DateTime(2026, 10, 22),
              14560,
              local: 'Continente Vilarinhodascaldas Colinas',
              poupanca: 400,
            ),
            _compra('p2', 'l2', DateTime(2026, 10, 5), 1500, local: 'Serra'),
          ],
        ),
        largura: 360,
        letra: letra,
      );
    }

    testWidgets('letra ×2 a 360 px: loja e local inteiros, com os valores por '
        'baixo em todas as linhas', (t) async {
      await abrirComLetra(t, 2);
      for (final (loja, cent) in [('Continente', 14560), ('Lidl', 1500)]) {
        final nome = find.text(loja);
        final p = t.renderObject<RenderParagraph>(
          find.descendant(of: nome, matching: find.byType(RichText)),
        );
        expect(p.didExceedMaxLines, isFalse);
        expect(palavrasPartidas(t, nome), isEmpty);
        // O total do mês pode ser igual: conta o da linha, o último.
        final valor = find.text(formatarCent(cent)).last;
        expect(t.getTopLeft(valor).dx, t.getTopLeft(nome).dx);
        expect(t.getTopLeft(valor).dy, greaterThan(t.getBottomLeft(nome).dy));
      }
      final local = find.textContaining('Vilarinhodascaldas');
      expect(palavrasPartidas(t, local), isEmpty);
      expect(t.takeException(), isNull);
    });

    for (final letra in [1.0, 1.25, 1.3]) {
      testWidgets('letra ×$letra a 360 px: os valores ficam ao lado do nome', (
        t,
      ) async {
        await abrirComLetra(t, letra);
        for (final (loja, cent) in [('Continente', 14560), ('Lidl', 1500)]) {
          final nome = t.getRect(find.text(loja));
          final valor = t.getRect(find.text(formatarCent(cent)).last);
          expect(valor.left, greaterThan(nome.right));
          expect(valor.top, lessThan(nome.bottom + 20));
        }
      });
    }

    testWidgets('com Amplo a 360 px e letra 1,3: sem transbordos', (t) async {
      await abrir(
        t,
        _EstatisticasFalsas(() async => compras),
        largura: 360,
        letra: 1.3,
        amplo: true,
      );
      expect(t.takeException(), isNull);
    });
  });

  testWidgets('mini-gráfico dos meses no cabeçalho; tocar num mês rola até '
      'ele', (t) async {
    final hoje = DateTime.now();
    final muitas = [
      for (var m = 0; m < 12; m++)
        for (var d = 0; d < 6; d++)
          _compra(
            'm$m-$d',
            'l1',
            DateTime(hoje.year, hoje.month - m, 20 - d),
            1000 + m,
          ),
    ];
    await abrir(t, _EstatisticasFalsas(() async => muitas), altura: 800);
    expect(
      find.descendant(
        of: find.byType(CabecalhoPagina),
        matching: find.byType(MiniGraficoMeses),
      ),
      findsOneWidget,
    );
    final antigo = DateTime(hoje.year, hoje.month - 11);
    final nome = DateFormat(
      antigo.year == hoje.year ? 'MMMM' : "MMMM 'de' y",
      'pt_PT',
    ).format(antigo);
    // O cabeçalho do mês mais antigo está fora do ecrã.
    expect(find.text(nome).hitTestable(), findsNothing);

    await t.tap(
      find.bySemanticsLabel(
        RegExp('^${DateFormat("MMMM 'de' y", 'pt_PT').format(antigo)}: '),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text(nome).hitTestable(), findsOneWidget);

    // Ao rolar para cima o cabeçalho volta, com o mês tocado a branco.
    await t.drag(find.text(nome), const Offset(0, 200));
    await t.pumpAndSettle();
    final barra = t.widget<MiniGraficoMeses>(find.byType(MiniGraficoMeses));
    expect(barra.selecionado, antigo);
  });

  testWidgets('erro sem rede mostra a mensagem', (t) async {
    await abrir(
      t,
      _EstatisticasFalsas(
        () async =>
            throw const ErroDados('Sem rede: o histórico precisa do servidor.'),
      ),
    );
    expect(
      find.text('Sem rede: o histórico precisa do servidor.'),
      findsOneWidget,
    );
    expect(find.text('Tentar outra vez'), findsOneWidget);
  });

  group('compra à espera do talão (Fase 18)', () {
    late _Dados dados;

    Future<void> abrirLista(
      WidgetTester t, {
      double largura = 400,
      double letra = 1,
    }) {
      dados = _Dados();
      final repo = _EstatisticasFalsas(
        () async => [
          _compra(
            'e1',
            'l1',
            DateTime(2026, 10, 20),
            4000,
            origem: 'lista',
            espera: dados.espera['e1'] ?? true,
          ),
          _compra('c2', 'l2', DateTime(2026, 10, 5), 1500),
        ],
      );
      return abrir(t, repo, dados: dados, largura: largura, letra: letra);
    }

    Future<void> menu(WidgetTester t, int i) async {
      await t.tap(find.byTooltip('Ações do talão').at(i));
      await t.pumpAndSettle();
    }

    testWidgets('marca "falta talão" e fica fora do total do mês', (t) async {
      await abrirLista(t);
      expect(find.text('falta talão'), findsOneWidget);
      expect(find.byIcon(Icons.pending_actions), findsOneWidget);
      expect(find.text('1 compra'), findsOneWidget);
      // 15 € no cabeçalho do mês e na linha da compra c2.
      expect(find.text(formatarCent(1500)), findsNWidgets(2));
      expect(find.text(formatarCent(5500)), findsNothing);
    });

    testWidgets('só as compras da Lista têm a opção no "⋮"', (t) async {
      await abrirLista(t);
      await menu(t, 1);
      expect(find.text('Contar sem talão'), findsNothing);
      expect(find.text('Esperar pelo talão'), findsNothing);
      expect(find.text('Eliminar talão'), findsOneWidget);
    });

    testWidgets('"Contar sem talão" e voltar a "Esperar pelo talão"', (
      t,
    ) async {
      await abrirLista(t);
      await menu(t, 0);
      await t.tap(find.text('Contar sem talão'));
      await t.pumpAndSettle();
      expect(dados.pedidos, ['espera e1 false']);
      expect(find.text('falta talão'), findsNothing);
      expect(find.text('2 compras'), findsOneWidget);
      await menu(t, 0);
      await t.tap(find.text('Esperar pelo talão'));
      await t.pumpAndSettle();
      expect(dados.pedidos.last, 'espera e1 true');
      expect(find.text('falta talão'), findsOneWidget);
    });

    testWidgets('sem rede: mostra a mensagem e a marca fica', (t) async {
      await abrirLista(t);
      dados.semRede = true;
      await menu(t, 0);
      await t.tap(find.text('Contar sem talão'));
      await t.pumpAndSettle();
      expect(
        find.text('Sem rede: liga-te para alterar a compra.'),
        findsOneWidget,
      );
      expect(find.text('falta talão'), findsOneWidget);
    });

    testWidgets('no detalhe (telemóvel): marca e menu', (t) async {
      await abrirLista(t);
      await t.tap(find.text(formatarCent(4000)));
      await t.pumpAndSettle();
      expect(find.byType(DetalheCompraPage), findsOneWidget);
      expect(find.text('falta talão'), findsOneWidget);
      await menu(t, 0);
      await t.tap(find.text('Contar sem talão'));
      await t.pumpAndSettle();
      expect(find.byType(DetalheCompraPage), findsNothing);
      expect(dados.pedidos, ['espera e1 false']);
    });

    testWidgets('letra ×2 a 360 px: sem transbordos', (t) async {
      await abrirLista(t, largura: 360, letra: 2);
      expect(t.takeException(), isNull);
    });
  });

  group('eliminar talão (Fase 15)', () {
    late _Dados dados;
    late _EstatisticasFalsas repo;

    Future<void> abrirComDados(WidgetTester t, {double largura = 400}) {
      dados = _Dados();
      repo = _EstatisticasFalsas(
        () async => [
          for (final c in _compras)
            if (!dados.eliminadas.contains(c.id)) c,
        ],
      );
      return abrir(t, repo, dados: dados, largura: largura);
    }

    Future<void> pedirEliminar(WidgetTester t) async {
      // O primeiro talão da lista é o c1 (Continente, 20/10, 40 €).
      await t.tap(find.byTooltip('Ações do talão').first);
      await t.pumpAndSettle();
      await t.tap(find.text('Eliminar talão'));
      await t.pumpAndSettle();
    }

    Finder noDialogo(String texto) => find.descendant(
      of: find.byType(AlertDialog),
      matching: find.textContaining(texto),
    );

    testWidgets('o diálogo mostra loja, data e total; "Cancelar" não elimina', (
      t,
    ) async {
      await abrirComDados(t);
      await pedirEliminar(t);
      expect(noDialogo('Continente'), findsOneWidget);
      expect(noDialogo(formatarData(DateTime(2026, 10, 20))), findsOneWidget);
      expect(noDialogo(formatarCent(4000)), findsOneWidget);

      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(dados.pedidos, isEmpty);
      expect(find.text(formatarCent(4000)), findsOneWidget);
    });

    testWidgets('eliminar tira o talão da lista e mostra "Anular"', (t) async {
      await abrirComDados(t);
      final pedidosAntes = repo.pedidos.length;
      await pedirEliminar(t);
      await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await t.pumpAndSettle();

      expect(dados.pedidos, ['eliminar c1']);
      expect(repo.pedidos.length, greaterThan(pedidosAntes));
      expect(find.text(formatarCent(4000)), findsNothing);
      expect(find.text('Talão eliminado.'), findsOneWidget);
      expect(find.text('Anular'), findsOneWidget);
    });

    testWidgets('"Anular" repõe o talão', (t) async {
      await abrirComDados(t);
      await pedirEliminar(t);
      await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await t.pumpAndSettle();
      await t.tap(find.text('Anular'));
      await t.pumpAndSettle();

      expect(dados.pedidos, ['eliminar c1', 'repor c1']);
      expect(find.text(formatarCent(4000)), findsOneWidget);
    });

    testWidgets('sem rede: mostra a mensagem e o talão fica', (t) async {
      await abrirComDados(t);
      dados.semRede = true;
      await pedirEliminar(t);
      await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await t.pumpAndSettle();

      expect(
        find.text('Sem rede: liga-te para eliminar o talão.'),
        findsOneWidget,
      );
      expect(find.text(formatarCent(4000)), findsOneWidget);
      expect(find.text('Talão eliminado.'), findsNothing);
    });

    testWidgets('ecrã largo: eliminar o talão aberto limpa o detalhe', (
      t,
    ) async {
      await abrirComDados(t, largura: 1000);
      await t.tap(find.text(formatarCent(4000)));
      await t.pumpAndSettle();
      expect(find.byType(DetalheCompra), findsOneWidget);

      await pedirEliminar(t);
      await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await t.pumpAndSettle();
      expect(find.byType(DetalheCompra), findsNothing);
      expect(find.text('Escolhe uma compra.'), findsOneWidget);
    });

    testWidgets('no detalhe (telemóvel): eliminar fecha o detalhe e o aviso '
        'aparece no Histórico', (t) async {
      await abrirComDados(t);
      await t.tap(find.text(formatarCent(4000)));
      await t.pumpAndSettle();
      expect(find.byType(DetalheCompraPage), findsOneWidget);

      await t.tap(find.byTooltip('Ações do talão'));
      await t.pumpAndSettle();
      await t.tap(find.text('Eliminar talão'));
      await t.pumpAndSettle();
      expect(noDialogo('Continente'), findsOneWidget);
      await t.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await t.pumpAndSettle();

      expect(find.byType(DetalheCompraPage), findsNothing);
      expect(dados.pedidos, ['eliminar c1']);
      expect(find.text('Talão eliminado.'), findsOneWidget);
      expect(find.text(formatarCent(4000)), findsNothing);
    });
  });
}
