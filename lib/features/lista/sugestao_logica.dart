/// Lógica da sugestão da lista do mês a partir da média de compra (Fase 19,
/// bloco B). Funções puras, sem Flutter nem rede, para poderem ser testadas.
library;

import 'dart:math';

import '../../domain/dinheiro.dart';
import '../../domain/estatisticas.dart';
import '../../domain/modelos.dart';

/// Uma linha da sugestão: o artigo, a loja sugerida e o estado na lista.
class SugestaoLinha {
  const SugestaoLinha({
    required this.artigo,
    required this.loja,
    required this.meses,
    required this.sugerida,
    required this.naLista,
    required this.noCarrinho,
    required this.anterior,
    required this.precoCent,
  });

  final Artigo artigo;
  final Loja loja;

  /// Meses (de 4) em que o artigo foi comprado na janela.
  final int meses;

  /// Quantidade sugerida, já arredondada (D5).
  final num sugerida;

  /// Quantidade atual na lista, se o artigo está incluído (no carrinho ou não).
  final num? naLista;

  /// Já está no carrinho (`incluido` e `comprado`): aparece desmarcado (Q4 B).
  final bool noCarrinho;

  /// Linha que já existia (incluída ou não), para o "Anular".
  final ItemLista? anterior;

  /// Último preço nesta loja (por kg nos artigos ao peso), ou null.
  final int? precoCent;

  /// Quantidade com que a linha começa: a atual, se for maior ou igual.
  num get qtdInicial =>
      naLista != null && naLista! >= sugerida ? naLista! : sugerida;

  /// Se a linha começa marcada. No carrinho nunca começa marcada.
  bool get marcadaInicial =>
      !noCarrinho && (naLista == null || naLista! < sugerida);
}

/// Arredonda a média para a quantidade a sugerir (D5): 'un' ao inteiro mais
/// próximo (mínimo 1); 'kg' aos 100 g mais próximos (mínimo 100 g).
num arredondarSugestao(double media, Unidade unidade) {
  switch (unidade) {
    case Unidade.un:
      return max(1, media.round());
    case Unidade.kg:
      final g = kgParaG(media);
      return max(100, ((g + 50) ~/ 100) * 100) / 1000;
  }
}

/// Monta as linhas da sugestão: cruza as médias com os artigos, as lojas, os
/// itens da lista e os preços. Ficam de fora os artigos que já não existem e
/// as lojas que não existem ou estão arquivadas.
List<SugestaoLinha> montarSugestoes({
  required List<MediaCompra> medias,
  required List<Artigo> artigos,
  required List<Loja> lojas,
  required List<ItemLista> itens,
  required List<PrecoAtual> precos,
}) {
  final artigoPorId = {for (final a in artigos) a.id: a};
  final ordemLoja = {for (var i = 0; i < lojas.length; i++) lojas[i].id: i};
  final itemPorChave = {for (final i in itens) '${i.lojaId}|${i.artigoId}': i};
  final precoPorChave = {
    for (final p in precos) '${p.lojaId}|${p.artigoId}': p.precoCent,
  };

  final linhas = <SugestaoLinha>[];
  for (final m in medias) {
    final artigo = artigoPorId[m.artigoId];
    final iLoja = ordemLoja[m.lojaId];
    if (artigo == null || iLoja == null) continue;
    final loja = lojas[iLoja];
    if (loja.arquivada) continue;
    final chave = '${m.lojaId}|${m.artigoId}';
    final item = itemPorChave[chave];
    linhas.add(
      SugestaoLinha(
        artigo: artigo,
        loja: loja,
        meses: m.meses,
        sugerida: arredondarSugestao(m.media, artigo.unidade),
        naLista: item != null && item.incluido ? item.qtd : null,
        noCarrinho: item != null && item.incluido && item.comprado,
        anterior: item,
        precoCent: precoPorChave[chave],
      ),
    );
  }

  linhas.sort((a, b) {
    final porLoja = ordemLoja[a.loja.id]!.compareTo(ordemLoja[b.loja.id]!);
    if (porLoja != 0) return porLoja;
    return a.artigo.nome.toLowerCase().compareTo(b.artigo.nome.toLowerCase());
  });
  return linhas;
}
