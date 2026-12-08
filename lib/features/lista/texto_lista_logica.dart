/// Lógica da lista a partir de texto (Fase 30, bloco A). Funções puras, sem
/// Flutter nem rede, para poderem ser testadas.
library;

import 'dart:math';

import '../../domain/modelos.dart';
import '../../domain/texto.dart';

/// Uma entrada lida do texto: o que estava escrito, o nome do artigo e a
/// quantidade que se conseguiu ler (em unidades ou em gramas).
class PedidoTexto {
  const PedidoTexto({
    required this.escrito,
    required this.nome,
    this.qtd,
    this.pesoG,
  });

  /// A entrada original, já sem as marcas do início (D2).
  final String escrito;

  /// O nome do artigo, sem a quantidade (D3).
  final String nome;

  /// Unidades lidas ("2 leite", "ovos 12 un"), ou null.
  final num? qtd;

  /// Gramas lidas ("1,5 kg", "500 g"), ou null.
  final int? pesoG;
}

final _separadorLinha = RegExp(r'[\r\n;]');

/// Vírgula que não está entre dois dígitos ("1,5 kg" fica inteiro).
final _separadorVirgula = RegExp(r'(?<!\d),|,(?!\d)');

/// Marcas do início: símbolos, caixas e numeração seguida de espaço (D2).
final _marcaInicio = RegExp(
  r'^\s*(?:[-*•·☐☑✓✔]|\[\s?\]|\[[xX]\]|\d+[.)](?=\s))\s*',
);

final _pesoInicio = RegExp(
  r'^(\d+(?:[.,]\d+)?)\s*(kg|g)(?![a-z])\s*',
  caseSensitive: false,
);

final _pesoFim = RegExp(
  r'\s*(\d+(?:[.,]\d+)?)\s*(kg|g)(?![a-z])\s*$',
  caseSensitive: false,
);

final _qtdInicio = RegExp(
  r'^(\d+(?:[.,]\d+)?)(?:\s*(?:x|unidades|unid|un)\b\s*|\s+)',
  caseSensitive: false,
);

final _qtdFim = RegExp(
  r'\s*(?:x\s*(\d+(?:[.,]\d+)?)|(\d+(?:[.,]\d+)?)\s*(?:x|unidades|unid|un)\b)\s*$',
  caseSensitive: false,
);

/// Parte o texto em pedidos (D1 a D3). No máximo 60 entradas; [cortado] fica
/// true quando havia mais.
({List<PedidoTexto> pedidos, bool cortado}) lerTextoLista(String texto) {
  final entradas = <String>[];
  for (final linha in texto.split(_separadorLinha)) {
    for (final parte in linha.split(_separadorVirgula)) {
      // Uma entrada só com marcas ("-", "[ ]") fica vazia e ignora-se.
      final limpa = _semMarcas(parte);
      if (limpa.isNotEmpty) entradas.add(limpa);
    }
  }
  final cortado = entradas.length > 60;
  return (
    pedidos: [for (final e in entradas.take(60)) _lerPedido(e)],
    cortado: cortado,
  );
}

PedidoTexto _lerPedido(String escrito) {
  var resto = escrito;
  num? qtd;
  int? pesoG;

  final inicioPeso = _pesoInicio.firstMatch(resto);
  final fimPeso = inicioPeso == null ? _pesoFim.firstMatch(resto) : null;
  if (inicioPeso != null || fimPeso != null) {
    final m = inicioPeso ?? fimPeso!;
    pesoG = _pesoEmG(m[1]!, m[2]!);
    resto = inicioPeso != null
        ? resto.substring(m.end)
        : resto.substring(0, m.start);
  } else {
    final inicioQtd = _qtdInicio.firstMatch(resto);
    final fimQtd = inicioQtd == null ? _qtdFim.firstMatch(resto) : null;
    if (inicioQtd != null || fimQtd != null) {
      final m = inicioQtd ?? fimQtd!;
      qtd = _numero(m[1] ?? m[2]!);
      resto = inicioQtd != null
          ? resto.substring(m.end)
          : resto.substring(0, m.start);
    }
  }

  return PedidoTexto(
    escrito: escrito,
    nome: resto.trim(),
    qtd: qtd,
    pesoG: pesoG,
  );
}

