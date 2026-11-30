import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cabaz_mensal/data/local/base_local.dart';
import 'package:cabaz_mensal/data/local/repositorios_locais.dart';
import 'package:cabaz_mensal/data/repositorios.dart';
import 'package:cabaz_mensal/data/supabase/supabase_estatisticas.dart';
import 'package:cabaz_mensal/data/sync/escrita.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

const _json = {
  'total_cent': 5000,
  'n_compras': 2,
  'poupanca_cent': 100,
  'por_mes': [
    {'mes': '2026-10', 'total_cent': 5000, 'n_compras': 2},
  ],
  'por_loja': <Object>[],
  'por_categoria': <Object>[],
  'artigos': <Object>[],
};

const _filtro = (periodo: Periodo.esteMes, lojaId: null);

void main() {
  late BaseLocal base;
  late List<(String, Map<String, dynamic>)> chamadas;
  late Future<dynamic> Function(String, Map<String, dynamic>) comRede;
  late SupabaseEstatisticasRepository repo;

  setUp(() {
    base = BaseLocal(NativeDatabase.memory());
    chamadas = [];
    comRede = (nome, params) async {
      chamadas.add((nome, params));
      return nome == 'painel' ? _json : <Object>[];
    };
    repo = SupabaseEstatisticasRepository(
      rpc: (n, p) => comRede(n, p),
      lerLinhas: (_) async => const [],
      base: base,
    );
  });

  tearDown(() => base.close());

  group('painel', () {
    test('com rede: devolve os dados e grava a cache', () async {
      final r = await repo.painel(_filtro, hoje: DateTime(2026, 10, 25));
      expect(r.guardadoEm, isNull);
      expect(r.dados.totalCent, 5000);
      expect(chamadas.single.$1, 'painel');
      expect(chamadas.single.$2, {
        'p_de': '2026-10-01',
        'p_ate': '2026-10-25',
        'p_loja': null,
      });
      final guardado = jsonDecode(
        (await base.lerEstado('painel:esteMes:todas'))!,
      );
      expect(guardado['de'], '2026-10-01');
      expect(guardado['ate'], '2026-10-25');
      expect(guardado['dados'], _json);
    });

    test('a chave da cache inclui a loja', () async {
      await repo.painel((
        periodo: Periodo.esteAno,
        lojaId: 'l1',
      ), hoje: DateTime(2026, 10, 25));
      expect(await base.lerEstado('painel:esteAno:l1'), isNotNull);
      expect(chamadas.single.$2['p_loja'], 'l1');
    });

    test('sem rede com cache do mesmo intervalo: devolve a cache', () async {
      await repo.painel(_filtro, hoje: DateTime(2026, 10, 25));
      comRede = (_, _) async => throw const SocketException('sem rede');
      final r = await repo.painel(_filtro, hoje: DateTime(2026, 10, 25));
      expect(r.guardadoEm, isNotNull);
      expect(r.dados.totalCent, 5000);
    });

    test('sem rede com cache de outro intervalo: ErroDados', () async {
      await repo.painel(_filtro, hoje: DateTime(2026, 10, 25));
      comRede = (_, _) async => throw const SocketException('sem rede');
      expect(
        repo.painel(_filtro, hoje: DateTime(2026, 11, 3)),
        throwsA(isA<ErroDados>()),
      );
    });

    test('sem rede e sem cache: ErroDados', () async {
      comRede = (_, _) async => throw const SocketException('sem rede');
      expect(
        repo.painel(_filtro, hoje: DateTime(2026, 10, 25)),
        throwsA(
          isA<ErroDados>().having(
            (e) => e.mensagem,
            'mensagem',
            'Sem rede e sem dados guardados para este filtro.',
          ),
        ),
      );
    });

    test('um ErroDados do servidor é relançado mesmo havendo cache', () async {
      await repo.painel(_filtro, hoje: DateTime(2026, 10, 25));
      comRede = (_, _) async => throw const ErroDados('Erro SQL');
      expect(
        repo.painel(_filtro, hoje: DateTime(2026, 10, 25)),
        throwsA(
          isA<ErroDados>().having((e) => e.mensagem, 'mensagem', 'Erro SQL'),
        ),
      );
    });
  });

  group('pedido sem resposta (limite de tempo)', () {
    Future<dynamic> nunca(String _, Map<String, dynamic> _) =>
        Completer<dynamic>().future;

    SupabaseEstatisticasRepository lento() => SupabaseEstatisticasRepository(
      rpc: (n, p) => comRede(n, p),
      lerLinhas: (_) => Completer<List<Map<String, dynamic>>>().future,
      base: base,
      limite: const Duration(milliseconds: 50),
    );

    test('painel: usa a cache', () async {
      await repo.painel(_filtro, hoje: DateTime(2026, 10, 25));
      comRede = nunca;
      final r = await lento().painel(_filtro, hoje: DateTime(2026, 10, 25));
      expect(r.guardadoEm, isNotNull);
    });

    test('compras e linhas: mensagem sem rede', () async {
      comRede = nunca;
      await expectLater(
        lento().compras(_filtro, hoje: DateTime(2026, 10, 25)),
        throwsA(isA<ErroDados>()),
      );
      await expectLater(lento().linhas('c1'), throwsA(isA<ErroDados>()));
    });
  });

  group('compras', () {
    test('pesquisa vazia envia p_artigos e p_texto a null', () async {
      await repo.compras(
        _filtro,
        artigoIds: const [],
        texto: '',
        hoje: DateTime(2026, 10, 25),
      );
      expect(chamadas.single.$1, 'historico_compras');
      expect(chamadas.single.$2, {
        'p_de': '2026-10-01',
        'p_ate': '2026-10-25',
        'p_loja': null,
        'p_artigos': null,
        'p_texto': null,
      });
    });

    test('com pesquisa envia as listas e o texto', () async {
      await repo.compras(
        (periodo: Periodo.tudo, lojaId: 'l2'),
        artigoIds: const ['a1', 'a2'],
        texto: 'leite',
        hoje: DateTime(2026, 10, 25),
      );
      final p = chamadas.single.$2;
      expect(p['p_de'], '2000-01-01');
      expect(p['p_loja'], 'l2');
      expect(p['p_artigos'], ['a1', 'a2']);
      expect(p['p_texto'], 'leite');
    });

    test('lê as compras devolvidas', () async {
      comRede = (_, _) async => [
        {
          'id': 'c1',
          'loja_id': 'l1',
          'data': '2026-10-20',
          'local': null,
          'total_cent': 1234,
          'poupanca_cent': 0,
          'origem': 'manual',
          'rever': false,
          'n_linhas': 3,
        },
      ];
      final r = await repo.compras(_filtro, hoje: DateTime(2026, 10, 25));
      expect(r.single.totalCent, 1234);
      expect(r.single.data, DateTime(2026, 10, 20));
    });

    test('sem rede: ErroDados com a mensagem do histórico', () async {
      comRede = (_, _) async => throw const SocketException('sem rede');
      expect(
        repo.compras(_filtro, hoje: DateTime(2026, 10, 25)),
        throwsA(
          isA<ErroDados>().having(
            (e) => e.mensagem,
            'mensagem',
            'Sem rede: o histórico precisa do servidor.',
          ),
        ),
      );
    });
  });

  group('artigosDoPainel', () {
    const resposta = {
      'artigos': [
        {
          'artigo_id': 'a1',
          'total_cent': 700,
          'quantidade': 1,
          'peso_g': 0,
          'n_compras': 1,
        },
      ],
      'sem_artigo_cent': 0,
      'diferenca_cent': 0,
    };

    Future<Map<String, dynamic>> params(
      Future<DetalhePainel> Function() chamar,
    ) async {
      comRede = (nome, params) async {
        chamadas.add((nome, params));
        return resposta;
      };
      final d = await chamar();
      expect(d.totalCent, 700);
      expect(chamadas.single.$1, 'artigos_do_painel');
      return chamadas.single.$2;
    }

    final hoje = DateTime(2026, 10, 25);

    test('loja tocada: essa loja, todas as categorias', () async {
      expect(
        await params(
          () => repo.artigosDoPainel(_filtro, lojaId: 'l1', hoje: hoje),
        ),
        {
          'p_de': '2026-10-01',
          'p_ate': '2026-10-25',
          'p_loja': 'l1',
          'p_categorias': null,
          'p_sem_categoria': false,
        },
      );
    });

    test('categoria tocada com a loja do filtro', () async {
      expect(
        await params(
          () => repo.artigosDoPainel(
            (periodo: Periodo.esteMes, lojaId: 'l2'),
            categoriaIds: ['c1'],
            hoje: hoje,
          ),
        ),
        containsPair('p_loja', 'l2'),
      );
      expect(chamadas.single.$2['p_categorias'], ['c1']);
      expect(chamadas.single.$2['p_sem_categoria'], isFalse);
    });

    test('"Sem categoria"', () async {
      final p = await params(
        () => repo.artigosDoPainel(_filtro, semCategoria: true, hoje: hoje),
      );
      expect(p['p_categorias'], isNull);
      expect(p['p_sem_categoria'], isTrue);
      expect(p['p_loja'], isNull);
    });

    test('"Outras": várias categorias, com "Sem categoria"', () async {
      final p = await params(
        () => repo.artigosDoPainel(
          _filtro,
          categoriaIds: ['c8', 'c9'],
          semCategoria: true,
          hoje: hoje,
        ),
      );
      expect(p['p_categorias'], ['c8', 'c9']);
      expect(p['p_sem_categoria'], isTrue);
    });

    test('sem rede: ErroDados com a mensagem da folha', () async {
      comRede = (_, _) async => throw const SocketException('sem rede');
      expect(
        repo.artigosDoPainel(_filtro, lojaId: 'l1', hoje: hoje),
        throwsA(
          isA<ErroDados>().having(
            (e) => e.mensagem,
            'mensagem',
            'Sem rede: liga-te para ver os artigos.',
          ),
        ),
      );
    });
  });

  group('sugestaoLista', () {
    Future<dynamic> nunca(String _, Map<String, dynamic> _) =>
        Completer<dynamic>().future;

    SupabaseEstatisticasRepository lento() => SupabaseEstatisticasRepository(
      rpc: (n, p) => comRede(n, p),
      lerLinhas: (_) => Completer<List<Map<String, dynamic>>>().future,
      base: base,
      limite: const Duration(milliseconds: 50),
    );

    test('chama sugestao_lista com p_hoje e lê as linhas', () async {
      comRede = (nome, params) async {
        chamadas.add((nome, params));
        return [
          {
            'artigo_id': 'a1',
            'loja_id': 'l1',
            'meses_com_compra': 4,
            'media': 2,
          },
          {
            'artigo_id': 'a2',
            'loja_id': 'l2',
            'meses_com_compra': 3,
            'media': 1.641,
          },
        ];
      };
      final r = await repo.sugestaoLista(hoje: DateTime(2026, 11, 29));
      expect(chamadas.single.$1, 'sugestao_lista');
      expect(chamadas.single.$2, {'p_hoje': '2026-11-29'});
      expect(r, hasLength(2));
      expect(r.first.artigoId, 'a1');
      expect(r.first.meses, 4);
      expect(r.first.media, 2.0);
      expect(r.last.media, closeTo(1.641, 1e-9));
    });

    test('MediaCompra aceita a media como número ou texto', () {
      final numero = MediaCompra.fromMap({
        'artigo_id': 'a1',
        'loja_id': 'l1',
        'meses_com_compra': 2,
        'media': 1.5,
      });
      expect(numero.media, 1.5);
      final texto = MediaCompra.fromMap({
        'artigo_id': 'a1',
        'loja_id': 'l1',
        'meses_com_compra': 2,
        'media': '1.641',
      });
      expect(texto.media, closeTo(1.641, 1e-9));
    });

    test('sem resposta: ErroDados com a mensagem da sugestão', () async {
      comRede = nunca;
      await expectLater(
        lento().sugestaoLista(hoje: DateTime(2026, 11, 29)),
        throwsA(
          isA<ErroDados>().having(
            (e) => e.mensagem,
            'mensagem',
            'Sem rede: a sugestão precisa do servidor.',
          ),
        ),
      );
    });
  });

  group('produtosOnline', () {
    Future<dynamic> nunca(String _, Map<String, dynamic> _) =>
        Completer<dynamic>().future;

    SupabaseEstatisticasRepository lento() => SupabaseEstatisticasRepository(
      rpc: (n, p) => comRede(n, p),
      lerLinhas: (_) => Completer<List<Map<String, dynamic>>>().future,
      base: base,
      limite: const Duration(milliseconds: 50),
    );

    test('chama produtos_online_atuais e lê as linhas', () async {
      comRede = (nome, params) async {
        chamadas.add((nome, params));
        return [
          {
            'cadeia': 'pingo-doce',
            'codigo': '123',
            'nome': 'Atum Posta em Óleo',
            'marca': 'Pingo Doce',
            'preco_cent': 99,
            'por_kg': false,
            'preco_antes_cent': 129,
            'medida': '0.085 Kg | 11,65 €/Kg',
            'promocao': 'Promoção até 30/11',
            'obtido_em': '2026-11-30T04:35:00Z',
            'desatualizado': false,
          },
          {
            'cadeia': 'pingo-doce',
            'codigo': '456',
            'nome': 'Banana',
            'marca': null,
            'preco_cent': 119,
            'por_kg': true,
            'preco_antes_cent': null,
            'medida': '0.2 Kg',
            'promocao': null,
            'obtido_em': '2026-11-30T04:35:00Z',
            'desatualizado': true,
          },
        ];
      };
      final r = await repo.produtosOnline();
      expect(chamadas.single.$1, 'produtos_online_atuais');
      expect(chamadas.single.$2, {});
      expect(r, hasLength(2));
      final atum = r.first;
      expect(atum.cadeia, 'pingo-doce');
      expect(atum.codigo, '123');
      expect(atum.nome, 'Atum Posta em Óleo');
      expect(atum.marca, 'Pingo Doce');
      expect(atum.precoCent, 99);
      expect(atum.porKg, isFalse);
      expect(atum.precoAntesCent, 129);
      expect(atum.medida, '0.085 Kg | 11,65 €/Kg');
      expect(atum.promocao, 'Promoção até 30/11');
      expect(atum.obtidoEm, DateTime.utc(2026, 11, 30, 4, 35));
      expect(atum.desatualizado, isFalse);
      final banana = r.last;
      expect(banana.nome, 'Banana');
      expect(banana.marca, isNull);
      expect(banana.precoAntesCent, isNull);
      expect(banana.porKg, isTrue);
      expect(banana.promocao, isNull);
      expect(banana.desatualizado, isTrue);
    });

    test('sem resposta: ErroDados com a mensagem do Comparar', () async {
      comRede = nunca;
      await expectLater(
        lento().produtosOnline(),
        throwsA(
          isA<ErroDados>().having(
            (e) => e.mensagem,
            'mensagem',
            'Sem rede: sem os preços online.',
          ),
        ),
      );
    });
  });

  group('linhas', () {
    test('lê as linhas da compra', () async {
      final r = SupabaseEstatisticasRepository(
        rpc: (_, _) async => null,
        lerLinhas: (id) async => [
          {
            'id': 'x1',
            'compra_id': id,
            'artigo_id': null,
            'texto_original': 'LEITE',
            'quantidade': 2,
            'peso_g': null,
            'preco_unit_cent': 80,
            'bruto_cent': 160,
            'desconto_cent': 0,
            'pago_cent': 160,
          },
        ],
        base: base,
      );
      final l = await r.linhas('c1');
      expect(l.single.compraId, 'c1');
      expect(l.single.pagoCent, 160);
    });

    test('sem rede: ErroDados com a mensagem do histórico', () async {
      final r = SupabaseEstatisticasRepository(
        rpc: (_, _) async => null,
        lerLinhas: (_) async => throw const SocketException('sem rede'),
        base: base,
      );
      expect(r.linhas('c1'), throwsA(isA<ErroDados>()));
    });
  });

  test('observarRegistos: só do artigo, sem apagados, por data', () async {
    final escrita = Escrita(base);
    Future<void> preco(String id, String artigo, String data, int cent) =>
        escrita.inserir('registos_preco', {
          'id': id,
          'artigo_id': artigo,
          'loja_id': 'l1',
          'data': data,
          'preco_cent': cent,
          'origem': 'manual',
          'criado_em': '2026-10-25T10:00:0$cent',
        });
    await preco('r3', 'a1', '2026-10-20', 3);
    await preco('r1', 'a1', '2026-09-01', 1);
    await preco('r2', 'a1', '2026-10-20', 2);
    await preco('r4', 'a2', '2026-10-01', 4);
    await preco('r5', 'a1', '2026-10-05', 5);
    await escrita.apagar('registos_preco', 'r5');

    final r = await LocalArtigosRepository(
      base,
      escrita,
    ).observarRegistos('a1').first;
    expect(r.map((x) => x.id), ['r1', 'r2', 'r3']);
  });

  test('observarUltimosRegistos: o último de cada artigo e loja', () async {
    final escrita = Escrita(base);
    Future<void> preco(
      String id,
      String artigo,
      String loja,
      String data,
      String criadoEm,
    ) => escrita.inserir('registos_preco', {
      'id': id,
      'artigo_id': artigo,
      'loja_id': loja,
      'data': data,
      'preco_cent': 1,
      'origem': 'manual',
      'criado_em': criadoEm,
    });
    await preco('r1', 'a1', 'l1', '2026-09-01', '2026-09-01T10:00:00');
    await preco('r3', 'a1', 'l1', '2026-10-20', '2026-10-25T11:00:00');
    await preco('r2', 'a1', 'l1', '2026-10-20', '2026-10-25T10:00:00');
    await preco('r4', 'a1', 'l2', '2026-10-05', '2026-10-05T10:00:00');
    await preco('r5', 'a2', 'l1', '2026-10-01', '2026-10-01T10:00:00');
    await preco('r6', 'a1', 'l1', '2026-11-01', '2026-11-01T10:00:00');
    await escrita.apagar('registos_preco', 'r6');

    final r = await LocalArtigosRepository(
      base,
      escrita,
    ).observarUltimosRegistos().first;
    expect(r.map((x) => x.id).toSet(), {'r3', 'r4', 'r5'});
  });

  test('limparCache apaga painel:% e cursor:% e mantém o resto', () async {
    await base.gravarEstado('painel:esteMes:todas', '{}');
    await base.gravarEstado('painel:tudo:l1', '{}');
    await base.gravarEstado('cursor:lojas', '2026-10-01');
    await base.gravarEstado('reiniciado_em', 'x');
    await base.limparCache();
    expect(await base.lerEstado('painel:esteMes:todas'), isNull);
    expect(await base.lerEstado('painel:tudo:l1'), isNull);
    expect(await base.lerEstado('cursor:lojas'), isNull);
    expect(await base.lerEstado('reiniciado_em'), 'x');
  });
}
