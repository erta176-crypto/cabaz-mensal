import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/features/estatisticas/cores.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (claro, escuro) = la > lb ? (la, lb) : (lb, la);
  return (claro + 0.05) / (escuro + 0.05);
}

void main() {
  group('localSemLoja', () {
    test('tira o nome da loja do início, sem maiúsculas nem acentos', () {
      expect(
        localSemLoja('Pingo Doce Monteficticio Colinas', 'Pingo Doce'),
        'Monteficticio Colinas',
      );
      expect(
        localSemLoja('PINGO DOCE - Vila Inventada', 'Pingo Doce'),
        'Vila Inventada',
      );
      expect(localSemLoja('Intermarche Serra', 'Intermarché'), 'Serra');
      expect(localSemLoja('E.Leclerc Aldeficta', 'E.Leclerc'), 'Aldeficta');
      expect(localSemLoja('E. Leclerc Aldeficta', 'E.Leclerc'), 'Aldeficta');
    });

    test('sem o nome da loja à frente fica igual', () {
      expect(localSemLoja('Monteficticio', 'Pingo Doce'), 'Monteficticio');
      expect(
        localSemLoja('Pingo Monteficticio', 'Pingo Doce'),
        'Pingo Monteficticio',
      );
      expect(localSemLoja('Lidlândia', 'Lidl'), 'Lidlândia');
    });

    test('só o nome da loja ou sem local → null', () {
      expect(localSemLoja('Pingo Doce', 'Pingo Doce'), isNull);
      expect(localSemLoja(null, 'Pingo Doce'), isNull);
      expect(localSemLoja('  ', 'Lidl'), isNull);
    });
  });

  group('mesesDoGrafico', () {
    final hoje = DateTime(2026, 11, 29);

    test('12 meses até ao mês atual, o mais antigo primeiro', () {
      final m = mesesDoGrafico(Periodo.ultimos12Meses, hoje);
      expect(m, hasLength(12));
      expect(m.first, DateTime(2025, 12));
      expect(m.last, DateTime(2026, 11));
    });

    test('os meses do período, no máximo 12', () {
      expect(mesesDoGrafico(Periodo.esteMes, hoje), [DateTime(2026, 11)]);
      expect(mesesDoGrafico(Periodo.ultimos3Meses, hoje), [
        DateTime(2026, 9),
        DateTime(2026, 10),
        DateTime(2026, 11),
      ]);
      expect(mesesDoGrafico(Periodo.esteAno, hoje), hasLength(11));
      expect(mesesDoGrafico(Periodo.tudo, hoje), hasLength(12));
      expect(mesesDoGrafico(Periodo.tudo, hoje).first, DateTime(2025, 12));
    });
  });

  test('iniciaisLoja', () {
    expect(iniciaisLoja('Pingo Doce'), 'PD');
    expect(iniciaisLoja('E.Leclerc'), 'EL');
    expect(iniciaisLoja('Lidl'), 'Li');
    expect(iniciaisLoja('intermarché'), 'In');
    expect(iniciaisLoja('X'), 'X');
    expect(iniciaisLoja('--'), '?');
  });

  // As iniciais do logótipo são letra grande (22 px negrito): basta 3:1.
  test('textoSobre: ≥ 3:1 nas cores das cadeias e nas guardadas', () {
    for (final cor in [
      Cores.lojaLidl,
      Cores.lojaMercadona,
      Cores.lojaPingoDoce,
      Cores.lojaIntermarche,
      Cores.azul,
      const Color(0xFF2A78D6),
      const Color(0xFF0B5FB0),
      const Color(0xFF1BAF7A),
      const Color(0xFFEB6834),
    ]) {
      expect(
        _contraste(textoSobre(cor), cor),
        greaterThanOrEqualTo(3),
        reason: '$cor',
      );
    }
    expect(textoSobre(Cores.azul), const Color(0xFFFFFFFF));
    expect(textoSobre(Cores.lojaLidl), Cores.texto);
  });
}
