import 'package:cabaz_mensal/domain/medida.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/domain/produto_online.dart';
import 'package:cabaz_mensal/features/comparar/comparar_logica.dart';
import 'package:flutter_test/flutter_test.dart';

final _hoje = DateTime(2026, 11, 30);

final _lojas = [
  _loja('l1', 'pingo-doce', 'Pingo Doce'),
  _loja('l2', 'lidl', 'Lidl'),
];

Loja _loja(String id, String slug, String nome, {bool arquivada = false}) =>
    Loja(id: id, slug: slug, nome: nome, arquivada: arquivada);

Artigo _artigo(
  String id,
  String nome, {
  Unidade unidade = Unidade.un,
  bool ativo = true,
  Map<String, Medida> embalagens = const {},
}) => Artigo(
  id: id,
  nome: nome,
  categoriaId: null,
  unidade: unidade,
  ativo: ativo,
  embalagens: embalagens,
);

RegistoPreco _registo(
  String id,
  String artigoId,
  String lojaId,
  DateTime data,
  int precoCent, {
  String? texto,
}) => RegistoPreco(
  id: id,
  artigoId: artigoId,
  lojaId: lojaId,
  data: data,
  precoCent: precoCent,
  origem: OrigemPreco.manual,
  texto: texto,
);

ProdutoOnline _produtoOnline(
  String nome,
  int precoCent, {
  String codigo = 'c1',
  String cadeia = 'pingo-doce',
  String? marca,
  bool porKg = false,
  String? medida,
  bool desatualizado = false,
  DateTime? obtidoEm,
}) => ProdutoOnline(
  cadeia: cadeia,
  codigo: codigo,
  nome: nome,
  marca: marca,
  precoCent: precoCent,
  porKg: porKg,
  medida: medida,
  obtidoEm: obtidoEm ?? DateTime.utc(2026, 11, 30, 4, 35),
  desatualizado: desatualizado,
);

List<SecaoComparacao> _comparar({
  String pesquisa = 'produto',
  List<Artigo> artigos = const [],
  List<Loja> lojas = const [],
  List<RegistoPreco> ultimos = const [],
  List<ProdutoOnline> online = const [],
}) => compararOfertas(
  pesquisa: pesquisa,
  artigos: artigos,
  lojas: lojas,
  ultimos: ultimos,
  online: online,
  hoje: _hoje,
);

