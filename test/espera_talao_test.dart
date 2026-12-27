/// Fase 18, bloco C: compra concluída sem talão.
library;

import 'dart:convert';
import 'dart:io';

import 'package:cabaz_mensal/data/supabase/supabase_repositorios.dart';
import 'package:cabaz_mensal/domain/compra.dart';
import 'package:cabaz_mensal/domain/estatisticas.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/export/dados_export.dart';
import 'package:cabaz_mensal/import/exportar.dart';
import 'package:cabaz_mensal/import/importar_seed.dart';
import 'package:cabaz_mensal/import/previsualizacao.dart';
import 'package:cabaz_mensal/import/seed_modelo.dart';
import 'package:cabaz_mensal/import/taloes/importar_taloes.dart';
import 'package:cabaz_mensal/import/taloes/talao.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

String _f(String nome) =>
    File('test/fixtures/taloes/$nome.txt')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');

const _cat = [
  Loja(id: 'pd', slug: 'pingo-doce', nome: 'Pingo Doce'),
  Loja(id: 'lidl', slug: 'lidl', nome: 'Lidl'),
];

Catalogo _catalogo() =>
    Catalogo(lojas: _cat, categorias: const [], artigos: const []);

/// O talão do Lidl dos exemplos: 13/10/2026, 14,77 €. Com outra [data] é
/// outro talão (outro número).
TalaoDoFicheiro _lidl(String ficheiro, {DateTime? data}) {
  final lido = lerTaloes([(ficheiro: ficheiro, texto: _f('lidl'))]).lidos;
  final t = lido.single.talao;
  return (
    ficheiro: ficheiro,
    talao: data == null
        ? t
        : TalaoLido(
            loja: t.loja,
            data: data,
            numero: 'outro',
            linhas: t.linhas,
            totalCent: t.totalCent,
          ),
  );
}

CompraExistente _daLista(
  String id,
  int dia, {
  String loja = 'lidl',
  int cent = 1500,
}) => CompraExistente(
  id: id,
  lojaId: loja,
  data: DateTime(2026, 10, dia),
  local: null,
  totalCent: cent,
  origem: 'lista',
  esperaTalao: true,
);

List<TalaoAnalisado> _analisar(
  List<TalaoDoFicheiro> lidos,
  List<CompraExistente> existentes,
) => analisarLidos(lidos, _catalogo(), existentes).taloes;

CompraNova _compraNova({bool espera = false}) => CompraNova(
  id: 'c1',
  lojaId: 'lidl',
  local: null,
  data: DateTime(2026, 10, 13),
  linhas: const [],
  esperaTalao: espera,
);

CompraResumo _resumo(String id, int dia, int cent, {bool espera = false}) =>
    CompraResumo(
      id: id,
      lojaId: 'lidl',
      data: DateTime(2026, 10, dia),
      totalCent: cent,
      poupancaCent: 0,
      origem: espera ? 'lista' : 'importacao',
      rever: false,
      nLinhas: 1,
      esperaTalao: espera,
    );

