import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/lista/sugestao_logica.dart';
import 'package:flutter_test/flutter_test.dart';

Artigo _artigo(String id, String nome, {Unidade unidade = Unidade.un}) =>
    Artigo(id: id, nome: nome, categoriaId: null, unidade: unidade);

Loja _loja(String id, String nome, {bool arquivada = false}) =>
    Loja(id: id, slug: id, nome: nome, arquivada: arquivada);

MediaCompra _media(
  String artigoId,
  String lojaId,
  double media, {
  int meses = 3,
}) =>
    MediaCompra(artigoId: artigoId, lojaId: lojaId, meses: meses, media: media);

ItemLista _item(
  String lojaId,
  String artigoId, {
  num qtd = 1,
  bool incluido = true,
  bool comprado = false,
}) => ItemLista(
  id: 'i1',
  lojaId: lojaId,
  artigoId: artigoId,
  qtdPadrao: qtd,
  qtd: qtd,
  incluido: incluido,
  comprado: comprado,
);

void main() {
  group('arredondarSugestao · un', () {
    test('ao inteiro mais próximo, mínimo 1', () {
      expect(arredondarSugestao(0.49, Unidade.un), 1);
      expect(arredondarSugestao(0.5, Unidade.un), 1);
      expect(arredondarSugestao(0.75, Unidade.un), 1);
      expect(arredondarSugestao(1.5, Unidade.un), 2);
      expect(arredondarSugestao(2.25, Unidade.un), 2);
      expect(arredondarSugestao(4.5, Unidade.un), 5);
    });
  });

  group('arredondarSugestao · kg', () {
    test('aos 100 g mais próximos, mínimo 100 g', () {
      expect(arredondarSugestao(0.04, Unidade.kg), closeTo(0.1, 1e-9));
      expect(arredondarSugestao(0.049, Unidade.kg), closeTo(0.1, 1e-9));
      expect(arredondarSugestao(0.15, Unidade.kg), closeTo(0.2, 1e-9));
      expect(arredondarSugestao(1.641, Unidade.kg), closeTo(1.6, 1e-9));
      expect(arredondarSugestao(1.966, Unidade.kg), closeTo(2.0, 1e-9));
    });
  });

  group('montarSugestoes', () {
    final artigos = [
      _artigo('a1', 'Leite'),
      _artigo('a2', 'Banana', unidade: Unidade.kg),
    ];
    final lojas = [_loja('l1', 'Lidl'), _loja('l2', 'Pingo Doce')];

    test('artigo já na lista com qtd maior: desmarcado, com a qtd atual', () {
      final r = montarSugestoes(
        medias: [_media('a1', 'l1', 4.0)],
        artigos: artigos,
        lojas: lojas,
        itens: [_item('l1', 'a1', qtd: 5)],
        precos: const [],
      );
      expect(r.single.sugerida, 4);
      expect(r.single.naLista, 5);
      expect(r.single.marcadaInicial, isFalse);
      expect(r.single.qtdInicial, 5);
    });

    test('artigo já na lista com qtd menor: marcado, com a sugestão', () {
      final r = montarSugestoes(
        medias: [_media('a1', 'l1', 4.0)],
        artigos: artigos,
        lojas: lojas,
        itens: [_item('l1', 'a1', qtd: 1)],
        precos: const [],
      );
      expect(r.single.naLista, 1);
      expect(r.single.marcadaInicial, isTrue);
      expect(r.single.qtdInicial, 4);
    });

    test(
      'linha com incluido = false: fora da lista, marcada, com anterior',
      () {
        final item = _item('l1', 'a1', qtd: 1, incluido: false);
        final r = montarSugestoes(
          medias: [_media('a1', 'l1', 4.0)],
          artigos: artigos,
          lojas: lojas,
          itens: [item],
          precos: const [],
        );
        expect(r.single.naLista, isNull);
        expect(r.single.marcadaInicial, isTrue);
        expect(r.single.qtdInicial, 4);
        expect(r.single.anterior, same(item));
      },
    );

    test('no carrinho: aparece desmarcado mesmo com a sugestão maior', () {
      final r = montarSugestoes(
        medias: [_media('a1', 'l1', 4.0)],
        artigos: artigos,
        lojas: lojas,
        itens: [_item('l1', 'a1', qtd: 1, comprado: true)],
        precos: const [],
      );
      expect(r.single.noCarrinho, isTrue);
      expect(r.single.naLista, 1);
      expect(r.single.marcadaInicial, isFalse);
      expect(r.single.qtdInicial, 4);
    });

    test('loja arquivada fica de fora', () {
      final r = montarSugestoes(
        medias: [_media('a1', 'l1', 4.0)],
        artigos: artigos,
        lojas: [_loja('l1', 'Lidl', arquivada: true)],
        itens: const [],
        precos: const [],
      );
      expect(r, isEmpty);
    });

    test('artigo que já não existe fica de fora', () {
      final r = montarSugestoes(
        medias: [_media('a9', 'l1', 4.0)],
        artigos: artigos,
        lojas: lojas,
        itens: const [],
        precos: const [],
      );
      expect(r, isEmpty);
    });

    test('ordem por loja e depois por nome', () {
      final r = montarSugestoes(
        medias: [
          _media('a3', 'l1', 2.0),
          _media('a1', 'l2', 2.0),
          _media('a2', 'l2', 2.0),
        ],
        artigos: [
          _artigo('a1', 'Zebra'),
          _artigo('a2', 'Abacaxi'),
          _artigo('a3', 'Melão'),
        ],
        lojas: [_loja('l2', 'Pingo Doce'), _loja('l1', 'Lidl')],
        itens: const [],
        precos: const [],
      );
      expect(r.map((l) => l.artigo.nome), ['Abacaxi', 'Zebra', 'Melão']);
    });

    test('precoCent: preenchido quando há preço, nulo quando não há', () {
      final r = montarSugestoes(
        medias: [_media('a1', 'l1', 2.0), _media('a2', 'l1', 2.0)],
        artigos: artigos,
        lojas: [lojas.first],
        itens: const [],
        precos: [
          PrecoAtual(
            artigoId: 'a1',
            lojaId: 'l1',
            precoCent: 199,
            data: DateTime(2026, 10, 1),
          ),
        ],
      );
      expect(r.firstWhere((l) => l.artigo.id == 'a1').precoCent, 199);
      expect(r.firstWhere((l) => l.artigo.id == 'a2').precoCent, isNull);
    });

    test('medias vazia devolve lista vazia', () {
      final r = montarSugestoes(
        medias: const [],
        artigos: artigos,
        lojas: lojas,
        itens: const [],
        precos: const [],
      );
      expect(r, isEmpty);
    });
  });
}