void main() {
  group('pesquisa', () {
    test('todas as palavras, sem acentos e sem maiúsculas', () {
      final artigos = [_artigo('a1', 'Atum em óleo')];
      final registos = [_registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 100)];
      expect(
        _comparar(
          pesquisa: 'atum oleo',
          artigos: artigos,
          lojas: _lojas,
          ultimos: registos,
        ),
        isNotEmpty,
      );
      expect(
        _comparar(
          pesquisa: 'atum azeite',
          artigos: artigos,
          lojas: _lojas,
          ultimos: registos,
        ),
        isEmpty,
      );
      expect(
        _comparar(
          pesquisa: 'ÓLEO',
          artigos: artigos,
          lojas: _lojas,
          ultimos: registos,
        ),
        isNotEmpty,
      );
    });

    test('menos de 2 letras depois de aparar: vazio', () {
      final artigos = [_artigo('a1', 'Atum')];
      final registos = [_registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 100)];
      expect(
        _comparar(pesquisa: 'a', artigos: artigos, ultimos: registos),
        isEmpty,
      );
      expect(
        _comparar(pesquisa: '  a ', artigos: artigos, ultimos: registos),
        isEmpty,
      );
    });

    test('o online bate pela marca', () {
      expect(
        _comparar(
          pesquisa: 'bimbo',
          lojas: _lojas,
          online: [_produtoOnline('Pão de forma', 199, marca: 'Bimbo')],
        ),
        isNotEmpty,
      );
    });
  });

  group('escalas', () {
    Oferta unica(List<SecaoComparacao> s) => s.single.ofertas.single;

    test('artigo kg: o preço já é por kg', () {
      final s = _comparar(
        artigos: [_artigo('a1', 'Produto Banana', unidade: Unidade.kg)],
        lojas: _lojas,
        ultimos: [_registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 119)],
      );
      expect(s.single.escala, Escala.kg);
      expect(unica(s).precoEscalaCent, 119);
    });

    test('artigo un com tamanho no texto do registo', () {
      final kg = _comparar(
        artigos: [_artigo('a1', 'Produto Arroz')],
        lojas: _lojas,
        ultimos: [
          _registo(
            'r1',
            'a1',
            'l1',
            DateTime(2026, 11, 1),
            150,
            texto: '500 g',
          ),
        ],
      );
      expect(kg.single.escala, Escala.kg);
      expect(unica(kg).precoEscalaCent, 300);

      final litro = _comparar(
        artigos: [_artigo('a1', 'Produto Leite')],
        lojas: _lojas,
        ultimos: [
          _registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 100, texto: '1 L'),
        ],
      );
      expect(litro.single.escala, Escala.litro);
      expect(unica(litro).precoEscalaCent, 100);
    });

    test('artigo un com tamanho no nome', () {
      final s = _comparar(
        artigos: [_artigo('a1', 'Produto Arroz 1 kg')],
        lojas: _lojas,
        ultimos: [_registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 120)],
      );
      expect(s.single.escala, Escala.kg);
      expect(unica(s).precoEscalaCent, 120);
    });

    test('artigo un com tamanho definido à mão (embalagens)', () {
      final s = _comparar(
        artigos: [
          _artigo(
            'a1',
            'Produto Café',
            embalagens: {'l1|': const Medida(250, TipoMedida.g)},
          ),
        ],
        lojas: _lojas,
        ultimos: [_registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 200)],
      );
      expect(s.single.escala, Escala.kg);
      expect(unica(s).precoEscalaCent, 800);
    });

    test('online por_kg', () {
      final s = _comparar(
        lojas: _lojas,
        online: [_produtoOnline('Produto Banana', 119, porKg: true)],
      );
      expect(s.single.escala, Escala.kg);
      expect(unica(s).precoEscalaCent, 119);
    });

    test('online com medida em litros ou por unidade', () {
      final litro = _comparar(
        lojas: _lojas,
        online: [
          _produtoOnline('Produto Leite', 89, medida: '0.2 L | 4,45 €/L'),
        ],
      );
      expect(litro.single.escala, Escala.litro);
      expect(unica(litro).precoEscalaCent, 445);

      final unidade = _comparar(
        lojas: _lojas,
        online: [
          _produtoOnline('Produto Ovos', 27, medida: '12 Un | 0,27 €/Un'),
        ],
      );
      expect(unidade.single.escala, Escala.unidade);
      expect(unica(unidade).precoEscalaCent, 27);
    });
  });

  test('nunca se misturam escalas', () {
    final s = _comparar(
      pesquisa: 'atum',
      artigos: [
        _artigo('a1', 'Atum', unidade: Unidade.kg),
        _artigo('a2', 'Atum'),
      ],
      lojas: _lojas,
      ultimos: [
        _registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 1000),
        _registo('r2', 'a2', 'l1', DateTime(2026, 11, 1), 300),
      ],
    );
    expect(s.map((x) => x.escala), [Escala.kg, Escala.unidade]);
  });

  group('ordem e marcas', () {
    test(
      'três que contam: a primeira é a mais barata e as outras têm o +N %',
      () {
        final s = _comparar(
          artigos: [
            _artigo('a1', 'Produto A'),
            _artigo('a2', 'Produto B'),
            _artigo('a3', 'Produto C'),
          ],
          lojas: _lojas,
          ultimos: [
            _registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 100),
            _registo('r2', 'a2', 'l1', DateTime(2026, 11, 1), 150),
            _registo('r3', 'a3', 'l1', DateTime(2026, 11, 1), 133),
          ],
        ).single;
        expect(s.ofertas.map((o) => o.precoEscalaCent), [100, 133, 150]);
        expect(s.maisBarata!.precoEscalaCent, 100);
        expect(s.percentagemAcima(s.ofertas[0]), isNull);
        expect(s.percentagemAcima(s.ofertas[1]), 33);
        expect(s.percentagemAcima(s.ofertas[2]), 50);
      },
    );

    test('com uma só que conta, maisBarata é null', () {
      final s = _comparar(
        artigos: [_artigo('a1', 'Produto A')],
        lojas: _lojas,
        ultimos: [_registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 100)],
      ).single;
      expect(s.maisBarata, isNull);
      expect(s.percentagemAcima(s.ofertas.single), isNull);
    });
  });

  test('antigo e desatualizado: ficam no fim e não contam', () {
    final s = _comparar(
      artigos: [
        _artigo('novo', 'Produto Novo'),
        _artigo('limite', 'Produto No Limite'),
        _artigo('antigo', 'Produto Antigo'),
      ],
      lojas: _lojas,
      ultimos: [
        _registo('r1', 'novo', 'l1', _hoje, 100),
        _registo('r2', 'limite', 'l1', DateTime(2026, 5, 31), 150),
        _registo('r3', 'antigo', 'l1', DateTime(2026, 5, 30), 120),
      ],
      online: [_produtoOnline('Produto Online', 90, desatualizado: true)],
    ).single;
    expect(s.ofertas.map((o) => o.precoEscalaCent), [100, 150, 90, 120]);
    expect(s.ofertas.map((o) => o.conta), [true, true, false, false]);
    expect(s.ofertas[1].antigo, isFalse); // 183 dias
    expect(s.ofertas[3].antigo, isTrue); // 184 dias
    expect(s.ofertas[2].antigo, isFalse); // online nunca é antigo
    expect(s.maisBarata!.precoEscalaCent, 100);
    expect(s.percentagemAcima(s.ofertas[2]), isNull);
    expect(s.percentagemAcima(s.ofertas[3]), isNull);
  });

  test('antigo na passagem para a hora de verão (bug do B2)', () {
    // 2025-11-29 está 184 dias antes de 2026-06-01. Com DateTime local, a
    // diferença perde 1 h na mudança para a hora de verão e o inDays ficava
    // em 183: a oferta contava como recente.
    final s = compararOfertas(
      pesquisa: 'produto',
      artigos: [
        _artigo('a184', 'Produto Antigo'),
        _artigo('a183', 'Produto No Limite'),
      ],
      lojas: _lojas,
      ultimos: [
        _registo('r1', 'a184', 'l1', DateTime(2025, 11, 29), 100),
        _registo('r2', 'a183', 'l1', DateTime(2025, 11, 30), 150),
      ],
      online: const [],
      hoje: DateTime(2026, 6, 1),
    ).single;
    final antigos = {for (final o in s.ofertas) o.nome: o.antigo};
    expect(antigos['Produto Antigo'], isTrue); // 184 dias
    expect(antigos['Produto No Limite'], isFalse); // 183 dias
  });

  test('artigo inativo e loja arquivada ficam de fora', () {
    final s = _comparar(
      artigos: [
        _artigo('a1', 'Produto Ativo'),
        _artigo('a2', 'Produto Inativo', ativo: false),
      ],
      lojas: [
        _loja('l1', 'pingo-doce', 'Pingo Doce'),
        _loja('l2', 'lidl', 'Lidl', arquivada: true),
      ],
      ultimos: [
        _registo('r1', 'a1', 'l1', DateTime(2026, 11, 1), 100),
        _registo('r2', 'a2', 'l1', DateTime(2026, 11, 1), 200),
        _registo('r3', 'a1', 'l2', DateTime(2026, 11, 1), 300),
      ],
    );
    expect(s.single.ofertas.single.nome, 'Produto Ativo');
    expect(s.single.ofertas.single.lojaNome, 'Pingo Doce');
  });

  test('online sem loja com aquele slug usa a cadeia', () {
    final s = _comparar(
      lojas: [_loja('l2', 'lidl', 'Lidl')],
      online: [
        _produtoOnline('Produto Online', 99, medida: '0.085 Kg | 11,65 €/Kg'),
      ],
    );
    expect(s.single.ofertas.single.lojaNome, 'pingo-doce');
  });

  group('exemplo "atum" da secção 0', () {
    final s = _comparar(
      pesquisa: 'atum',
      artigos: [
        _artigo('a1', 'Atum em azeite (pack 4)'),
        _artigo('a2', 'Atum em óleo Pingo Doce 85 g'),
        _artigo('a3', 'Filetes de atum ao natural Pingo Doce 85 g'),
      ],
      lojas: _lojas,
      ultimos: [
        _registo('r1', 'a1', 'l2', DateTime(2024, 9, 22), 379),
        _registo('r2', 'a2', 'l1', DateTime(2025, 6, 8), 93),
        _registo(
          'r3',
          'a3',
          'l1',
          DateTime(2025, 12, 26),
          179,
          texto: 'FIL ATUM NAT PD85G',
        ),
      ],
      online: [
        _produtoOnline(
          'Atum Posta em Óleo',
          99,
          medida: '0.085 Kg | 11,65 €/Kg',
        ),
      ],
    );

    test('kg: online a contar e os meus antigos a seguir', () {
      final kg = s.first;
      expect(kg.escala, Escala.kg);
      expect(kg.ofertas.map((o) => o.precoEscalaCent), [1165, 1094, 2106]);
      expect(kg.ofertas.first.online, isTrue);
      expect(kg.ofertas.first.lojaNome, 'Pingo Doce');
      expect(kg.ofertas.first.nome, 'Atum Posta em Óleo');
      expect(kg.ofertas.first.conta, isTrue);
      expect(kg.ofertas[1].antigo, isTrue);
      expect(kg.ofertas[2].antigo, isTrue);
      expect(kg.maisBarata, isNull); // só 1 conta
    });

    test('unidade: pack 4 sem tamanho, antigo; não há litro', () {
      expect(s.map((x) => x.escala), [Escala.kg, Escala.unidade]);
      final un = s.last.ofertas.single;
      expect(un.precoEscalaCent, 379);
      expect(un.antigo, isTrue);
    });
  });
}
