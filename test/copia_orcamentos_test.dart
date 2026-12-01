import 'package:cabaz_mensal/data/supabase/supabase_repositorios.dart';
import 'package:cabaz_mensal/import/exportar.dart';
import 'package:flutter_test/flutter_test.dart';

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
}
