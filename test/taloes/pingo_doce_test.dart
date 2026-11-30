import 'dart:io';

import 'package:cabaz_mensal/import/taloes/pingo_doce.dart';
import 'package:cabaz_mensal/import/taloes/talao.dart';
import 'package:flutter_test/flutter_test.dart';

String _fixture([String nome = 'pingo_doce']) =>
    File('test/fixtures/taloes/$nome.txt')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');

void main() {
  late TalaoLido t;
  setUp(() => t = lerPingoDoce(_fixture())!);

  test('cabeçalho: loja, local, data e número', () {
    expect(t.loja, 'Pingo Doce');
    expect(t.local, 'Pingo Doce Vila Ficticia Centro');
    expect(t.data, DateTime(2026, 10, 5));
    expect(t.numero, 'FS 0000000000000/000001');
  });

  test('peso com 3 casas e "KG" no texto', () {
    final l = t.linhas[0];
    expect(l.texto, 'PESCADA POSTA KG');
    expect(l.pesoG, 332);
    expect(l.quantidade, isNull);
    expect(l.precoUnitCent, 1000);
    expect(l.brutoCent, 332);
    expect(l.descontoCent, 32); // Poupança Imediata
    expect(l.seccao, 'PEIXARIA');
  });

  test('quantidade inteira (2,000 X …) e peso sem "KG" (1,250 X …)', () {
    expect(t.linhas[1].texto, 'SALADA MISTA');
    expect(t.linhas[1].quantidade, 2);
    expect(t.linhas[1].pesoG, isNull);
    expect(t.linhas[1].precoUnitCent, 90);
    expect(t.linhas[2].texto, 'MAÇÃ GALA');
    expect(t.linhas[2].pesoG, 1250);
    expect(t.linhas[2].seccao, 'FRUTAS E VEGETAIS');
  });

  test('linha sem X: quantidade 1; secção com "+"', () {
    final l = t.linhas[3];
    expect(l.texto, 'BOLACHA MARIA');
    expect(l.quantidade, 1);
    expect(l.precoUnitCent, 120);
    expect(l.descontoCent, 20);
    expect(l.seccao, 'MERCEARIA + PET FOOD');
    expect(t.linhas[4].quantidade, 3);
    // Outras promoções do artigo: "Exclusivo APP/Poupa Mais (0,05)".
    expect(t.linhas[4].descontoCent, 5);
  });

  test('desconto da compra, total a pagar e soma que bate', () {
    expect(t.linhas, hasLength(5));
    expect(t.descontoCompraCent, 200);
    expect(t.totalCent, 955); // TOTAL A PAGAR, não TOTAL
    expect(t.naoReconhecidas, isEmpty);
    expect(t.bate, isTrue);
  });

  test('linha estranha fica de fora e a soma deixa de bater', () {
    final r = lerPingoDoce(
      _fixture().replaceFirst(
        ' E BOLACHA MARIA 1,20',
        ' E BOLACHA MARIA 1,20\n ??? LINHA ESTRANHA',
      ),
    )!;
    expect(r.naoReconhecidas, ['??? LINHA ESTRANHA']);
    expect(r.bate, isTrue);

    final m = lerPingoDoce(
      _fixture().replaceFirst('9,55\nPagamentos', '9,70\nPagamentos'),
    )!;
    expect(m.bate, isFalse);
  });

  test('texto de outra loja → null', () {
    expect(lerPingoDoce('LIDL & Cia - SITIO\nEUR\nTotal 1,00'), isNull);
  });

  test('Pingo Doce sem data → FormatException', () {
    expect(
      () => lerPingoDoce(
        _fixture().replaceFirst('Data de emissão:05/10/2026', ''),
      ),
      throwsFormatException,
    );
  });

  // "N X preço" na mesma linha, sem as 3 casas decimais na quantidade: o
  // talão de 22/11/2026 trazia "BECHAMEL PD 200ML 3 X 0,89 2,67".
  group('talão mínimo com "N X preço"', () {
    TalaoLido minimo(String linha, String total) => lerPingoDoce(
      'Pingo Doce - Distribuição Alimentar, S.A.\n'
      'Artigos\n'
      '$linha\n'
      'Resumo\n'
      'TOTAL A PAGAR $total\n'
      '1ª Via Original Data de emissão:22/11/2026',
    )!;

    test('quantidade inteira sem vírgula: 3 X 0,89 2,67', () {
      final b = minimo(' C BECHAMEL PD 200ML 3 X 0,89 2,67', '2,67');
      final l = b.linhas.single;
      expect(l.texto, 'BECHAMEL PD 200ML');
      expect(l.quantidade, 3);
      expect(l.pesoG, isNull);
      expect(l.precoUnitCent, 89);
      expect(l.brutoCent, 267);
      expect(b.bate, isTrue);
    });

    test('quantidade com 3 casas e ",000": continua em unidades', () {
      final l = minimo(
        ' C SALADA MISTA 3,000 X 0,90 2,70',
        '2,70',
      ).linhas.single;
      expect((l.quantidade, l.pesoG), (3, null));
      expect((l.precoUnitCent, l.brutoCent), (90, 270));
    });

    test('quantidade com vírgula e sem ",000": continua em peso', () {
      final l = minimo(
        ' C PESCADA POSTA 0,452 X 1,99 0,90',
        '0,90',
      ).linhas.single;
      expect((l.quantidade, l.pesoG), (null, 452));
      expect((l.precoUnitCent, l.brutoCent), (199, 90));
    });

    test('nome terminado em " KG": continua em peso', () {
      final l = minimo(
        ' C PESCADA POSTA KG 2,000 X 10,00 20,00',
        '20,00',
      ).linhas.single;
      expect((l.quantidade, l.pesoG), (null, 2000));
    });

    test('linha simples: continua a dar 1 unidade', () {
      final l = minimo(' C PAO 1,20', '1,20').linhas.single;
      expect(l.texto, 'PAO');
      expect((l.quantidade, l.pesoG), (1, null));
      expect((l.precoUnitCent, l.brutoCent), (120, 120));
    });
  });

  // Texto do OCR de um talão em papel (fictício, com os erros vistos na
  // fotografia real): logótipo antes do cabeçalho, "Distritbuição" sem espaço
  // antes do hífen, "x" minúsculo e a poupança numa linha à parte, antes ou
  // depois do texto.
  group('Pingo Doce em papel (OCR)', () {
    final papel = _fixture('pingo_doce_papel');
    final p = lerPingoDoce(papel)!;

    test('reconhece o cabeçalho estragado; sem local; data', () {
      expect(p.loja, 'Pingo Doce');
      expect(p.local, isNull); // a primeira linha é o logótipo
      expect(p.data, DateTime(2026, 10, 31));
    });

    test('peso com "x" minúsculo', () {
      final pera = p.linhas[2];
      expect(pera.texto, 'PERA ROCHA');
      expect((pera.pesoG, pera.precoUnitCent, pera.brutoCent), (406, 699, 284));
    });

    test('poupança numa linha à parte, antes ou depois do texto', () {
      expect(p.linhas.map((l) => l.descontoCent), [0, 0, 41, 20]);
      expect(p.linhas.last.seccao, 'PRODUTOS PESSOAIS');
      expect(p.naoReconhecidas, isEmpty);
      expect((p.totalCent, p.bate), (850, true));
    });

    test('"Descontos Extra" não se junta a um valor solto', () {
      final m = lerPingoDoce(
        papel.replaceFirst(
          'Resumo\n',
          'Descontos Extra\n(1,00)\nSaldo Pingo Doce\nResumo\n',
        ),
      )!;
      expect(m.descontoCompraCent, 100);
      expect(m.naoReconhecidas, isEmpty);
    });
  });
}
