import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/data/providers.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/artigos/folha_preco_visto.dart';
import 'package:cabaz_mensal/features/artigos/ler_codigo.dart';
import 'package:cabaz_mensal/features/artigos/preco_visto_logica.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';

const _lidl = Loja(id: 'lidl', slug: 'lidl', nome: 'Lidl');
const _continente = Loja(
  id: 'continente',
  slug: 'continente',
  nome: 'Continente',
);
const _arquivada = Loja(
  id: 'antiga',
  slug: 'antiga',
  nome: 'Antiga',
  arquivada: true,
);
const _lojas = [_lidl, _continente, _arquivada];

const _leite = Artigo(
  id: 'leite',
  nome: 'Leite',
  categoriaId: null,
  unidade: Unidade.un,
);
const _banana = Artigo(
  id: 'banana',
  nome: 'Banana ao peso',
  categoriaId: null,
  unidade: Unidade.kg,
);
const _iogurte = Artigo(
  id: 'iogurte',
  nome: 'Iogurte',
  categoriaId: null,
  unidade: Unidade.un,
  ean: '5901234123457',
);
const _desativado = Artigo(
  id: 'off',
  nome: 'Antigo',
  categoriaId: null,
  unidade: Unidade.un,
  ativo: false,
  ean: '0012345678905',
);
const _artigos = [_leite, _banana, _iogurte];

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
  origem: OrigemPreco.talao,
  texto: texto,
);

/// O último talão do leite no Lidl (para o texto da embalagem, D3).
final _registosLeite = [
  _registo(
    'r1',
    'leite',
    'lidl',
    DateTime(2026, 11, 3),
    129,
    texto: 'LEITE UHT 1L',
  ),
];

/// O falso de `ArtigosRepository` regista as chamadas (tarefa 5).
class _Artigos implements ArtigosRepository {
  _Artigos({this.gravarRegisto = true});

  /// O que `registarPreco` devolve (D7: false = "já estava guardado hoje").
  final bool gravarRegisto;
  final guardados = <(Artigo, Map<String, int?>)>[];
  final registados =
      <({String artigoId, String lojaId, int precoCent, String? texto})>[];

  @override
  Future<void> guardar(
    Artigo artigo, {
    Map<String, int?> precosCent = const {},
    bool novo = false,
  }) async => guardados.add((artigo, precosCent));

