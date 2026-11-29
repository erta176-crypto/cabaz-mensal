import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/compra.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/lista/concluir_compra_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

class _Compras implements ComprasRepository {
  CompraNova? gravada;

  @override
  Future<void> concluir(CompraNova compra) async => gravada = compra;

  @override
  Future<List<String>> locaisUsados(String lojaId) async => const [];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  Future<_Compras> abrir(WidgetTester t, {double letra = 1}) async {
    t.view.physicalSize = const Size(360, 1600);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = letra;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final compras = _Compras();
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          lojasProvider.overrideWith(
            (_) => Stream.value(const [
              Loja(id: 'l1', slug: 'lidl', nome: 'Lidl'),
            ]),
          ),
          artigosProvider.overrideWith(
            (_) => Stream.value(const [
              Artigo(
                id: 'a1',
                nome: 'Leite',
                categoriaId: null,
                unidade: Unidade.un,
              ),
            ]),
          ),
          itensListaProvider.overrideWith(
            (_) => Stream.value(const [
              ItemLista(
                id: 'i1',
                lojaId: 'l1',
                artigoId: 'a1',
                qtdPadrao: 1,
                incluido: true,
                comprado: true,
              ),
            ]),
          ),
          precosAtuaisProvider.overrideWith(
            (_) => Stream.value([
              PrecoAtual(
                artigoId: 'a1',
                lojaId: 'l1',
                precoCent: 89,
                data: DateTime(2026, 10, 1),
              ),
            ]),
          ),
          estadoSyncProvider.overrideWith(
            (_) => Stream.value(const EstadoSync()),
          ),
          comprasRepositoryProvider.overrideWithValue(compras),
        ],
        child: MaterialApp(
          theme: construirTema(Brightness.light, fontesGoogle: false),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const ConcluirCompraPage(),
                  ),
                ),
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
    return compras;
  }

  Future<void> gravar(WidgetTester t) async {
    final botao = find.textContaining('Gravar compra de');
    await t.ensureVisible(botao);
    await t.pumpAndSettle();
    await t.tap(botao);
    await t.pumpAndSettle();
  }

  testWidgets('por omissão fica à espera do talão, com a mensagem certa', (
    t,
  ) async {
    final compras = await abrir(t);
    expect(t.widget<SwitchListTile>(find.byType(SwitchListTile)).value, false);
    await gravar(t);
    expect(compras.gravada!.esperaTalao, isTrue);
    expect(
      find.text('Compra guardada; conta quando importares o talão.'),
      findsOneWidget,
    );
  });

  testWidgets('"Contar já" grava a compra a contar', (t) async {
    final compras = await abrir(t);
    await t.ensureVisible(find.text('Contar já, sem esperar pelo talão'));
    await t.tap(find.text('Contar já, sem esperar pelo talão'));
    await t.pumpAndSettle();
    await gravar(t);
    expect(compras.gravada!.esperaTalao, isFalse);
    expect(find.textContaining('gravada.'), findsOneWidget);
  });

  testWidgets('letra ×2 a 360 px: sem transbordos', (t) async {
    await abrir(t, letra: 2);
    await t.ensureVisible(find.text('Contar já, sem esperar pelo talão'));
    expect(t.takeException(), isNull);
  });
}
