import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/estatisticas/barras_horizontais.dart';
import 'package:cabaz_mensal/features/estatisticas/cores.dart';
import 'package:cabaz_mensal/features/estatisticas/grafico_meses.dart';
import 'package:cabaz_mensal/features/estatisticas/grafico_preco.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> _mostrar(WidgetTester t, Widget w) async {
  await t.pumpWidget(
    MaterialApp(
      theme: construirTema(Brightness.light, fontesGoogle: false),
      home: Scaffold(body: SingleChildScrollView(child: w)),
    ),
  );
  await t.pumpAndSettle();
}

const _lojas = [
  Loja(id: 'l1', slug: 'continente', nome: 'Continente', cor: '#eb6834'),
  Loja(id: 'l2', slug: 'lidl', nome: 'Lidl'),
];

RegistoPreco _registo(String id, String loja, DateTime data, int cent) =>
    RegistoPreco(
      id: id,
      artigoId: 'a1',
      lojaId: loja,
      data: data,
      precoCent: cent,
      origem: OrigemPreco.talao,
    );

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  group('corDaLoja', () {
    final esquema = construirTema(
      Brightness.light,
      fontesGoogle: false,
    ).colorScheme;

    test('#rrggbb vira a cor da loja', () {
      expect(corDaLoja(_lojas[0], esquema), const Color(0xFFEB6834));
    });

    test('sem # ou null e sem cadeia conhecida → primary', () {
      expect(
        corDaLoja(
          const Loja(id: 'x', slug: 'x', nome: 'X', cor: 'eb6834'),
          esquema,
        ),
        esquema.primary,
      );
      expect(
        corDaLoja(const Loja(id: 'y', slug: 'y', nome: 'Mercearia'), esquema),
        esquema.primary,
      );
    });

    test('sem cor guardada → cor da cadeia pelo nome ou pela cadeia', () {
      expect(corDaLoja(_lojas[1], esquema), Cores.lojaLidl);
      for (final (nome, cadeia, cor) in [
        ('Mercadona Torres Novas', null, Cores.lojaMercadona),
        ('PINGO DOCE Entroncamento', null, Cores.lojaPingoDoce),
        ('Intermarché', null, Cores.lojaIntermarche),
        ('Loja da esquina', 'Pingo Doce', Cores.lojaPingoDoce),
      ]) {
        expect(
          corDaLoja(
            Loja(id: 'z', slug: 'z', nome: nome, cadeia: cadeia),
            esquema,
          ),
          cor,
          reason: nome,
        );
      }
    });

    test('a cor guardada vence a da cadeia', () {
      expect(
        corDaLoja(
          const Loja(id: 'l', slug: 'lidl', nome: 'Lidl', cor: '#2a78d6'),
          esquema,
        ),
        const Color(0xFF2A78D6),
      );
    });
  });

  group('coresCategoria', () {
    test('mapeia as categorias pelo nome, com par neutro para as outras', () {
      for (final (nome, realce) in [
        ('Frutas e legumes', Cores.categoriaVerde),
        ('Padaria e pastelaria', Cores.ambar),
        ('Carne e charcutaria', Cores.categoriaVermelho),
        ('Laticínios e ovos', Cores.azul),
        ('Vegetariano', Cores.verde),
        ('Mercearia', Cores.textoSecundario),
        (null, Cores.textoSecundario),
      ]) {
        expect(
          coresCategoria(nome, Brightness.light).realce,
          realce,
          reason: nome,
        );
      }
      expect(
        coresCategoria('Frutas e legumes', Brightness.light).fundo,
        Cores.categoriaVerdeFundo,
      );
      expect(coresCategoria('Laticínios e ovos', Brightness.light).emoji, '🥛');
    });

    for (final brilho in Brightness.values) {
      test('realce ≥ 3:1 contra o cartão (${brilho.name})', () {
        final cartao = construirTema(
          brilho,
          fontesGoogle: false,
        ).colorScheme.surfaceContainerLow;
        for (final nome in [
          'Frutas e legumes',
          'Padaria e pastelaria',
          'Carne e charcutaria',
          'Laticínios e ovos',
          'Vegetariano',
          'Mercearia',
        ]) {
          final realce = coresCategoria(nome, brilho).realce;
          final l1 = realce.computeLuminance(), l2 = cartao.computeLuminance();
          final contraste =
              (l1 > l2 ? l1 + 0.05 : l2 + 0.05) /
              (l1 > l2 ? l2 + 0.05 : l1 + 0.05);
          expect(contraste, greaterThanOrEqualTo(3), reason: nome);
        }
      });
    }
  });

  // Uma só regra para a cor da loja (Lista, Artigos, Painel, Histórico).
  test('corDeHex: só #rrggbb', () {
    expect(corDeHex('#eb6834'), const Color(0xFFEB6834));
    expect(corDeHex('#EB6834'), const Color(0xFFEB6834));
    expect(corDeHex('eb6834'), isNull);
    expect(corDeHex('#fff'), isNull);
    expect(corDeHex('#eb68341'), isNull);
    expect(corDeHex(null), isNull);
  });

  group('BarrasHorizontais', () {
    testWidgets('mostra rótulos e valores formatados', (t) async {
      await _mostrar(
        t,
        const BarrasHorizontais(
          itens: [
            (rotulo: 'Laticínios', cent: 12345, cor: Colors.red, aoTocar: null),
            (rotulo: 'Fruta', cent: 500, cor: Colors.blue, aoTocar: null),
          ],
        ),
      );
      expect(find.text('Laticínios'), findsOneWidget);
      expect(find.text('Fruta'), findsOneWidget);
      expect(find.text(formatarCent(12345)), findsOneWidget);
      expect(find.text(formatarCent(500)), findsOneWidget);
      expect(
        find.bySemanticsLabel('Laticínios: ${formatarCent(12345)}'),
        findsOneWidget,
      );
    });

    testWidgets('com aoTocar: botão com 48 px que chama aoTocar; sem '
        'aoTocar: não é botão', (t) async {
      var toques = 0;
      await _mostrar(
        t,
        BarrasHorizontais(
          itens: [
            (
              rotulo: 'Laticínios',
              cent: 12345,
              cor: Colors.red,
              aoTocar: () => toques++,
            ),
            (rotulo: 'Fruta', cent: 500, cor: Colors.blue, aoTocar: null),
          ],
        ),
      );
      final botao = find.bySemanticsLabel(RegExp('^Laticínios: '));
      expect(t.getSize(botao).height, greaterThanOrEqualTo(48));
      expect(t.getSemantics(botao).flagsCollection.isButton, isTrue);
      expect(
        t
            .getSemantics(find.bySemanticsLabel(RegExp('^Fruta: ')))
            .flagsCollection
            .isButton,
        isFalse,
      );
      await t.tap(botao);
      expect(toques, 1);
    });

    testWidgets('lista vazia mostra a mensagem', (t) async {
      await _mostrar(t, const BarrasHorizontais(itens: []));
      expect(find.text('Sem dados no período.'), findsOneWidget);
    });
  });

  testWidgets('GraficoMeses: BarChart e Semantics com os 3 valores', (t) async {
    await _mostrar(
      t,
      GraficoMeses(
        meses: [
          TotalMes(DateTime(2026, 8), 1000, 1),
          TotalMes(DateTime(2026, 9), 0, 0),
          TotalMes(DateTime(2026, 10), 12345, 3),
        ],
      ),
    );
    expect(find.byType(BarChart), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'Gasto por mês. agosto 2026: ${formatarCent(1000)}; '
        'setembro 2026: ${formatarCent(0)}; '
        'outubro 2026: ${formatarCent(12345)}',
      ),
      findsOneWidget,
    );
  });

  group('GraficoPreco', () {
    testWidgets('com 1 registo mostra a mensagem', (t) async {
      await _mostrar(
        t,
        GraficoPreco(
          registos: [_registo('r1', 'l1', DateTime(2026, 10, 1), 199)],
          lojas: _lojas,
        ),
      );
      expect(
        find.text('Ainda não há registos suficientes para o gráfico.'),
        findsOneWidget,
      );
      expect(find.byType(LineChart), findsNothing);
    });

    testWidgets('com 3 registos em 2 lojas: LineChart e legenda', (t) async {
      await _mostrar(
        t,
        GraficoPreco(
          registos: [
            _registo('r1', 'l1', DateTime(2026, 9, 1), 199),
            _registo('r2', 'l2', DateTime(2026, 9, 15), 189),
            _registo('r3', 'l1', DateTime(2026, 10, 1), 209),
          ],
          lojas: _lojas,
        ),
      );
      expect(find.byType(LineChart), findsOneWidget);
      final dados = t.widget<LineChart>(find.byType(LineChart)).data;
      // Sem rótulos soltos no mínimo e no máximo do eixo.
      expect(dados.titlesData.leftTitles.sideTitles.minIncluded, isFalse);
      expect(dados.titlesData.leftTitles.sideTitles.maxIncluded, isFalse);
      // Margem para os pontos das pontas não ficarem cortados.
      expect(dados.minX, lessThan(0));
      expect(dados.maxX, greaterThan(30)); // último registo: 30 dias
      expect(find.text('Continente'), findsOneWidget);
      expect(find.text('Lidl'), findsOneWidget);
    });
  });
}