  @override
  Future<bool> registarPreco({
    required String artigoId,
    required String lojaId,
    required int precoCent,
    String? texto,
  }) async {
    registados.add((
      artigoId: artigoId,
      lojaId: lojaId,
      precoCent: precoCent,
      texto: texto,
    ));
    return gravarRegisto;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

/// Loja guardada (D5) em memória, com as gravações registadas.
class _EstadoLoja {
  String? valor;
  final gravadas = <String>[];
}

final _folha = find.byType(FractionallySizedBox);
Finder naFolha(Finder f) => find.descendant(of: _folha, matching: f);
final _campoPreco = naFolha(find.byKey(const ValueKey('preco')));

void main() {
  setUpAll(() => initializeDateFormatting('pt_PT'));

  Future<void> abrir(
    WidgetTester t, {
    required _Artigos repositorio,
    _EstadoLoja? estado,
    List<Artigo>? artigos,
    List<RegistoPreco> registos = const [],
    List<String>? codigos,
    String? valorLoja,
    bool? comCodigo = true,
    Size tamanho = const Size(500, 900),
    double letra = 1,
  }) async {
    final e = estado ?? _EstadoLoja();
    if (valorLoja != null) e.valor = valorLoja;
    t.view.physicalSize = tamanho;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    if (letra != 1) {
      t.platformDispatcher.textScaleFactorTestValue = letra;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    }
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          lojasProvider.overrideWith((_) => Stream.value(_lojas)),
          artigosProvider.overrideWith(
            (_) => Stream.value(artigos ?? _artigos),
          ),
          registosPrecoProvider.overrideWith(
            (_, artigoId) => Stream.value([
              for (final r in registos)
                if (r.artigoId == artigoId) r,
            ]),
          ),
          artigosRepositoryProvider.overrideWithValue(repositorio),
          leitorCodigoProvider.overrideWithValue(() async => codigos),
          lojaPrecoVistoProvider.overrideWithValue((
            ler: () async => e.valor,
            gravar: (v) async {
              e.valor = v;
              e.gravadas.add(v);
            },
          )),
        ],
        child: MaterialApp(
          theme: construirTema(Brightness.light, fontesGoogle: false),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: TextButton(
                  onPressed: () =>
                      abrirFolhaPrecoVisto(context, comCodigo: comCodigo),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('abrir'));
    await t.pumpAndSettle();
  }

  Future<void> lerCodigo(WidgetTester t) async {
    await t.tap(naFolha(find.text('Ler código de barras')));
    await t.pumpAndSettle();
  }

  /// Escolhe a loja no menu (a folha começa sem loja).
  Future<void> escolherLoja(WidgetTester t, String nome) async {
    await t.tap(naFolha(find.byType(DropdownMenu<String>)));
    await t.pumpAndSettle();
    await t.tap(find.text(nome).last);
    await t.pumpAndSettle();
  }

  /// Escolhe o artigo pelo nome no `DialogoLigar`.
  Future<void> procurarPeloNome(WidgetTester t, String nome) async {
    await t.tap(naFolha(find.text('Procurar pelo nome')));
    await t.pumpAndSettle();
    await t.tap(find.text(nome).last);
    await t.pumpAndSettle();
  }

  group('entrada', () {
    testWidgets('o atalho "Preço visto na loja" do "+" abre a folha', (
      t,
    ) async {
      final router = GoRouter(
        initialLocation: '/painel',
        routes: [
          ShellRoute(
            builder: (_, estado, filho) =>
                AppShell(localizacao: estado.matchedLocation, child: filho),
            routes: [
              for (final d in destinos)
                GoRoute(
                  path: d.caminho,
                  builder: (contexto, estado) => Pagina(
                    titulo: d.rotuloCurto,
                    botao: d.caminho == '/painel'
                        ? botaoImportarTalao(contexto)
                        : null,
                    corpo: Text('pagina ${d.caminho}'),
                  ),
                ),
            ],
          ),
        ],
      );
      t.view.physicalSize = const Size(400, 900);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            lojasProvider.overrideWith((_) => Stream.value(_lojas)),
            artigosProvider.overrideWith((_) => Stream.value(const <Artigo>[])),
            artigosRepositoryProvider.overrideWithValue(_Artigos()),
            lojaPrecoVistoProvider.overrideWithValue((
              ler: () async => null,
              gravar: (_) async {},
            )),
          ],
          child: MaterialApp.router(
            theme: construirTema(Brightness.light, fontesGoogle: false),
            routerConfig: router,
          ),
        ),
      );
      await t.pumpAndSettle();

      await t.tap(find.text('Importar talão'));
      await t.pumpAndSettle();
      expect(find.text('Preço visto na loja'), findsOneWidget);

      await t.tap(find.text('Preço visto na loja'));
      await t.pumpAndSettle();

      expect(naFolha(find.text('Preço visto na loja')), findsOneWidget);
      expect(naFolha(find.text('Guardar preço')), findsOneWidget);
      expect(naFolha(find.text('Fechar')), findsOneWidget);
    });

    testWidgets('fora do Android (como na web): sem o botão de ler o código', (
      t,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await abrir(
          t,
          repositorio: _Artigos(),
          comCodigo: null, // vale o fotosNoAparelho do aparelho
        );
        expect(naFolha(find.text('Ler código de barras')), findsNothing);
        expect(naFolha(find.text('Procurar pelo nome')), findsOneWidget);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });
  });

  group('loja guardada (D5)', () {
    testWidgets('há 1 h começa escolhida', (t) async {
      await abrir(
        t,
        repositorio: _Artigos(),
        valorLoja: valorLojaGuardada(
          'lidl',
          DateTime.now().subtract(const Duration(hours: 1)),
        ),
      );
      final menu = t.widget<DropdownMenu<String>>(
        naFolha(find.byType(DropdownMenu<String>)),
      );
      expect(menu.initialSelection, 'lidl');
      expect(find.text('Lidl'), findsOneWidget);
    });

    testWidgets('há 3 h começa vazia', (t) async {
      await abrir(
        t,
        repositorio: _Artigos(),
        valorLoja: valorLojaGuardada(
          'lidl',
          DateTime.now().subtract(const Duration(hours: 3)),
        ),
      );
      final menu = t.widget<DropdownMenu<String>>(
        naFolha(find.byType(DropdownMenu<String>)),
      );
      expect(menu.initialSelection, isNull);
      expect(find.text('Lidl'), findsNothing);
    });

    testWidgets('arquivada não conta ("se ainda estiver ativa")', (t) async {
      await abrir(
        t,
        repositorio: _Artigos(),
        valorLoja: valorLojaGuardada(
          'antiga',
          DateTime.now().subtract(const Duration(minutes: 10)),
        ),
      );
      final menu = t.widget<DropdownMenu<String>>(
        naFolha(find.byType(DropdownMenu<String>)),
      );
      expect(menu.initialSelection, isNull);
      expect(find.text('Antiga'), findsNothing);
    });
  });

  testWidgets(
    '"Guardar preço" desligado sem loja, sem artigo ou com preço "0"',
    (t) async {
      final repositorio = _Artigos();
      await abrir(
        t,
        repositorio: repositorio,
        estado: _EstadoLoja(),
        registos: _registosLeite,
      );
      FilledButton botao() => t.widget<FilledButton>(
        naFolha(find.widgetWithText(FilledButton, 'Guardar preço')),
      );
      expect(botao().onPressed, isNull, reason: 'sem loja');

      await escolherLoja(t, 'Lidl');
      expect(botao().onPressed, isNull, reason: 'sem artigo');

      await procurarPeloNome(t, 'Leite');
      expect(botao().onPressed, isNull, reason: 'sem preço');

      await t.enterText(_campoPreco, '0');
      await t.pump();
      expect(botao().onPressed, isNull, reason: 'preço 0');
      expect(naFolha(find.text('Valor inválido (ex.: 1,29).')), findsOneWidget);

      await t.enterText(_campoPreco, '1,29');
      await t.pump();
      expect(botao().onPressed, isNotNull);
    },
  );

  testWidgets('procurar pelo nome, guardar e limpar (D2, D3, D6, D7)', (
    t,
  ) async {
    final repositorio = _Artigos();
    final estado = _EstadoLoja();
    await abrir(
      t,
      repositorio: repositorio,
      estado: estado,
      registos: _registosLeite,
      valorLoja: valorLojaGuardada(
        'lidl',
        DateTime.now().subtract(const Duration(hours: 1)),
      ),
    );

    await procurarPeloNome(t, 'Leite');
    expect(naFolha(find.text('Artigo: Leite')), findsOneWidget);
    // O espaço antes do € é inseparável (U+00A0), como o formatarCent.
    expect(
      naFolha(find.textContaining('Último preço nesta loja: 1,29\u00A0€ a ')),
      findsOneWidget,
    );
    final caixa = t.widget<CheckboxListTile>(
      naFolha(find.byType(CheckboxListTile)),
    );
    expect(caixa.value, isTrue);
    expect(
      naFolha(find.text('Mesma embalagem do último talão: «LEITE UHT 1L»')),
      findsOneWidget,
    );

    await t.enterText(_campoPreco, '1,29');
    await t.pump();
    await t.tap(naFolha(find.text('Guardar preço')));
    await t.pumpAndSettle();

    expect(repositorio.registados, [
      (
        artigoId: 'leite',
        lojaId: 'lidl',
        precoCent: 129,
        texto: 'LEITE UHT 1L',
      ),
    ]);
    expect(repositorio.guardados, isEmpty);
    expect(
      naFolha(find.text('Guardado: Leite, 1,29\u00A0€ no Lidl.')),
      findsOneWidget,
    );
    // O artigo e o preço limpam-se; a loja fica (D7).
    expect(naFolha(find.textContaining('Artigo: ')), findsNothing);
    expect(naFolha(find.text('Procurar pelo nome')), findsOneWidget);
    expect(
      t
          .widget<TextField>(naFolha(find.byKey(const ValueKey('preco'))))
          .controller!
          .text,
      isEmpty,
    );
    expect(find.text('Lidl'), findsOneWidget);
    // A loja fica guardada para a próxima vez (D5).
    expect(estado.gravadas.single.startsWith('lidl|'), isTrue);
  });

  testWidgets('desligar a caixa da embalagem grava texto null (D3)', (t) async {
    final repositorio = _Artigos();
    await abrir(
      t,
      repositorio: repositorio,
      registos: _registosLeite,
      valorLoja: valorLojaGuardada(
        'lidl',
        DateTime.now().subtract(const Duration(hours: 1)),
      ),
    );
    await procurarPeloNome(t, 'Leite');
    await t.tap(naFolha(find.byType(CheckboxListTile)));
    await t.pump();
    final caixa = t.widget<CheckboxListTile>(
      naFolha(find.byType(CheckboxListTile)),
    );
    expect(caixa.value, isFalse);

    await t.enterText(_campoPreco, '1,29');
    await t.pump();
    await t.tap(naFolha(find.text('Guardar preço')));
    await t.pumpAndSettle();

    expect(repositorio.registados.single.texto, isNull);
  });

  testWidgets(
    'registarPreco a devolver false: "Esse preço já estava guardado hoje." (D7)',
    (t) async {
      final repositorio = _Artigos(gravarRegisto: false);
      final estado = _EstadoLoja();
      await abrir(
        t,
        repositorio: repositorio,
        estado: estado,
        registos: _registosLeite,
        valorLoja: valorLojaGuardada(
          'lidl',
          DateTime.now().subtract(const Duration(hours: 1)),
        ),
      );
      await procurarPeloNome(t, 'Leite');
      await t.enterText(_campoPreco, '1,29');
      await t.pump();
      await t.tap(naFolha(find.text('Guardar preço')));
      await t.pumpAndSettle();

      expect(
        naFolha(find.text('Esse preço já estava guardado hoje.')),
        findsOneWidget,
      );
      // A loja fica guardada na mesma (D5) e o formulário limpa-se.
      expect(estado.gravadas, isNotEmpty);
      expect(naFolha(find.textContaining('Artigo: ')), findsNothing);
    },
  );

  group('código de barras (D4)', () {
    testWidgets(
      'código de um artigo ativo fica escolhido sem abrir o DialogoLigar',
      (t) async {
        await abrir(t, repositorio: _Artigos(), codigos: ['5901234123457']);
        await lerCodigo(t);
        expect(naFolha(find.text('Artigo: Iogurte')), findsOneWidget);
        expect(find.text('Ligar a um artigo'), findsNothing);
      },
    );

    testWidgets(
      'código só de um artigo desativado: mensagem e nada escolhido',
      (t) async {
        await abrir(
          t,
          repositorio: _Artigos(),
          artigos: const [_leite, _desativado],
          codigos: ['0012345678905'],
        );
        await lerCodigo(t);
        expect(
          naFolha(find.textContaining('que está desativado.')),
          findsOneWidget,
        );
        expect(naFolha(find.textContaining('Artigo: ')), findsNothing);
        expect(find.text('Ligar a um artigo'), findsNothing);
      },
    );

    testWidgets(
      'código novo: mensagem, escolha pelo nome e guardar grava o EAN no artigo',
      (t) async {
        final repositorio = _Artigos();
        await abrir(
          t,
          repositorio: repositorio,
          registos: _registosLeite,
          valorLoja: valorLojaGuardada(
            'lidl',
            DateTime.now().subtract(const Duration(hours: 1)),
          ),
          codigos: ['012345678905'], // UPC-A: vira EAN-13 com 0 à frente
        );
        await lerCodigo(t);
        expect(
          naFolha(
            find.textContaining(
              'O código 0012345678905 ainda não está em nenhum artigo',
            ),
          ),
          findsOneWidget,
        );
        // O DialogoLigar abre logo para escolher pelo nome.
        expect(find.text('Ligar a um artigo'), findsOneWidget);
        await t.tap(find.text('Leite').last);
        await t.pumpAndSettle();
        expect(naFolha(find.text('Artigo: Leite')), findsOneWidget);

        await t.enterText(_campoPreco, '1,29');
        await t.pump();
        await t.tap(naFolha(find.text('Guardar preço')));
        await t.pumpAndSettle();

        // O EAN grava-se no artigo escolhido, sem preços (só o preço visto).
        expect(repositorio.guardados, hasLength(1));
        final (artigo, precos) = repositorio.guardados.single;
        expect(artigo.id, 'leite');
        expect(artigo.ean, '0012345678905');
        expect(precos, isEmpty);
        expect(repositorio.registados.single.precoCent, 129);
      },
    );

    testWidgets(
      'código novo num artigo que já tem outro EAN: não grava o EAN e avisa',
      (t) async {
        final repositorio = _Artigos();
        await abrir(
          t,
          repositorio: repositorio,
          valorLoja: valorLojaGuardada(
            'lidl',
            DateTime.now().subtract(const Duration(hours: 1)),
          ),
          codigos: ['012345678905'],
        );
        await lerCodigo(t);
        await t.tap(find.text('Iogurte').last);
        await t.pumpAndSettle();

        await t.enterText(_campoPreco, '1,29');
        await t.pump();
        await t.tap(naFolha(find.text('Guardar preço')));
        await t.pumpAndSettle();

        expect(repositorio.guardados, isEmpty);
        expect(
          naFolha(
            find.textContaining(
              'O artigo já tem o código 5901234123457; este não fica guardado.',
            ),
          ),
          findsOneWidget,
        );
        // Grava só o preço (D4).
        expect(repositorio.registados.single.precoCent, 129);
        expect(
          naFolha(
            find.textContaining('Guardado: Iogurte, 1,29\u00A0€ no Lidl.'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('nenhum código válido: a mensagem da D4', (t) async {
      await abrir(t, repositorio: _Artigos(), codigos: ['123', 'abc']);
      await lerCodigo(t);
      expect(
        naFolha(find.textContaining('Não consegui ler o código de barras.')),
        findsOneWidget,
      );
      expect(naFolha(find.textContaining('Artigo: ')), findsNothing);
    });

    testWidgets('câmara fechada sem fotografia: nada muda', (t) async {
      await abrir(t, repositorio: _Artigos(), codigos: null);
      await lerCodigo(t);
      expect(naFolha(find.textContaining('Não consegui')), findsNothing);
      expect(
        naFolha(find.textContaining('ainda não está em nenhum artigo')),
        findsNothing,
      );
      expect(naFolha(find.text('Procurar pelo nome')), findsOneWidget);
      expect(naFolha(find.textContaining('Artigo: ')), findsNothing);
    });
  });

  testWidgets('artigo ao peso mostra €/kg e o último preço (D6)', (t) async {
    final repositorio = _Artigos();
    await abrir(
      t,
      repositorio: repositorio,
      registos: [
        _registo(
          'r1',
          'banana',
          'lidl',
          DateTime(2026, 12, 1),
          199,
          texto: 'BANANA KG',
        ),
      ],
      valorLoja: valorLojaGuardada(
        'lidl',
        DateTime.now().subtract(const Duration(hours: 1)),
      ),
    );
    await procurarPeloNome(t, 'Banana ao peso');
    final campo = t.widget<TextField>(
      naFolha(find.byKey(const ValueKey('preco'))),
    );
    expect(campo.decoration!.suffixText, '€/kg');
    expect(campo.decoration!.helperText, 'Preço por kg da etiqueta');
    expect(
      naFolha(find.textContaining('Último preço nesta loja: 1,99\u00A0€ a ')),
      findsOneWidget,
    );
  });

  testWidgets('com o teclado aberto, "Guardar preço" fica por cima dele', (
    t,
  ) async {
    await abrir(
      t,
      repositorio: _Artigos(),
      registos: _registosLeite,
      valorLoja: valorLojaGuardada(
        'lidl',
        DateTime.now().subtract(const Duration(hours: 1)),
      ),
    );
    await procurarPeloNome(t, 'Leite');
    // Teclado com 400 px num ecrã de 900: começa em y = 500.
    t.view.viewInsets = const FakeViewPadding(bottom: 400);
    await t.pumpAndSettle();
    final guardar = naFolha(find.text('Guardar preço'));
    final rolagem = naFolha(find.byType(Scrollable)).first;
    // Rola até o botão existir (a lista só constrói o que está perto) e
    // depois até ficar inteiro à vista.
    await t.scrollUntilVisible(guardar, 100, scrollable: rolagem);
    await t.ensureVisible(guardar);
    await t.pumpAndSettle();
    expect(t.getRect(guardar).bottom, lessThanOrEqualTo(500));
  });

  testWidgets('letra ×2 a 360 × 640: sem transbordos', (t) async {
    final repositorio = _Artigos();
    await abrir(
      t,
      repositorio: repositorio,
      registos: _registosLeite,
      codigos: ['5901234123457'],
      valorLoja: valorLojaGuardada(
        'lidl',
        DateTime.now().subtract(const Duration(hours: 1)),
      ),
      tamanho: const Size(360, 640),
      letra: 2,
    );
    await lerCodigo(t);
    // A folha rola: o campo e o botão ficam abaixo do corte a ×2.
    final rolagem = naFolha(find.byType(Scrollable)).first;
    await t.scrollUntilVisible(_campoPreco, 200, scrollable: rolagem);
    await t.enterText(_campoPreco, '1,29');
    await t.pump();
    expect(t.takeException(), isNull);
    final guardar = naFolha(find.text('Guardar preço'));
    await t.scrollUntilVisible(guardar, 200, scrollable: rolagem);
    await t.tap(guardar);
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    expect(repositorio.registados.single.precoCent, 129);
  });
}
