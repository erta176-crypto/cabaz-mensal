import 'dart:convert';
import 'dart:io';

import 'package:cabaz_mensal/data/supabase/supabase_repositorios.dart';
import 'package:cabaz_mensal/domain/orcamento.dart';
import 'package:cabaz_mensal/import/exportar.dart';
import 'package:cabaz_mensal/import/importar_seed.dart';
import 'package:cabaz_mensal/import/seed_modelo.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

String lerFixture() => File('test/fixtures/seed_mini.json').readAsStringSync();

/// Ids previsíveis: id-1, id-2, …
String Function() geradorIds() {
  var n = 0;
  return () => 'id-${++n}';
}

void main() {
  group('cópia JSON: exportar orçamentos', () {
    test('a lista de tabelas lidas do servidor inclui os orçamentos', () {
      expect(SupabaseDadosRepository.tabelas, contains('orcamentos'));
    });

    test('exporta os orçamentos ativos, sem id', () {
      final json = montarExportacao({
        'categorias': [
          {'id': 'c1', 'nome': 'Mercearia', 'ordem': 1, 'apagado_em': null},
          {'id': 'c2', 'nome': 'Frescos', 'ordem': 2, 'apagado_em': null},
          {
            'id': 'c3',
            'nome': 'Antiga',
            'ordem': 3,
            'apagado_em': '2026-11-01T00:00:00Z',
          },
        ],
        'orcamentos': [
          {
            'id': 'o1',
            'mes': '2026-11-01',
            'categoria_id': null,
            'valor_cent': 40000,
            'apagado_em': null,
          },
          {
            'id': 'o2',
            'mes': '2026-11-01',
            'categoria_id': 'c1',
            'valor_cent': 5000,
            'apagado_em': null,
          },
          {
            'id': 'o3',
            'mes': '2026-12-01',
            'categoria_id': 'c2',
            'valor_cent': 3000,
            'apagado_em': '2026-12-01T00:00:00Z',
          },
          {
            'id': 'o4',
            'mes': '2026-11-01',
            'categoria_id': 'c3',
            'valor_cent': 1000,
            'apagado_em': null,
          },
        ],
      }, agora: DateTime(2026, 12, 1));
      expect(json['orcamentos'], [
        {'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': 40000},
        {'mes': '2026-11-01', 'categoria_id': 'c1', 'valor_cent': 5000},
      ]);
      expect(json['controlo']['orcamentos'], 2);
    });

    test('sem orçamentos, a lista vai vazia', () {
      final json = montarExportacao({}, agora: DateTime(2026, 12, 1));
      expect(json['orcamentos'], <Object?>[]);
      expect(json['controlo']['orcamentos'], 0);
    });
  });

  group('cópia JSON: restaurar orçamentos', () {
    const orcamentosValidos = [
      {'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': 40000},
      {'mes': '2026-11-01', 'categoria_id': 2, 'valor_cent': 5000},
    ];

    Map<String, dynamic> juntarOrcamentos(List<Object?> orcamentos) {
      final j = jsonDecode(lerFixture()) as Map<String, dynamic>;
      j['orcamentos'] = orcamentos;
      return j;
    }

    test('cópia sem orçamentos continua a ler', () {
      final seed = SeedFicheiro.lerTexto(lerFixture());
      expect(seed.orcamentos, isEmpty);
    });

    test('lê os orçamentos', () {
      final seed = SeedFicheiro.lerTexto(
        jsonEncode(juntarOrcamentos(orcamentosValidos)),
      );
      expect(seed.orcamentos, hasLength(2));
      expect(seed.orcamentos[1].categoriaId, '2');
      expect(seed.orcamentos[1].mes, DateTime(2026, 11, 1));
      expect(seed.orcamentos[1].valorCent, 5000);
    });

    test('recusa orçamentos inválidos', () {
      final casos = [
        [
          {'mes': '2026-11-15', 'categoria_id': null, 'valor_cent': 40000},
        ],
        [
          {'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': -1},
        ],
        [
          {'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': 12.5},
        ],
        [
          {'mes': '2026-11-01', 'categoria_id': 99, 'valor_cent': 40000},
        ],
        [
          {'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': 40000},
          {'mes': '2026-11-01', 'categoria_id': null, 'valor_cent': 5000},
        ],
      ];
      for (final orcamentos in casos) {
        expect(
          () => SeedFicheiro.lerTexto(jsonEncode(juntarOrcamentos(orcamentos))),
          throwsA(isA<SeedInvalido>()),
        );
      }
    });

    test('o id é o do utilizador que importa', () {
      final seed = SeedFicheiro.lerTexto(
        jsonEncode(juntarOrcamentos(orcamentosValidos)),
      );
      final p = montarPayload(seed, novoId: geradorIds(), utilizadorId: 'u1');
      expect(p.orcamentos[1].categoriaId, p.categorias[1].id);
      expect(p.orcamentos[0].id, idOrcamento('u1', DateTime(2026, 11), null));
      expect(
        p.orcamentos[1].id,
        idOrcamento('u1', DateTime(2026, 11), p.categorias[1].id),
      );
      final json = p.toJson()['orcamentos'] as List;
      expect(json, hasLength(2));
      for (final o in json) {
        expect((o as Map)['mes'], '2026-11-01');
      }
    });

    test('sem utilizador não monta orçamentos', () {
      final seed = SeedFicheiro.lerTexto(
        jsonEncode(juntarOrcamentos(orcamentosValidos)),
      );
      expect(() => montarPayload(seed), throwsA(isA<StateError>()));
      final p = montarPayload(SeedFicheiro.lerTexto(lerFixture()));
      expect(p.compras, hasLength(3));
    });

    test('exportar e restaurar mantém os orçamentos', () async {
      final base = BaseEmMemoria();
      final dados = FakeDadosRepository(base);
      final seed = SeedFicheiro.lerTexto(
        jsonEncode(juntarOrcamentos(orcamentosValidos)),
      );
      await ImportadorSeed(
        dados: dados,
        utilizadorId: 'u1',
      ).importar(seed, substituir: false);
      final relido = SeedFicheiro.lerTexto(
        exportacaoParaTexto(
          montarExportacao(await dados.lerTudo(), agora: DateTime(2026, 12, 1)),
        ),
      );
      await ImportadorSeed(
        dados: dados,
        utilizadorId: 'u1',
      ).importar(relido, substituir: true);

      final orcamentos = base.t('orcamentos');
      expect(orcamentos, hasLength(2));
      final mercearia = base
          .t('categorias')
          .firstWhere((c) => c['nome'] == 'Mercearia');
      final total = orcamentos.singleWhere((o) => o['categoria_id'] == null);
      expect(total['mes'], '2026-11-01');
      expect(total['valor_cent'], 40000);
      expect(total['id'], idOrcamento('u1', DateTime(2026, 11), null));
      final daMercearia = orcamentos.singleWhere(
        (o) => o['categoria_id'] == mercearia['id'],
      );
      expect(daMercearia['valor_cent'], 5000);
      expect(
        daMercearia['id'],
        idOrcamento('u1', DateTime(2026, 11), mercearia['id'] as String?),
      );
    });
  });
}