String _semMarcas(String entrada) {
  var s = entrada.trim();
  while (true) {
    final m = _marcaInicio.firstMatch(s);
    if (m == null) return s;
    s = s.substring(m.end).trim();
  }
}

int _pesoEmG(String numero, String unidade) {
  final valor = double.parse(numero.replaceAll(',', '.'));
  return (unidade.toLowerCase() == 'kg' ? valor * 1000 : valor).round();
}

num _numero(String texto) {
  final valor = double.parse(texto.replaceAll(',', '.'));
  return valor == valor.roundToDouble() ? valor.toInt() : valor;
}

/// Candidatos para [p] (D4 e D5), só artigos ativos, no máximo 6.
List<Artigo> candidatosPara(
  PedidoTexto p, {
  required List<Artigo> artigos,
  required Map<String, List<String>> aliases,
  required String lojaId,
  required List<ItemLista> itens,
  required List<PrecoAtual> precos,
}) {
  final ativos = artigos.where((a) => a.ativo);
  final achados = <Artigo>[];
  final vistas = <String>{};
  for (final termo in _tentativas(p.nome)) {
    if (!vistas.add(normalizar(termo))) continue;
    achados
      ..clear()
      ..addAll([
        for (final a in ativos)
          if (correspondeA(termo, [a.nome, ...?aliases[a.id]])) a,
      ]);
    if (achados.isNotEmpty) break;
  }
  if (achados.isEmpty) return const [];

  final alvo = normalizar(p.nome).trim();
  final comItem = {for (final i in itens) '${i.lojaId}|${i.artigoId}'};
  final comPreco = {for (final c in precos) '${c.lojaId}|${c.artigoId}'};

  int ordem(int a, int b) => a.compareTo(b);
  achados.sort((a, b) {
    final nomeA = normalizar(a.nome).trim();
    final nomeB = normalizar(b.nome).trim();
    final chave = '$lojaId|${a.id}';
    final chaveB = '$lojaId|${b.id}';
    var r = ordem(nomeA == alvo ? 0 : 1, nomeB == alvo ? 0 : 1);
    if (r != 0) return r;
    r = ordem(
      comItem.contains(chave) ? 0 : 1,
      comItem.contains(chaveB) ? 0 : 1,
    );
    if (r != 0) return r;
    r = ordem(
      comPreco.contains(chave) ? 0 : 1,
      comPreco.contains(chaveB) ? 0 : 1,
    );
    if (r != 0) return r;
    r = ordem(nomeA.length, nomeB.length);
    if (r != 0) return r;
    r = nomeA.compareTo(nomeB);
    if (r != 0) return r;
    return a.id.compareTo(b.id);
  });
  return achados.take(6).toList();
}

List<String> _tentativas(String nome) {
  final simples = nome.trim();
  final semPlural = _juntarPalavras(
    normalizar(simples).split(RegExp(r'\s+')).map(_umaSemPlural),
  );
  final semDigitos = _juntarPalavras(
    semPlural.split(' ').where((p) => !p.contains(RegExp(r'\d'))),
  );
  return [
    for (final t in [simples, semPlural, semDigitos])
      if (normalizar(t).trim().isNotEmpty) t,
  ];
}

String _umaSemPlural(String palavra) {
  if (palavra.length < 4) return palavra;
  if (palavra.endsWith('oes') || palavra.endsWith('aes')) {
    return '${palavra.substring(0, palavra.length - 3)}ao';
  }
  if (palavra.endsWith('s')) return palavra.substring(0, palavra.length - 1);
  return palavra;
}

String _juntarPalavras(Iterable<String> palavras) =>
    palavras.where((p) => p.isNotEmpty).join(' ');

/// Quantidade com que [a] entra na lista (D6): o peso lido nos artigos ao
/// peso, a quantidade lida nos artigos à unidade (inteiro, mínimo 1), ou a
/// habitual da linha que já existe nessa loja (ou 1).
num qtdParaArtigo(PedidoTexto p, Artigo a, ItemLista? existente) {
  final habitual = existente?.qtdPadrao ?? 1;
  switch (a.unidade) {
    case Unidade.kg:
      return p.pesoG == null ? habitual : p.pesoG! / 1000;
    case Unidade.un:
      return p.qtd == null ? habitual : max(1, p.qtd!.ceil());
  }
}
