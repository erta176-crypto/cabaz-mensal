import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/artigos/preco_visto_logica.dart';
import 'package:flutter_test/flutter_test.dart';

Artigo _artigo(String id, {String? ean, bool ativo = true}) => Artigo(
  id: id,
  nome: 'Artigo $id',
  categoriaId: null,
  unidade: Unidade.un,
  ativo: ativo,
  ean: ean,
);

RegistoPreco _registo(
  String id,
  String lojaId,
  DateTime data,
  int precoCent, {
  String? texto,
}) => RegistoPreco(
  id: id,
  artigoId: 'a1',
  lojaId: lojaId,
  data: data,
  precoCent: precoCent,
  origem: OrigemPreco.talao,
  texto: texto,
);

void main() {
  group('artigoPeloCodigo', () {
    test('lista vazia → SemCodigo', () {
      expect(artigoPeloCodigo(const [], const []), isA<SemCodigo>());
    });

    test('"123" → SemCodigo', () {
      expect(artigoPeloCodigo(const ['123'], const []), isA<SemCodigo>());
    });

    test('UPC-A de 12 dígitos acha o artigo com o EAN-13 com 0 à frente', () {
      final resultado = artigoPeloCodigo(
        const ['012345678905'],
        [_artigo('a1', ean: '0012345678905')],
      );
      expect(
        resultado,
        isA<ArtigoAchado>().having((r) => r.artigo.id, 'artigo', 'a1'),
      );
    });

    test('o primeiro código válido ganha', () {
      final resultado = artigoPeloCodigo(
        const ['nao-e-codigo', '5901234123457', '0012345678905'],
        [
          _artigo('a1', ean: '5901234123457'),
          _artigo('a2', ean: '0012345678905'),
        ],
      );
      expect(
        resultado,
        isA<ArtigoAchado>().having((r) => r.artigo.id, 'artigo', 'a1'),
      );
    });

    test('ativo ganha ao desativado com o mesmo EAN', () {
      final resultado = artigoPeloCodigo(
        const ['5901234123457'],
        [
          _artigo('desativado', ean: '5901234123457', ativo: false),
          _artigo('ativo', ean: '5901234123457'),
        ],
      );
      expect(
        resultado,
        isA<ArtigoAchado>().having((r) => r.artigo.id, 'artigo', 'ativo'),
      );
    });

    test('só desativado → ArtigoDesativado', () {
      final resultado = artigoPeloCodigo(
        const ['5901234123457'],
        [_artigo('a1', ean: '5901234123457', ativo: false)],
      );
      expect(
        resultado,
        isA<ArtigoDesativado>().having((r) => r.artigo.id, 'artigo', 'a1'),
      );
    });

    test('nenhum → CodigoNovo com o EAN normalizado', () {
      final resultado = artigoPeloCodigo(
        const ['012345678905'],
        [_artigo('a1')],
      );
      expect(
        resultado,
        isA<CodigoNovo>().having((r) => r.ean, 'ean', '0012345678905'),
      );
    });
  });

  group('ultimoNaLoja e textoDaEmbalagem', () {
    test('ignoram outras lojas; o último ganha', () {
      final registos = [
        _registo('r1', 'l1', DateTime(2026, 12, 1), 129, texto: 'LEITE UHT 1L'),
        _registo('r2', 'l2', DateTime(2026, 12, 2), 99, texto: 'OUTRA LOJA'),
        _registo(
          'r3',
          'l1',
          DateTime(2026, 12, 3),
          139,
          texto: 'LEITE UHT 1,5L',
        ),
      ];
      expect(ultimoNaLoja(registos, 'l1')?.id, 'r3');
      expect(textoDaEmbalagem(registos, 'l1'), 'LEITE UHT 1,5L');
    });

    test('um registo mais recente sem texto não apaga o texto do anterior', () {
      final registos = [
        _registo('r1', 'l1', DateTime(2026, 12, 1), 129, texto: 'LEITE UHT 1L'),
        _registo('r2', 'l1', DateTime(2026, 12, 2), 139),
      ];
      expect(ultimoNaLoja(registos, 'l1')?.id, 'r2');
      expect(textoDaEmbalagem(registos, 'l1'), 'LEITE UHT 1L');
    });

    test('sem registos → null', () {
      expect(ultimoNaLoja(const [], 'l1'), isNull);
      expect(textoDaEmbalagem(const [], 'l1'), isNull);
      final registos = [_registo('r1', 'l2', DateTime(2026, 12, 1), 129)];
      expect(ultimoNaLoja(registos, 'l1'), isNull);
      expect(textoDaEmbalagem(registos, 'l1'), isNull);
    });
  });

  group('loja guardada', () {
    final agora = DateTime.utc(2026, 12, 8, 18);

    test('1 h 59 min → id', () {
      final valor = valorLojaGuardada(
        'l1',
        agora.subtract(const Duration(hours: 1, minutes: 59)),
      );
      expect(lojaGuardada(valor, agora), 'l1');
    });

    test('2 h → null', () {
      final valor = valorLojaGuardada(
        'l1',
        agora.subtract(const Duration(hours: 2)),
      );
      expect(lojaGuardada(valor, agora), isNull);
    });

    test('valor sem | ou com data inválida → null', () {
      expect(lojaGuardada('l1', agora), isNull);
      expect(lojaGuardada('l1|nao-e-data', agora), isNull);
      expect(lojaGuardada(null, agora), isNull);
    });

    test('ida e volta com valorLojaGuardada', () {
      final valor = valorLojaGuardada('l1', agora);
      expect(valor.startsWith('l1|'), isTrue);
      expect(lojaGuardada(valor, agora), 'l1');
    });
  });

  group('precoDoCampo', () {
    test('vírgula e ponto dão o mesmo', () {
      expect(precoDoCampo('1,29'), 129);
      expect(precoDoCampo('1.29'), 129);
    });

    test('zero, vazio e texto inválido → null', () {
      expect(precoDoCampo('0'), isNull);
      expect(precoDoCampo(''), isNull);
      expect(precoDoCampo('abc'), isNull);
    });
  });
}
