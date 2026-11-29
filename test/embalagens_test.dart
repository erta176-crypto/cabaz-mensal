/// Fase 18, bloco D: texto dos preços e tamanhos das embalagens (dados).
library;

import 'dart:convert';
import 'dart:io';

import 'package:cabaz_mensal/domain/medida.dart';
import 'package:cabaz_mensal/domain/modelos.dart';
import 'package:cabaz_mensal/import/analisar_compras.dart';
import 'package:cabaz_mensal/import/campos.dart';
import 'package:cabaz_mensal/import/exportar.dart';
import 'package:cabaz_mensal/import/importar_seed.dart';
import 'package:cabaz_mensal/import/previsualizacao.dart';
import 'package:cabaz_mensal/import/seed_modelo.dart';
import 'package:cabaz_mensal/import/tabela_lida.dart';
import 'package:cabaz_mensal/import/taloes/importar_taloes.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sync/dispositivo.dart';
import 'sync/servidor_falso.dart';

const _kg = Medida(1000, TipoMedida.g);
const _meio = Medida(500, TipoMedida.g);

const _arroz = Artigo(
  id: 'a1',
  nome: 'Arroz basmati',
  categoriaId: null,
  unidade: Unidade.un,
);

Catalogo _catalogo() => Catalogo(
  lojas: const [Loja(id: 'lidl', slug: 'lidl', nome: 'Lidl')],
  categorias: const [],
  artigos: const [],
);

