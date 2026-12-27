// Verificação com o OCR real de dados-privados/ocr-prova/ (fora do git; tirado
// no telemóvel na prova da Fase 7). Sem essa pasta o teste é saltado. Só
// mostra contagens: nenhum texto de talão real sai daqui. A data e o local
// esperados de cada fotografia estão em esperado.json, na mesma pasta.
import 'dart:convert';
import 'dart:io';

import 'package:cabaz_mensal/import/taloes/ler_fotos.dart';
import 'package:cabaz_mensal/import/taloes/ler_talao.dart';
import 'package:cabaz_mensal/import/taloes/linhas_ocr.dart';
import 'package:flutter_test/flutter_test.dart';

final _pasta = Directory('dados-privados/ocr-prova');

List<CaixaOcr> _caixas(String ficheiro) {
  final d = jsonDecode(File('${_pasta.path}/$ficheiro').readAsStringSync());
  return [
    for (final l in d['linhas'] as List)
      CaixaOcr(
        texto: l['t'] as String,
        esquerda: (l['r'][0] as num).toDouble(),
        cima: (l['r'][1] as num).toDouble(),
        direita: (l['r'][2] as num).toDouble(),
        baixo: (l['r'][3] as num).toDouble(),
        angulo: (l['a'] as num?)?.toDouble() ?? 0,
      ),
  ];
}

/// O que o talão da fotografia [ficheiro] tem de dar.
({DateTime data, String? local}) _esperado(String ficheiro) {
  final d = jsonDecode(
    File('${_pasta.path}/esperado.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final e = d[ficheiro] as Map<String, dynamic>;
  return (
    data: DateTime.parse(e['data'] as String),
    local: e['local'] as String?,
  );
}

void main() {
  final saltar = !_pasta.existsSync() ? 'sem dados-privados/ocr-prova' : false;

  test('as fotografias de exemplo são lidas e batem', () async {
    final faixasPedidas = <String>[];
    final LeitorOcr ocr = (
      inteira: (c) async => _caixas('$c.json'),
      emFaixas: (c) async {
        faixasPedidas.add(c);
        return _caixas('faixas-$c.json');
      },
    );
    final fotos = ['mercadona.jpg', 'lidl1.png', 'lidl2.png'];
    final r = await lerFotos([
      for (final f in fotos) (nome: f, caminho: f),
    ], ocr);
    expect(r.ilegiveis, isEmpty);
    for (final l in r.lidos) {
      final t = lerTalao(l.texto)!;
      // ignore: avoid_print
      print(
        '${l.ficheiro}: ${t.loja}, ${t.linhas.length} linhas, '
        '${t.naoReconhecidas.length} por reconhecer, bate=${t.bate}',
      );
      expect(t.bate, isTrue, reason: l.ficheiro);
      expect(t.naoReconhecidas, isEmpty, reason: l.ficheiro);
    }
    // O Mercadona lê-se inteiro; as capturas do Lidl só em faixas.
    expect(faixasPedidas, ['lidl1.png', 'lidl2.png']);
  }, skip: saltar);

  // Talão do Intermarché em papel, fotografia da câmara (Fase 16).
  test('Intermarché em papel: lê-se inteiro e bate', () async {
    final faixasPedidas = <String>[];
    final LeitorOcr ocr = (
      inteira: (c) async => _caixas('$c.json'),
      emFaixas: (c) async {
        faixasPedidas.add(c);
        return _caixas('faixas-$c.json');
      },
    );
    const foto = 'IMG_20261121_102201.jpg';
    final r = await lerFotos([(nome: foto, caminho: foto)], ocr);
    expect(r.ilegiveis, isEmpty);
    final t = lerTalao(r.lidos.single.texto)!;
    // ignore: avoid_print
    print(
      '${t.loja}: ${t.linhas.length} linhas, '
      '${t.naoReconhecidas.length} por reconhecer, bate=${t.bate}',
    );
    final esperado = _esperado(foto);
    expect(esperado.local, isNotNull);
    expect((t.loja, t.data), ('Intermarché', esperado.data));
    expect(t.local, esperado.local);
    expect(t.numero, isNotNull);
    expect(t.bate, isTrue);
    expect(t.naoReconhecidas, isEmpty);
    expect(faixasPedidas, isEmpty);
  }, skip: saltar);

  // Duas fotografias do mesmo talão do E.Leclerc em papel (T6 da Fase 7).
  test('E.Leclerc em papel: uma bate, a outra fica a rever', () async {
    final LeitorOcr ocr = (
      inteira: (c) async => _caixas('$c.json'),
      emFaixas: (c) async => _caixas('faixas-$c.json'),
    );
    const fotos = ['IMG_20261029_042727.jpg', 'IMG_20261029_042759.jpg'];
    final r = await lerFotos([
      for (final f in fotos) (nome: f, caminho: f),
    ], ocr);
    expect(r.ilegiveis, isEmpty);
    final [boa, ma] = [for (final l in r.lidos) lerTalao(l.texto)!];
    for (final (i, t) in [boa, ma].indexed) {
      // ignore: avoid_print
      print(
        '${t.loja}: ${t.linhas.length} linhas, '
        '${t.naoReconhecidas.length} por reconhecer, bate=${t.bate}',
      );
      expect((t.loja, t.data), ('E.Leclerc', _esperado(fotos[i]).data));
    }
    expect(boa.bate, isTrue);
    expect(boa.naoReconhecidas, isEmpty);
    // Valores estragados pelo OCR (".95", "1.8"): corrige-se na
    // pré-visualização.
    expect(ma.bate, isFalse);
    expect(ma.naoReconhecidas, isNotEmpty);
  }, skip: saltar);

  // Pingo Doce e Lidl em papel, fotografias da câmara (T6 da Fase 7).
  test('Pingo Doce e Lidl em papel: reconhecidos', () async {
    final LeitorOcr ocr = (
      inteira: (c) async => _caixas('$c.json'),
      emFaixas: (c) async => _caixas('faixas-$c.json'),
    );
    const fotos = ['IMG_20261031_150523.jpg', 'IMG_20261031_150546.jpg'];
    final r = await lerFotos([
      for (final f in fotos) (nome: f, caminho: f),
    ], ocr);
    expect(r.ilegiveis, isEmpty);
    final [pingo, lidl] = [for (final l in r.lidos) lerTalao(l.texto)!];
    for (final t in [pingo, lidl]) {
      // ignore: avoid_print
      print(
        '${t.loja}: ${t.linhas.length} linhas, '
        '${t.naoReconhecidas.length} por reconhecer, bate=${t.bate}',
      );
      expect(t.naoReconhecidas, isEmpty);
    }
    expect(
      (pingo.loja, pingo.data),
      ('Pingo Doce', _esperado(fotos.first).data),
    );
    // Um algarismo estragado pelo OCR: corrige-se na pré-visualização.
    expect(pingo.bate, isFalse);
    expect((lidl.loja, lidl.bate), ('Lidl', true));
  }, skip: saltar);
}
