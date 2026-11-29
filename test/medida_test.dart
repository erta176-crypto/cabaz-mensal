import 'package:cabaz_mensal/domain/medida.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

const _g = TipoMedida.g;
const _ml = TipoMedida.ml;

RegistoPreco _registo({String? texto, String loja = 'l1'}) => RegistoPreco(
  id: 'r1',
  artigoId: 'a1',
  lojaId: loja,
  data: DateTime(2026, 9, 1),
  precoCent: 199,
  origem: OrigemPreco.talao,
  texto: texto,
);

void main() {
  group('medidaDeTexto', () {
    const casos = <String, Medida>{
      'ARROZ BASMATI 1KG': Medida(1000, _g),
      'Arroz agulha 1 kg': Medida(1000, _g),
      'FARINHA 0.5 Kg': Medida(500, _g),
      'QUEIJO 0,25KG': Medida(250, _g),
      'BOLACHA 200G': Medida(200, _g),
      'MANTEIGA 250 GR': Medida(250, _g),
      'LEITE M.GORDO 1L': Medida(1000, _ml),
      'AGUA 1,5 LT': Medida(1500, _ml),
      'SUMO 200ML': Medida(200, _ml),
      'CERVEJA 33CL': Medida(330, _ml),
      'AGUA 6X1,5L': Medida(9000, _ml),
      'IOGURTE 4X50G': Medida(200, _g),
      'IOGURTE 4 x 125 g': Medida(500, _g),
      'IOGURTE4X125G': Medida(500, _g),
      'AGUA 12X1,5L': Medida(18000, _ml),
      'MANTEIGA 250 G1,59 x 2': Medida(250, _g),
      'SUMO 200ML 3 X 0,89': Medida(200, _ml),
      'LEITE 1,5% 1L': Medida(1000, _ml),
      'AZEITE 75CL': Medida(750, _ml),
      'BATATA 25KG': Medida(25000, _g),
      'GARRAFAO 10L': Medida(10000, _ml),
    };
    for (final MapEntry(key: texto, value: esperada) in casos.entries) {
      test(texto, () => expect(medidaDeTexto(texto), esperada));
    }

    const semMedida = [
      'ARROZ BASMATI',
      'ARROZ BASMATI XXL',
      'OVOS 12L', // tamanho L, não litros
      'SACOS LIXO 30L',
      'RACAO 30KG',
      'IOGURTE 2X250', // sem unidade
      'OVOS 12 UN',
      'DETERGENTE 40 DOS',
      'DETERGENTE 40 DOSES',
      'AGUA 0L',
      'PAO 0 G',
      'MACAS 2 GRANDES',
      'LEITE 1', // nome cortado sem unidade
      'CHA 20 LIMAO',
      '',
    ];
    for (final texto in semMedida) {
      test('sem medida: "$texto"', () => expect(medidaDeTexto(texto), isNull));
    }
  });

  test('precoPorMilCent arredonda em cêntimos inteiros', () {
    expect(precoPorMilCent(199, const Medida(500, _g)), 398);
    expect(precoPorMilCent(100, const Medida(300, _g)), 333);
    expect(precoPorMilCent(200, const Medida(300, _ml)), 667);
    expect(precoPorMilCent(249, const Medida(1000, _g)), 249);
  });

  test('chaveEmbalagem normaliza o texto; sem texto fica só a loja', () {
    expect(chaveEmbalagem('l1', '  Arroz Basmáti '), 'l1|arroz basmati');
    expect(chaveEmbalagem('l1', null), 'l1|');
  });

  group('medidaDoRegisto', () {
    const manual = Medida(5000, _g);
    final embalagens = {'l1|arroz 1kg': manual, 'l1|': manual};

    test('primeiro a definida à mão (mesma loja e texto)', () {
      final r = medidaDoRegisto(
        _registo(texto: 'ARROZ 1KG'),
        embalagens,
        'Arroz 500 g',
      );
      expect(r, (medida: manual, origem: OrigemMedida.definida));
    });

    test('registo sem texto usa a chave "loja|"', () {
      final r = medidaDoRegisto(_registo(), embalagens, 'Arroz');
      expect(r?.origem, OrigemMedida.definida);
    });

    test('depois a do texto do talão', () {
      final r = medidaDoRegisto(
        _registo(texto: 'ARROZ 1KG', loja: 'l2'),
        embalagens,
        'Arroz 500 g',
      );
      expect(r, (medida: const Medida(1000, _g), origem: OrigemMedida.texto));
    });

    test('depois a do nome do artigo', () {
      final r = medidaDoRegisto(
        _registo(texto: 'ARROZ', loja: 'l2'),
        embalagens,
        'Arroz 500 g',
      );
      expect(r, (medida: const Medida(500, _g), origem: OrigemMedida.nome));
    });

    test('senão, desconhecida', () {
      expect(
        medidaDoRegisto(
          _registo(texto: 'ARROZ', loja: 'l2'),
          const {},
          'Arroz',
        ),
        isNull,
      );
    });
  });

  group('JSON das embalagens', () {
    test('ida e volta', () {
      final m = {'l1|arroz': const Medida(1000, _g)};
      final json = embalagensParaJson(m);
      expect(json, {
        'l1|arroz': {'qtd': 1000, 'medida': 'g'},
      });
      expect(embalagensDeJson(json), m);
    });

    test('em falta ou inválido não rebenta', () {
      expect(embalagensDeJson(null), isEmpty);
      expect(
        embalagensDeJson({
          'a': {'qtd': 0, 'medida': 'g'},
          'b': {'qtd': 10, 'medida': 'un'},
          'c': 'x',
        }),
        isEmpty,
      );
    });
  });
}