void main() {
  group('domínio', () {
    test('o payload leva espera_talao, ligado ou desligado', () {
      expect(_compraNova().toPayload()['compra']['espera_talao'], isFalse);
      expect(
        _compraNova(espera: true).toPayload()['compra']['espera_talao'],
        isTrue,
      );
    });

    test('CompraResumo sem o campo (resposta antiga) conta', () {
      final mapa = <String, dynamic>{
        'id': 'c',
        'loja_id': 'l',
        'data': '2026-10-13',
        'local': null,
        'total_cent': 1,
        'poupanca_cent': 0,
        'origem': 'lista',
        'rever': false,
        'n_linhas': 1,
      };
      expect(CompraResumo.fromMap(mapa).esperaTalao, isFalse);
      expect(
        CompraResumo.fromMap({...mapa, 'espera_talao': true}).esperaTalao,
        isTrue,
      );
    });

    test('porMes mantém as compras à espera mas não as soma nem conta', () {
      final mes = porMes([
        _resumo('a', 20, 1000),
        _resumo('b', 10, 500, espera: true),
      ]).single;
      expect(mes.compras.map((c) => c.id), ['a', 'b']);
      expect(mes.nCompras, 1);
      expect(mes.totalCent, 1000);
    });

    test('comprasExistentesDe traz o id, a origem e a espera', () {
      final r = comprasExistentesDe([
        {
          'id': 'c1',
          'loja_id': 'lidl',
          'data': '2026-10-13',
          'local': null,
          'total_cent': 300,
          'origem': 'lista',
          'espera_talao': true,
          'apagado_em': null,
        },
      ]).single;
      expect(r.id, 'c1');
      expect(r.origem, 'lista');
      expect(r.esperaTalao, isTrue);
    });
  });

  group('compra da Lista que o talão substitui', () {
    test('mesmo dia e ± 1 dia', () {
      for (final dia in [12, 13, 14]) {
        final t = _analisar([_lidl('a')], [_daLista('c', dia)]).single;
        expect(t.substitui?.id, 'c', reason: 'dia $dia');
        expect(t.estado, EstadoTalao.novo);
      }
    });

    test('a 2 dias ou noutra loja não é candidata', () {
      expect(
        _analisar([_lidl('a')], [_daLista('c', 15)]).single.substitui,
        isNull,
      );
      expect(
        _analisar(
          [_lidl('a')],
          [_daLista('c', 13, loja: 'pd')],
        ).single.substitui,
        isNull,
      );
    });

    test('uma compra importada não é candidata', () {
      final importada = CompraExistente(
        id: 'i',
        lojaId: 'lidl',
        data: DateTime(2026, 10, 13),
        local: null,
        totalCent: 1,
      );
      expect(_analisar([_lidl('a')], [importada]).single.substitui, isNull);
    });

    test('duas candidatas: a data mais próxima, depois o total', () {
      expect(
        _analisar(
          [_lidl('a')],
          [
            _daLista('vespera', 12, cent: 1477),
            _daLista('dia', 13, cent: 9000),
          ],
        ).single.substitui?.id,
        'dia',
      );
      expect(
        _analisar(
          [_lidl('a')],
          [
            _daLista('longe', 13, cent: 9000),
            _daLista('perto', 13, cent: 1480),
          ],
        ).single.substitui?.id,
        'perto',
      );
    });

    test('dois talões e uma compra: fica o do mesmo dia, venha em que ordem '
        'vier', () {
      final r = _analisar(
        [_lidl('vespera', data: DateTime(2026, 10, 12)), _lidl('dia')],
        [_daLista('c', 13)],
      );
      expect(r.map((t) => t.substitui?.id), [null, 'c']);
    });

    test('total igual numa compra da Lista já não dá "Já importado"', () {
      final t = _analisar([_lidl('a')], [_daLista('c', 13, cent: 1477)]).single;
      expect(t.estado, EstadoTalao.novo);
      expect(t.substitui?.id, 'c');
    });

    test('o lote leva o id; com a caixa desmarcada não substitui', () {
      final t = _analisar([_lidl('a')], [_daLista('c', 13)]);
      expect(
        loteDosTaloes(t, const {}, _catalogo()).lote.toJson()['substitui'],
        ['c'],
      );
      expect(
        loteDosTaloes(
          t,
          const {},
          _catalogo(),
          naoSubstituir: {'a'},
        ).lote.toJson()['substitui'],
        isEmpty,
      );
    });

    test('um talão que não entra não substitui', () {
      final r = _analisar(
        [_lidl('a'), _lidl('b')],
        [_daLista('c1', 13), _daLista('c2', 13)],
      );
      expect(r[1].estado, EstadoTalao.repetidoNoLote);
      expect(r[1].substitui, isNull);
    });
  });

  group('cópia JSON e exportação', () {
    final fixture = File('test/fixtures/seed_mini.json');

    Map<String, dynamic> json() =>
        jsonDecode(fixture.readAsStringSync()) as Map<String, dynamic>;

    test('sem o campo, a compra conta', () {
      final seed = SeedFicheiro.lerTexto(jsonEncode(json()));
      expect(seed.compras.every((c) => !c.esperaTalao), isTrue);
    });

    test('ida e volta com a compra à espera, e a verificação por loja '
        'bate', () async {
      final j = json();
      (j['compras'] as List).first['espera_talao'] = true;
      final base = BaseEmMemoria();
      final dados = FakeDadosRepository(base);
      final importador = ImportadorSeed(dados: dados);

      final r = await importador.importar(
        SeedFicheiro.lerTexto(jsonEncode(j)),
        substituir: false,
      );
      expect(r.tudoOk, isTrue);

      final copia = exportacaoParaTexto(
        montarExportacao(await dados.lerTudo(), agora: DateTime(2026, 10, 15)),
      );
      final relido = SeedFicheiro.lerTexto(copia);
      expect(relido.compras.where((c) => c.esperaTalao), hasLength(1));
      expect(relido.compras, hasLength((j['compras'] as List).length));
      expect(
        (await importador.importar(relido, substituir: true)).tudoOk,
        isTrue,
      );
    });

    test('a exportação CSV/XLSX deixa de fora as compras à espera', () {
      Map<String, dynamic> compra(String id, bool espera) => {
        'id': id,
        'loja_id': 'lidl',
        'data': '2026-10-13',
        'total_cent': 100,
        'poupanca_cent': 0,
        'espera_talao': espera,
      };
      final folhas = tabelasCompras({
        'compras': [compra('conta', false), compra('espera', true)],
        'linhas_compra': [
          {'compra_id': 'conta', 'pago_cent': 100},
          {'compra_id': 'espera', 'pago_cent': 100},
        ],
      });
      for (final f in folhas) {
        expect(f.linhas, hasLength(1), reason: f.nome);
      }
    });
  });
}
