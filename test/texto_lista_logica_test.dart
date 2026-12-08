import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/features/lista/texto_lista_logica.dart';
import 'package:flutter_test/flutter_test.dart';

Artigo _artigo(
  String id,
  String nome, {
  Unidade unidade = Unidade.un,
  bool ativo = true,
}) => Artigo(
  id: id,
  nome: nome,
  categoriaId: null,
  unidade: unidade,
  ativo: ativo,
);

ItemLista _item(
  String lojaId,
  String artigoId, {
  num qtdPadrao = 1,
  bool incluido = true,
  bool comprado = false,
}) => ItemLista(
  id: 'i-$lojaId-$artigoId',
  lojaId: lojaId,
  artigoId: artigoId,
  qtdPadrao: qtdPadrao,
  incluido: incluido,
  comprado: comprado,
);

PrecoAtual _preco(String artigoId, String lojaId) => PrecoAtual(
  artigoId: artigoId,
  lojaId: lojaId,
  precoCent: 100,
  data: DateTime(2026, 12, 1),
);

PedidoTexto _pedido(String texto) => lerTextoLista(texto).pedidos.single;

void main() {
  group('lerTextoLista · partir', () {
    test('linhas, ponto e vírgula e vírgulas sem decimal', () {
      final r = lerTextoLista('leite, pão; ovos');
      expect(r.pedidos.map((p) => p.nome), ['leite', 'pão', 'ovos']);
      expect(r.cortado, isFalse);
    });

    test('vírgula entre dois dígitos fica no número', () {
      final r = lerTextoLista('1,5 kg batata');
      expect(r.pedidos, hasLength(1));
      expect(r.pedidos.single.pesoG, 1500);
    });

    test('entradas vazias são ignoradas', () {
      final r = lerTextoLista('\n  leite\n\n;  ,  \n');
      expect(r.pedidos, hasLength(1));
      expect(r.pedidos.single.nome, 'leite');
    });

    test('entradas só com marcas são ignoradas e não contam para as 60', () {
      final r = lerTextoLista('-\n[ ]\n☐\nleite\n• ');
      expect(r.pedidos.map((p) => p.nome), ['leite']);
      final texto = [
        for (var i = 0; i < 60; i++) 'artigo $i',
        '[ ]',
        '-',
      ].join('\n');
      expect(lerTextoLista(texto).cortado, isFalse);
    });

    test('61 linhas: lê 60 e marca cortado', () {
      final texto = List.generate(61, (i) => 'artigo $i').join('\n');
      final r = lerTextoLista(texto);
      expect(r.pedidos, hasLength(60));
      expect(r.cortado, isTrue);
    });
  });

  group('lerTextoLista · marcas', () {
    test('- 2 leite', () {
      final p = _pedido('- 2 leite');
      expect(p.escrito, '2 leite');
      expect(p.qtd, 2);
      expect(p.nome, 'leite');
    });

    test('• pão', () {
      final p = _pedido('• pão');
      expect(p.escrito, 'pão');
      expect(p.nome, 'pão');
    });

    test('[x] ovos', () {
      final p = _pedido('[x] ovos');
      expect(p.escrito, 'ovos');
      expect(p.nome, 'ovos');
    });

    test('1. arroz', () {
      final p = _pedido('1. arroz');
      expect(p.escrito, 'arroz');
      expect(p.qtd, isNull);
      expect(p.nome, 'arroz');
    });

    test('2) massa: a numeração não é quantidade', () {
      final p = _pedido('2) massa');
      expect(p.escrito, 'massa');
      expect(p.qtd, isNull);
      expect(p.nome, 'massa');
    });
  });

  group('lerTextoLista · quantidade', () {
    test('2 leite', () {
      final p = _pedido('2 leite');
      expect(p.qtd, 2);
      expect(p.nome, 'leite');
    });

    test('2x leite', () {
      final p = _pedido('2x leite');
      expect(p.qtd, 2);
      expect(p.nome, 'leite');
    });

    test('leite x2', () {
      final p = _pedido('leite x2');
      expect(p.qtd, 2);
      expect(p.nome, 'leite');
    });

    test('ovos 12 un', () {
      final p = _pedido('ovos 12 un');
      expect(p.qtd, 12);
      expect(p.nome, 'ovos');
    });

    test('500 g queijo', () {
      final p = _pedido('500 g queijo');
      expect(p.pesoG, 500);
      expect(p.qtd, isNull);
      expect(p.nome, 'queijo');
    });

    test('bananas 1kg', () {
      final p = _pedido('bananas 1kg');
      expect(p.pesoG, 1000);
      expect(p.nome, 'bananas');
    });

    test('Coca-Cola 2: o número no fim fica no nome', () {
      final p = _pedido('Coca-Cola 2');
      expect(p.qtd, isNull);
      expect(p.nome, 'Coca-Cola 2');
    });

    test('leite 1 l: o litro fica no nome', () {
      final p = _pedido('leite 1 l');
      expect(p.qtd, isNull);
      expect(p.nome, 'leite 1 l');
    });
  });

  group('candidatosPara · achar', () {
    final artigos = [
      _artigo('a1', 'Leite meio-gordo'),
      _artigo('a2', 'Limão'),
      _artigo('a3', 'Pão'),
      _artigo('a4', 'Refrigerante'),
      _artigo('a5', 'Inativo', ativo: false),
    ];
    final aliases = {
      'a4': ['coca'],
    };

    List<String> nomes(String texto) => candidatosPara(
      _pedido(texto),
      artigos: artigos,
      aliases: aliases,
      lojaId: 'l1',
      itens: const [],
      precos: const [],
    ).map((a) => a.nome).toList();

    test('leites acha Leite meio-gordo', () {
      expect(nomes('leites'), contains('Leite meio-gordo'));
    });

    test('limões acha Limão', () {
      expect(nomes('limões'), ['Limão']);
    });

    test('pães acha Pão', () {
      expect(nomes('pães'), ['Pão']);
    });

    test('leite 1l acha pela terceira tentativa', () {
      expect(nomes('leite 1l'), ['Leite meio-gordo']);
    });

    test('um alias acha o artigo', () {
      expect(nomes('coca'), ['Refrigerante']);
    });

    test('um artigo inativo nunca aparece', () {
      expect(nomes('inativo'), isEmpty);
    });

    test('xyz não acha nada', () {
      expect(nomes('xyz'), isEmpty);
    });
  });

  group('candidatosPara · ordem', () {
    test('nome igual primeiro', () {
      final r = candidatosPara(
        _pedido('pão'),
        artigos: [
          _artigo('a1', 'Pão de forma'),
          _artigo('a2', 'Pão ralado'),
          _artigo('a3', 'Pão'),
        ],
        aliases: const {},
        lojaId: 'l1',
        itens: const [],
        precos: const [],
      );
      expect(r.first.nome, 'Pão');
    });

    test('depois o que já tem linha na loja', () {
      final r = candidatosPara(
        _pedido('iogurte'),
        artigos: [
          _artigo('a1', 'Iogurte grego'),
          _artigo('a2', 'Iogurte magro'),
        ],
        aliases: const {},
        lojaId: 'l1',
        itens: [_item('l1', 'a2', incluido: false)],
        precos: const [],
      );
      expect(r.first.nome, 'Iogurte magro');
    });

    test('depois o que tem preço na loja', () {
      final r = candidatosPara(
        _pedido('arroz'),
        artigos: [
          _artigo('a1', 'Arroz agulha'),
          _artigo('a2', 'Arroz basmati'),
        ],
        aliases: const {},
        lojaId: 'l1',
        itens: const [],
        precos: [_preco('a2', 'l1')],
      );
      expect(r.first.nome, 'Arroz basmati');
    });

    test('no máximo 6', () {
      final r = candidatosPara(
        _pedido('leite'),
        artigos: [for (var i = 1; i <= 8; i++) _artigo('a$i', 'Leite $i')],
        aliases: const {},
        lojaId: 'l1',
        itens: const [],
        precos: const [],
      );
      expect(r, hasLength(6));
    });
  });

  group('qtdParaArtigo', () {
    test('kg com peso: gramas em quilos', () {
      final p = _pedido('bananas 1,5 kg');
      expect(
        qtdParaArtigo(p, _artigo('a1', 'Banana', unidade: Unidade.kg), null),
        1.5,
      );
    });

    test('kg sem peso usa a habitual da linha', () {
      final p = _pedido('bananas');
      final existente = _item('l1', 'a1', qtdPadrao: 2);
      expect(
        qtdParaArtigo(
          p,
          _artigo('a1', 'Banana', unidade: Unidade.kg),
          existente,
        ),
        2,
      );
    });

    test('un com 2,5 arredonda para 3', () {
      final p = _pedido('2,5 iogurte');
      expect(qtdParaArtigo(p, _artigo('a1', 'Iogurte'), null), 3);
    });

    test('un com peso fica 1', () {
      final p = _pedido('500 g queijo');
      expect(qtdParaArtigo(p, _artigo('a1', 'Queijo'), null), 1);
    });

    test('sem quantidade e sem linha fica 1', () {
      final p = _pedido('pão');
      expect(qtdParaArtigo(p, _artigo('a1', 'Pão'), null), 1);
    });

    test('un sem quantidade usa a habitual da linha', () {
      final p = _pedido('pão');
      final existente = _item('l1', 'a1', qtdPadrao: 3);
      expect(qtdParaArtigo(p, _artigo('a1', 'Pão'), existente), 3);
    });
  });
}
