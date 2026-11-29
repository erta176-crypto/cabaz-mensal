/// Tamanho de uma embalagem (Fase 18, decisão F5): quantidade inteira em
/// gramas ou mililitros, calculada na leitura. Só se guarda o que o
/// utilizador define à mão (artigos.embalagens).
library;

import 'modelos.dart';
import 'texto.dart';

enum TipoMedida { g, ml }

class Medida {
  const Medida(this.quantidade, this.tipo);

  final int quantidade;
  final TipoMedida tipo;

  static Medida? deJson(Object? json) {
    if (json case {'qtd': final int q, 'medida': final String m} when q > 0) {
      final tipo = TipoMedida.values.where((t) => t.name == m).firstOrNull;
      if (tipo != null) return Medida(q, tipo);
    }
    return null;
  }

  Map<String, dynamic> toJson() => {'qtd': quantidade, 'medida': tipo.name};

  @override
  bool operator ==(Object other) =>
      other is Medida && other.quantidade == quantidade && other.tipo == tipo;

  @override
  int get hashCode => Object.hash(quantidade, tipo);

  @override
  String toString() => '$quantidade ${tipo.name}';
}

// "6x1,5l", "250 g", "200ml 3 x 0,89". A unidade pode vir colada ao número
// seguinte ("250 g1,59"), mas não a uma letra ("2 grandes").
final _medida = RegExp(
  r'(?<!\d)(?<!\d[.,])(?:(\d+)\s*x\s*)?(\d+(?:[.,]\d+)?)\s*'
  r'(kg|gr|g|ml|cl|lt|l)(?![a-z])',
);

/// A primeira medida escrita em [texto], ou null. A unidade é obrigatória.
/// Acima de 25 kg ou 10 l (por unidade) não é um tamanho: "OVOS 12L" é o
/// calibre e "30L" um saco do lixo.
Medida? medidaDeTexto(String texto) {
  for (final m in _medida.allMatches(normalizar(texto))) {
    final (fator, tipo) = switch (m[3]!) {
      'kg' => (1000, TipoMedida.g),
      'g' || 'gr' => (1, TipoMedida.g),
      'ml' => (1, TipoMedida.ml),
      'cl' => (10, TipoMedida.ml),
      _ => (1000, TipoMedida.ml),
    };
    final uma = (double.parse(m[2]!.replaceAll(',', '.')) * fator).round();
    final vezes = int.parse(m[1] ?? '1');
    final maximo = tipo == TipoMedida.g ? 25000 : 10000;
    if (uma > 0 && uma <= maximo && vezes > 0) {
      return Medida(uma * vezes, tipo);
    }
  }
  return null;
}

/// Preço por kg (medida em g) ou por litro (em ml), em cêntimos inteiros.
int precoPorMilCent(int precoCent, Medida medida) =>
    (precoCent * 1000 / medida.quantidade).round();

/// Chave de artigos.embalagens: a mesma regra de chaveEscolha (importação de
/// talões); um registo sem texto fica em "loja|".
String chaveEmbalagem(String lojaId, String? texto) =>
    '$lojaId|${normalizar(texto ?? '').trim()}';

/// A loja de uma chave de embalagens (o que está antes do primeiro "|").
String lojaDaChave(String chave) => chave.split('|').first;

Map<String, Medida> embalagensDeJson(Object? json) => {
  if (json is Map)
    for (final MapEntry(:key, :value) in json.entries)
      '$key': ?Medida.deJson(value),
};

Map<String, dynamic> embalagensParaJson(Map<String, Medida> embalagens) => {
  for (final MapEntry(:key, :value) in embalagens.entries) key: value.toJson(),
};

/// De onde veio o tamanho de um registo.
enum OrigemMedida { definida, texto, nome }

/// Tamanho de um registo de um artigo à unidade: definido à mão (mesma loja e
/// texto) → escrito no talão → escrito no nome do artigo → null. Nos artigos
/// ao peso o preço já é por kg: não se chama.
({Medida medida, OrigemMedida origem})? medidaDoRegisto(
  RegistoPreco registo,
  Map<String, Medida> embalagens,
  String nomeDoArtigo,
) {
  final definida = embalagens[chaveEmbalagem(registo.lojaId, registo.texto)];
  if (definida != null) {
    return (medida: definida, origem: OrigemMedida.definida);
  }
  if (medidaDeTexto(registo.texto ?? '') case final m?) {
    return (medida: m, origem: OrigemMedida.texto);
  }
  if (medidaDeTexto(nomeDoArtigo) case final m?) {
    return (medida: m, origem: OrigemMedida.nome);
  }
  return null;
}
