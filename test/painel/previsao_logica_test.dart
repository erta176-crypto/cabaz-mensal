import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/features/painel/previsao_logica.dart';
import 'package:flutter_test/flutter_test.dart';

CompraResumo _compra(DateTime data, int cent, {bool espera = false}) =>
    CompraResumo(
      id: 'c',
      lojaId: 'l1',
      data: data,
      totalCent: cent,
      poupancaCent: 0,
      origem: 'talao',
      rever: false,
      nLinhas: 1,
      esperaTalao: espera,
    );

/// Compras no dia 20 dos [valores].length meses anteriores a [hoje].
List<CompraResumo> _comFaltou(DateTime hoje, List<int> valores) => [
  for (var i = 0; i < valores.length; i++)
    _compra(DateTime(hoje.year, hoje.month - 1 - i, 20), valores[i]),
];

void main() {
  group('exemplo completo', () {
    test('22/12: previsão, intervalo, meses e orçamento', () {
      final hoje = DateTime(2026, 12, 22);
      final compras = [
        _compra(DateTime(2026, 12, 5), 10000),
        _compra(DateTime(2026, 12, 22), 8000),
        _compra(DateTime(2026, 6, 24), 3000),
        _compra(DateTime(2026, 7, 25), 12000),
        _compra(DateTime(2026, 8, 23), 7500),
        _compra(DateTime(2026, 9, 26), 21000),
        _compra(DateTime(2026, 10, 24), 5500),
        _compra(DateTime(2026, 11, 25), 9000),
      ];
      final p = calcularPrevisao(compras, hoje)!;
      expect(p.previsaoCent, 26250);
      expect(p.minCent, 23500);
      expect(p.maxCent, 30000);
      expect(p.nMeses, 6);
      expect(p.primeiroMes, DateTime(2026, 6));
      expect(p.ultimoMes, DateTime(2026, 11));

      expect(estadoPrevisao(p, 30000), EstadoPrevisao.dentro);
      expect(estadoPrevisao(p, 29999), EstadoPrevisao.podePassar);
      expect(estadoPrevisao(p, 26250), EstadoPrevisao.podePassar);
      expect(estadoPrevisao(p, 26249), EstadoPrevisao.devePassar);
    });
  });

  group('dias', () {
    test('dia 31 com referências de 28, 30 e 31 dias: faltou 0', () {
      final hoje = DateTime(2026, 5, 31);
      final compras = [
        _compra(DateTime(2026, 5, 10), 10000),
        _compra(DateTime(2026, 4, 30), 4000),
        _compra(DateTime(2026, 3, 31), 5000),
        _compra(DateTime(2026, 2, 28), 6000),
      ];
      final p = calcularPrevisao(compras, hoje, nMeses: 3)!;
      expect(p.previsaoCent, 10000);
      expect(p.minCent, 10000);
      expect(p.maxCent, 10000);
      expect(p.nMeses, 3);
      expect(p.primeiroMes, DateTime(2026, 2));
      expect(p.ultimoMes, DateTime(2026, 4));
    });

    test(
      'a meio de janeiro: referências de julho a dezembro do ano anterior',
      () {
        final hoje = DateTime(2026, 1, 15);
        final compras = [
          _compra(DateTime(2026, 1, 1), 5000),
          for (var mes = 7; mes <= 12; mes++)
            _compra(DateTime(2025, mes, 20), 2000),
        ];
        final p = calcularPrevisao(compras, hoje)!;
        expect(p.previsaoCent, 7000);
        expect(p.minCent, 7000);
        expect(p.maxCent, 7000);
        expect(p.nMeses, 6);
        expect(p.primeiroMes, DateTime(2025, 7));
        expect(p.ultimoMes, DateTime(2025, 12));
      },
    );

    test('compra no mesmo dia do mês que hoje não conta como faltou', () {
      final hoje = DateTime(2026, 4, 15);
      final compras = [
        _compra(DateTime(2026, 1, 15), 5000),
        _compra(DateTime(2026, 1, 16), 1000),
        _compra(DateTime(2026, 2, 15), 5000),
        _compra(DateTime(2026, 2, 16), 2000),
        _compra(DateTime(2026, 3, 15), 5000),
        _compra(DateTime(2026, 3, 16), 3000),
      ];
      final p = calcularPrevisao(compras, hoje, nMeses: 3)!;
      expect(p.previsaoCent, 2000);
      expect(p.minCent, 1000);
      expect(p.maxCent, 3000);
    });
  });

  group('meses curtos (Q1 C)', () {
    test('29/11: compra a 31/10 não conta e o dia 30 conta', () {
      final hoje = DateTime(2026, 11, 29);
      final compras = [
        _compra(DateTime(2026, 11, 10), 10000),
        _compra(DateTime(2026, 10, 31), 5000),
        _compra(DateTime(2026, 9, 30), 2000),
        _compra(DateTime(2026, 8, 30), 4000),
      ];
      final p = calcularPrevisao(compras, hoje, nMeses: 3)!;
      expect(p.previsaoCent, 12000);
      expect(p.minCent, 10000);
      expect(p.maxCent, 14000);
      expect(p.nMeses, 3);
    });

    test('30/11: previsão = mínimo = máximo = gasto atual', () {
      final hoje = DateTime(2026, 11, 30);
      final compras = [
        _compra(DateTime(2026, 11, 10), 10000),
        _compra(DateTime(2026, 10, 31), 5000),
        _compra(DateTime(2026, 9, 30), 2000),
        _compra(DateTime(2026, 8, 31), 4000),
      ];
      final p = calcularPrevisao(compras, hoje, nMeses: 3)!;
      expect(p.previsaoCent, 10000);
      expect(p.minCent, 10000);
      expect(p.maxCent, 10000);
      expect(p.nMeses, 3);
    });

    test('27/02 (não bissexto): dias 29 a 31 não contam; o dia 28 conta', () {
      final hoje = DateTime(2026, 2, 27);
      final compras = [
        _compra(DateTime(2026, 2, 10), 5000),
        _compra(DateTime(2026, 1, 29), 1000),
        _compra(DateTime(2026, 1, 30), 1000),
        _compra(DateTime(2026, 1, 31), 1000),
        _compra(DateTime(2025, 12, 28), 7000),
        _compra(DateTime(2025, 12, 29), 2000),
        _compra(DateTime(2025, 12, 31), 3000),
        _compra(DateTime(2025, 11, 28), 1000),
        _compra(DateTime(2025, 11, 30), 4000),
      ];
      final p = calcularPrevisao(compras, hoje, nMeses: 3)!;
      expect(p.previsaoCent, 6000);
      expect(p.minCent, 5000);
      expect(p.maxCent, 12000);
      expect(p.nMeses, 3);
    });

    test('28/02 (não bissexto): previsão = mínimo = máximo = gasto atual', () {
      final hoje = DateTime(2026, 2, 28);
      final compras = [
        _compra(DateTime(2026, 2, 10), 5000),
        _compra(DateTime(2026, 1, 29), 1000),
        _compra(DateTime(2026, 1, 30), 1000),
        _compra(DateTime(2026, 1, 31), 1000),
        _compra(DateTime(2025, 12, 28), 7000),
        _compra(DateTime(2025, 12, 29), 2000),
        _compra(DateTime(2025, 12, 31), 3000),
        _compra(DateTime(2025, 11, 28), 1000),
        _compra(DateTime(2025, 11, 30), 4000),
      ];
      final p = calcularPrevisao(compras, hoje, nMeses: 3)!;
      expect(p.previsaoCent, 5000);
      expect(p.minCent, 5000);
      expect(p.maxCent, 5000);
      expect(p.nMeses, 3);
    });
  });

  group('mediana', () {
    final hoje = DateTime(2026, 4, 15);

    test('número ímpar de meses', () {
      final p = calcularPrevisao(
        _comFaltou(hoje, [1000, 5000, 2000]),
        hoje,
        nMeses: 3,
      )!;
      expect(p.previsaoCent, 2000);
    });

    test('número par', () {
      final p = calcularPrevisao(
        _comFaltou(hoje, [1000, 3000, 5000, 7000]),
        hoje,
        nMeses: 4,
      )!;
      expect(p.previsaoCent, 4000);
    });

    test('par com meio cêntimo arredonda para cima', () {
      final p = calcularPrevisao(
        _comFaltou(hoje, [100, 6001, 9000, 20000]),
        hoje,
        nMeses: 4,
      )!;
      expect(p.previsaoCent, 7501);
    });
  });

  group('intervalo', () {
    final hoje = DateTime(2026, 4, 15);

    List<CompraResumo> comGasto(List<int> valores) => [
      ..._comFaltou(hoje, valores),
      _compra(DateTime(2026, 4, 10), 5000),
    ];

    test('com 3 meses usa todos', () {
      final p = calcularPrevisao(
        comGasto([1000, 3000, 9000]),
        hoje,
        nMeses: 3,
      )!;
      expect(p.minCent, 6000);
      expect(p.maxCent, 14000);
    });

    test('com 4 meses usa todos', () {
      final p = calcularPrevisao(
        comGasto([1000, 3000, 7000, 9000]),
        hoje,
        nMeses: 4,
      )!;
      expect(p.minCent, 6000);
      expect(p.maxCent, 14000);
    });

    test('com 5 meses corta um de cada lado', () {
      final p = calcularPrevisao(
        comGasto([1000, 2000, 3000, 4000, 5000]),
        hoje,
        nMeses: 5,
      )!;
      expect(p.minCent, 7000);
      expect(p.maxCent, 9000);
      expect(p.previsaoCent, 8000);
    });

    test('com 6 meses corta um de cada lado', () {
      final p = calcularPrevisao(
        comGasto([1000, 2000, 3000, 4000, 5000, 6000]),
        hoje,
      )!;
      expect(p.minCent, 7000);
      expect(p.maxCent, 10000);
      expect(p.previsaoCent, 8500);
    });

    test('com valores repetidos corta só um', () {
      final p = calcularPrevisao(
        comGasto([1000, 1000, 1000, 5000, 5000]),
        hoje,
        nMeses: 5,
      )!;
      expect(p.minCent, 6000);
      expect(p.maxCent, 10000);
    });
  });

  group('base', () {
    final hoje = DateTime(2026, 7, 15);

    test('mês com total 0 excluído', () {
      final compras = [
        _compra(DateTime(2026, 6, 20), 6000),
        _compra(DateTime(2026, 4, 20), 4000),
        _compra(DateTime(2026, 3, 20), 5000),
        _compra(DateTime(2026, 2, 20), 2000),
        _compra(DateTime(2026, 1, 20), 1000),
      ];
      final p = calcularPrevisao(compras, hoje)!;
      expect(p.nMeses, 5);
      expect(p.primeiroMes, DateTime(2026, 1));
      expect(p.ultimoMes, DateTime(2026, 6));
      expect(p.previsaoCent, 4000);
      expect(p.minCent, 2000);
      expect(p.maxCent, 5000);
    });

    test('mês só com compras esperaTalao excluído', () {
      final compras = [
        _compra(DateTime(2026, 6, 20), 6000),
        _compra(DateTime(2026, 5, 20), 9000, espera: true),
        _compra(DateTime(2026, 4, 20), 4000),
        _compra(DateTime(2026, 3, 20), 5000),
        _compra(DateTime(2026, 2, 20), 2000),
        _compra(DateTime(2026, 1, 20), 1000),
      ];
      final p = calcularPrevisao(compras, hoje)!;
      expect(p.nMeses, 5);
      expect(p.primeiroMes, DateTime(2026, 1));
      expect(p.ultimoMes, DateTime(2026, 6));
      expect(p.previsaoCent, 4000);
      expect(p.minCent, 2000);
      expect(p.maxCent, 5000);
    });

    test('2 meses → null', () {
      final compras = [
        _compra(DateTime(2026, 6, 20), 1000),
        _compra(DateTime(2026, 5, 20), 2000),
      ];
      expect(calcularPrevisao(compras, hoje), isNull);
    });

    test('mês com compras mas nada depois do dia de hoje conta com 0', () {
      final compras = [
        _compra(DateTime(2026, 6, 20), 2000),
        _compra(DateTime(2026, 5, 10), 5000),
        _compra(DateTime(2026, 4, 20), 4000),
      ];
      final p = calcularPrevisao(compras, hoje)!;
      expect(p.nMeses, 3);
      expect(p.previsaoCent, 2000);
      expect(p.minCent, 0);
      expect(p.maxCent, 4000);
    });
  });

  group('não contam', () {
    final hoje = DateTime(2026, 7, 15);

    test('compras esperaTalao', () {
      final compras = [
        _compra(DateTime(2026, 7, 10), 1000),
        _compra(DateTime(2026, 7, 11), 5000, espera: true),
        for (var mes = 4; mes <= 6; mes++)
          _compra(DateTime(2026, mes, 20), 2000),
        _compra(DateTime(2026, 6, 21), 9000, espera: true),
      ];
      final p = calcularPrevisao(compras, hoje)!;
      expect(p.previsaoCent, 3000);
      expect(p.minCent, 3000);
      expect(p.maxCent, 3000);
      expect(p.nMeses, 3);
    });

    test('compras do mês atual depois de hoje', () {
      final compras = [
        _compra(DateTime(2026, 7, 10), 1000),
        _compra(DateTime(2026, 7, 20), 5000),
        for (var mes = 4; mes <= 6; mes++)
          _compra(DateTime(2026, mes, 20), 2000),
      ];
      final p = calcularPrevisao(compras, hoje)!;
      expect(p.previsaoCent, 3000);
      expect(p.minCent, 3000);
      expect(p.maxCent, 3000);
    });

    test('compras com mais de 6 meses', () {
      final compras = [
        _compra(DateTime(2025, 12, 20), 99999),
        for (var mes = 4; mes <= 6; mes++)
          _compra(DateTime(2026, mes, 20), 2000),
      ];
      final p = calcularPrevisao(compras, hoje)!;
      expect(p.previsaoCent, 2000);
      expect(p.minCent, 2000);
      expect(p.maxCent, 2000);
      expect(p.nMeses, 3);
    });
  });
}
