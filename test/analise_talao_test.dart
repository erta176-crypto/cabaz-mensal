import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/comparar/comparar_logica.dart';
import 'package:cabaz_mensal/features/historico/analise_talao.dart';
import 'package:flutter_test/flutter_test.dart';

final _diaCompra = DateTime(2026, 12, 1);

CompraResumo _compra({String lojaId = 'l1', DateTime? data}) => CompraResumo(
  id: 'c1',
  lojaId: lojaId,
  data: data ?? _diaCompra,
  totalCent: 0,
  poupancaCent: 0,
  origem: 'talao',
  rever: false,
  nLinhas: 0,
);

Artigo _artigo(String id, String nome, {Unidade unidade = Unidade.un}) =>
    Artigo(id: id, nome: nome, categoriaId: null, unidade: unidade);

RegistoPreco _registo(
  String id,
  DateTime data,
  int precoCent, {
  String artigoId = 'a1',
  String lojaId = 'l1',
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

LinhaCompra _linha({
  String? artigoId = 'a1',
  String? textoOriginal,
  int? quantidade = 1,
  int? pesoG,
  int? precoUnitCent,
  int descontoCent = 0,
  int pagoCent = 0,
}) => LinhaCompra(
  id: 'linha',
  compraId: 'c1',
  artigoId: artigoId,
  textoOriginal: textoOriginal,
  quantidade: quantidade,
  pesoG: pesoG,
  precoUnitCent: precoUnitCent,
  brutoCent: 0,
  descontoCent: descontoCent,
  pagoCent: pagoCent,
);

AnaliseCompra _analisar({
  required List<LinhaCompra> linhas,
  required Map<String, Artigo> artigos,
  required Map<String, List<RegistoPreco>> registos,
  String lojaId = 'l1',
}) => analisarCompra(
  compra: _compra(lojaId: lojaId),
  linhas: linhas,
  artigos: artigos,
  registosPorArtigo: registos,
);

void main() {
  final arroz = _artigo('a1', 'Arroz');

  group('D1 · base de uma linha', () {
    test('o registo do próprio dia não conta', () {
      final analise = _analisar(
        linhas: [_linha(precoUnitCent: 50)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r0', _diaCompra, 30),
            _registo('r1', DateTime(2026, 10, 1), 100),
            _registo('r2', DateTime(2026, 11, 1), 110),
          ],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.bom);
      expect(analise.linhas.single.referencia!.precoEscalaCent, 100);
    });

    test('a 183 dias conta', () {
      final analise = _analisar(
        linhas: [_linha(precoUnitCent: 90)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 6, 1), 90),
            _registo('r2', DateTime(2026, 7, 1), 100),
          ],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.bom);
    });

    test('a 184 dias não conta', () {
      final analise = _analisar(
        linhas: [_linha(precoUnitCent: 90)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 5, 31), 50),
            _registo('r2', DateTime(2026, 7, 1), 100),
          ],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.semBase);
    });

    test('outra loja conta', () {
      final analise = _analisar(
        linhas: [_linha(precoUnitCent: 100)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 100, lojaId: 'l2'),
            _registo('r2', DateTime(2026, 11, 1), 120, lojaId: 'l1'),
          ],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.bom);
      expect(analise.linhas.single.referencia!.lojaId, 'l2');
    });
  });

  group('D2 · escala', () {
    test('artigo kg: o preço da linha já é por kg', () {
      final analise = _analisar(
        linhas: [_linha(pesoG: 500, precoUnitCent: 800)],
        artigos: {'a1': _artigo('a1', 'Batata', unidade: Unidade.kg)},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 800),
            _registo('r2', DateTime(2026, 11, 1), 900),
          ],
        },
      );

      final linha = analise.linhas.single;
      expect(linha.estado, EstadoPreco.bom);
      expect(linha.escala, Escala.kg);
      expect(linha.precoEscalaCent, 800);
    });

    test('artigo un com medida no texto do talão compara em €/kg', () {
      final analise = _analisar(
        linhas: [_linha(textoOriginal: 'ARROZ 1KG', precoUnitCent: 300)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 130, texto: 'ARROZ 500G'),
            _registo('r2', DateTime(2026, 11, 1), 280, texto: 'ARROZ 1KG'),
          ],
        },
      );

      final linha = analise.linhas.single;
      expect(linha.escala, Escala.kg);
      expect(linha.referencia!.precoEscalaCent, 260);
      expect(linha.estado, EstadoPreco.caro);
      expect(linha.percentagem, 15);
    });

    test('registo sem medida não entra na base de uma linha com medida', () {
      final analise = _analisar(
        linhas: [_linha(textoOriginal: 'ARROZ 1KG', precoUnitCent: 300)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 280, texto: 'ARROZ 1KG'),
            _registo('r2', DateTime(2026, 11, 1), 100),
          ],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.semBase);
    });

    test('registo com medida não entra na base de uma linha sem medida', () {
      final analise = _analisar(
        linhas: [_linha(textoOriginal: 'ARROZ', precoUnitCent: 100)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 100, texto: 'ARROZ'),
            _registo('r2', DateTime(2026, 11, 1), 280, texto: 'ARROZ 1KG'),
          ],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.semBase);
    });

    test('linha sem preço unitário fica sem base', () {
      final analise = _analisar(
        linhas: [_linha()],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 100),
            _registo('r2', DateTime(2026, 11, 1), 120),
          ],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.semBase);
    });
  });

  group('D3 · mínimo de 2 registos', () {
    test('1 registo fica sem base', () {
      final analise = _analisar(
        linhas: [_linha(precoUnitCent: 100)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [_registo('r1', DateTime(2026, 10, 1), 100)],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.semBase);
    });

    test('2 registos já têm estado', () {
      final analise = _analisar(
        linhas: [_linha(precoUnitCent: 100)],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 100),
            _registo('r2', DateTime(2026, 11, 1), 120),
          ],
        },
      );

      expect(analise.linhas.single.estado, EstadoPreco.bom);
    });
  });

  test('D4 · empate no mínimo fica com o registo mais recente', () {
    final analise = _analisar(
      linhas: [_linha(precoUnitCent: 200)],
      artigos: {'a1': arroz},
      registos: {
        'a1': [
          _registo('r1', DateTime(2026, 7, 1), 200, lojaId: 'l2'),
          _registo('r2', DateTime(2026, 8, 1), 200, lojaId: 'l3'),
        ],
      },
    );

    final referencia = analise.linhas.single.referencia!;
    expect(referencia.lojaId, 'l3');
    expect(referencia.data, DateTime(2026, 8, 1));
  });

  group('D5 · estado e percentagem', () {
    List<AnaliseLinha> analisarPreco(int preco) => _analisar(
      linhas: [_linha(precoUnitCent: preco)],
      artigos: {'a1': arroz},
      registos: {
        'a1': [
          _registo('r1', DateTime(2026, 9, 1), 100),
          _registo('r2', DateTime(2026, 10, 1), 200),
        ],
      },
    ).linhas;

    test('p = r fica bom, sem percentagem', () {
      expect(analisarPreco(100).single.estado, EstadoPreco.bom);
      expect(analisarPreco(100).single.percentagem, isNull);
    });

    test('p abaixo do mínimo fica bom', () {
      expect(analisarPreco(95).single.estado, EstadoPreco.bom);
    });

    test('5 % acima fica perto, com N = 5', () {
      final linha = analisarPreco(105).single;
      expect(linha.estado, EstadoPreco.perto);
      expect(linha.percentagem, 5);
    });

    test('6 % acima fica caro, com N = 6', () {
      final linha = analisarPreco(106).single;
      expect(linha.estado, EstadoPreco.caro);
      expect(linha.percentagem, 6);
    });
  });

  group('D1b · desconto: compara o preço pago', () {
    test('o tomate do portão: 2,49 € com 0,70 € de desconto fica bom', () {
      final tomate = _artigo('a1', 'Tomate cherry 500 g');
      final analise = _analisar(
        linhas: [_linha(precoUnitCent: 249, descontoCent: 70, pagoCent: 179)],
        artigos: {'a1': tomate},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 225),
            _registo('r2', DateTime(2026, 11, 1), 230),
          ],
        },
      );

      final linha = analise.linhas.single;
      expect(linha.estado, EstadoPreco.bom);
      expect(linha.precoEscalaCent, 358);
      expect(linha.comDesconto, isTrue);
    });

    test('artigo kg com desconto compara o pago por kg', () {
      final analise = _analisar(
        linhas: [
          _linha(
            pesoG: 1562,
            precoUnitCent: 120,
            descontoCent: 30,
            pagoCent: 173,
          ),
        ],
        artigos: {'a1': _artigo('a1', 'Batata', unidade: Unidade.kg)},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 100),
            _registo('r2', DateTime(2026, 11, 1), 200),
          ],
        },
      );

      final linha = analise.linhas.single;
      expect(linha.precoEscalaCent, 111);
      expect(linha.comDesconto, isTrue);
    });

    test('artigo un com 2 unidades divide o pago por 2', () {
      final analise = _analisar(
        linhas: [
          _linha(
            quantidade: 2,
            precoUnitCent: 120,
            descontoCent: 40,
            pagoCent: 200,
          ),
        ],
        artigos: {'a1': arroz},
        registos: {
          'a1': [
            _registo('r1', DateTime(2026, 10, 1), 80),
            _registo('r2', DateTime(2026, 11, 1), 160),
          ],
        },
      );

      final linha = analise.linhas.single;
      expect(linha.precoEscalaCent, 100);
      expect(linha.comDesconto, isTrue);
    });

    test(
      'sem quantidade fica o preço de etiqueta e não conta como desconto',
      () {
        final analise = _analisar(
          linhas: [
            _linha(
              quantidade: null,
              precoUnitCent: 120,
              descontoCent: 20,
              pagoCent: 100,
            ),
          ],
          artigos: {'a1': arroz},
          registos: {
            'a1': [
              _registo('r1', DateTime(2026, 10, 1), 100),
              _registo('r2', DateTime(2026, 11, 1), 200),
            ],
          },
        );

        final linha = analise.linhas.single;
        expect(linha.precoEscalaCent, 120);
        expect(linha.comDesconto, isFalse);
      },
    );
  });

  test('contagens comBase, bons e caros', () {
    final analise = _analisar(
      linhas: [
        _linha(precoUnitCent: 100),
        _linha(precoUnitCent: 106),
        _linha(artigoId: null, precoUnitCent: 100),
        _linha(precoUnitCent: 101),
      ],
      artigos: {'a1': arroz},
      registos: {
        'a1': [
          _registo('r1', DateTime(2026, 9, 1), 100),
          _registo('r2', DateTime(2026, 10, 1), 200),
        ],
      },
    );

    expect(analise.linhas, hasLength(4));
    expect(analise.linhas[0].estado, EstadoPreco.bom);
    expect(analise.linhas[1].estado, EstadoPreco.caro);
    expect(analise.linhas[2].estado, EstadoPreco.semBase);
    expect(analise.linhas[3].estado, EstadoPreco.perto);
    expect(analise.comBase, 3);
    expect(analise.bons, 1);
    expect(analise.caros, 1);
  });
}