void main() {
  group('modelos', () {
    test('registo e artigo antigos, sem os campos', () {
      final r = RegistoPreco.fromMap({
        'id': 'r',
        'artigo_id': 'a',
        'loja_id': 'l',
        'data': '2026-10-04',
        'preco_cent': 99,
        'origem': 'talao',
      });
      expect(r.texto, isNull);
      final a = Artigo.fromMap({
        'id': 'a',
        'nome': 'Arroz',
        'categoria_id': null,
        'unidade': 'un',
      });
      expect(a.embalagens, isEmpty);
    });

    test('Artigo.fromMap lê as embalagens e toMap não as leva', () {
      final a = Artigo.fromMap({
        ..._arroz.toMap(),
        'embalagens': {
          'l1|arroz': {'qtd': 1000, 'medida': 'g'},
        },
      });
      expect(a.embalagens, {'l1|arroz': _kg});
      expect(a.toMap().containsKey('embalagens'), isFalse);
    });
  });

  group('definir o tamanho', () {
    late ServidorFalso servidor;
    late Dispositivo telemovel;
    late Dispositivo pc;

    setUp(() async {
      servidor = ServidorFalso();
      telemovel = Dispositivo(servidor);
      pc = Dispositivo(servidor);
      await telemovel.artigos.guardar(_arroz, novo: true);
      await telemovel.sincronizar();
    });
    tearDown(() async {
      await telemovel.fechar();
      await pc.fechar();
    });

    Future<Map<String, Medida>> embalagens(Dispositivo d) async =>
        (await d.artigos.observarArtigos().first).single.embalagens;

    test('sem rede: fica na cache, sincroniza depois e chega ao outro '
        'aparelho; limpar apaga só essa chave', () async {
      servidor.online = false;
      await telemovel.artigos.definirEmbalagem('a1', 'l1|arroz', _kg);
      await telemovel.artigos.definirEmbalagem('a1', 'l1|arroz xxl', _meio);
      expect(await embalagens(telemovel), {
        'l1|arroz': _kg,
        'l1|arroz xxl': _meio,
      });

      servidor.online = true;
      await telemovel.sincronizar();
      await pc.sincronizar();
      expect(await embalagens(pc), {'l1|arroz': _kg, 'l1|arroz xxl': _meio});

      await pc.artigos.definirEmbalagem('a1', 'l1|arroz', null);
      await pc.sincronizar();
      await telemovel.sincronizar();
      expect(await embalagens(telemovel), {'l1|arroz xxl': _meio});
    });

    test('editar o artigo mantém as embalagens', () async {
      await telemovel.artigos.definirEmbalagem('a1', 'l1|arroz', _kg);
      await telemovel.artigos.guardar(
        const Artigo(
          id: 'a1',
          nome: 'Arroz',
          categoriaId: null,
          unidade: Unidade.un,
        ),
      );
      expect(await embalagens(telemovel), {'l1|arroz': _kg});
      await telemovel.sincronizar();
      expect(servidor.t('artigos').single['nome'], 'Arroz');
      expect(servidor.t('artigos').single['embalagens'], {
        'l1|arroz': {'qtd': 1000, 'medida': 'g'},
      });
    });
  });

  group('importações', () {
    test('o lote dos talões leva o texto em cada preço', () {
      final texto = File('test/fixtures/taloes/lidl.txt')
          .readAsStringSync()
          .replaceAll('\r\n', '\n');
      final t = analisarTaloes(
        [(ficheiro: 'a', texto: texto)],
        _catalogo(),
        const [],
      ).taloes;
      final lote = loteDosTaloes(t, const {}, _catalogo()).lote;
      expect(lote.precos, isNotEmpty);
      expect(
        lote.precos.map((p) => p['texto']),
        lote.linhas.map((l) => l['texto_original']),
      );
    });

    test('o lote do CSV leva o texto do talão, ou o nome', () {
      final t = lerCsv(
        utf8.encode(
          'Loja;Data;Artigo;Texto do talão;Preço unitário\n'
          'Lidl;04/10/2026;Arroz;ARROZ BASMATI XXL;2,99\n'
          'Lidl;04/10/2026;Leite;;0,89\n',
        ),
      );
      final lote = analisarCompras(
        t,
        adivinharColunas(t.cabecalhos, TipoImportacao.compras),
        _catalogo(),
        const [],
      ).lote;
      expect(lote.precos.map((p) => p['texto']), [
        'ARROZ BASMATI XXL',
        'Leite',
      ]);
    });
  });

  group('cópia JSON', () {
    Map<String, dynamic> json() =>
        jsonDecode(File('test/fixtures/seed_mini.json').readAsStringSync())
            as Map<String, dynamic>;

    test('sem embalagens (cópia antiga) importa vazio e com o texto', () {
      final p = montarPayload(SeedFicheiro.lerTexto(jsonEncode(json())));
      expect(p.artigos.every((a) => a.embalagens.isEmpty), isTrue);
      final payload = p.toJson();
      expect((payload['artigos'] as List).first['embalagens'], isEmpty);
      final talao = [
        for (final r in payload['registos_preco'] as List)
          if (r['origem'] == 'talao') r['texto'],
      ];
      expect(talao, p.linhas.map((l) => l.textoOriginal));
    });

    test('ida e volta: o slug da chave passa ao id novo', () {
      final tabelas = {
        'lojas': [
          {'id': 'uuid-lidl', 'slug': 'lidl', 'nome': 'Lidl'},
          {'id': 'uuid-velha', 'slug': 'velha', 'nome': 'V', 'apagado_em': 'x'},
        ],
        'artigos': [
          {
            ..._arroz.toMap(),
            'embalagens': {
              'uuid-lidl|arroz | xxl': _kg.toJson(),
              'uuid-velha|arroz': _meio.toJson(),
            },
          },
        ],
      };
      final copia = montarExportacao(tabelas);
      expect((copia['artigos'] as List).single['embalagens'], {
        'lidl|arroz | xxl': _kg.toJson(),
      });

      final p = montarPayload(SeedFicheiro.lerTexto(jsonEncode(copia)));
      expect(p.artigos.single.embalagens, {
        '${p.lojas.single.id}|arroz | xxl': _kg,
      });
    });

    test('loja desconhecida ou valor inválido recusam a cópia', () {
      for (final embalagens in [
        {'outra|x': _kg.toJson()},
        {'lidl|x': 'um quilo'},
      ]) {
        final j = json();
        (j['artigos'] as List).first['embalagens'] = embalagens;
        expect(
          () => SeedFicheiro.lerTexto(jsonEncode(j)),
          throwsA(isA<SeedInvalido>()),
        );
      }
    });
  });
}
