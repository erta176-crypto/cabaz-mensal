/// Dos talões lidos ao lote da RPC importar_lote, com a mesma convenção dos
/// talões já importados: total = o que se pagou, descontos da compra
/// repartidos pelas linhas, origem 'importacao' (decisão D6 da Fase 5).
library;

import '../../domain/modelos.dart';
import '../../domain/texto.dart';
import '../analise_comum.dart';
import '../previsualizacao.dart';
import 'ler_talao.dart';
import 'seccoes.dart';
import 'talao.dart';

enum EstadoTalao {
  novo('Novo'),
  jaExiste('Já importado'),
  repetidoNoLote('Repetido neste lote'),
  aRever('A rever: a soma das linhas não bate com o total');

  const EstadoTalao(this.rotulo);
  final String rotulo;

  /// Entra no lote (os "a rever" entram com a compra marcada para rever).
  bool get importa => this == novo || this == aRever;
}

class LinhaAnalisada {
  const LinhaAnalisada({
    required this.linha,
    required this.descontoTotalCent,
    required this.artigo,
    required this.nomeNovo,
    this.categoriaSugerida,
  });

  final LinhaTalao linha;

  /// Desconto do próprio artigo mais a parte do desconto da compra.
  final int descontoTotalCent;

  /// Artigo encontrado pelo nome ou alias; null = artigo novo.
  final Artigo? artigo;

  /// Nome do artigo novo: o texto com só a 1.ª letra maiúscula.
  final String nomeNovo;

  /// Id da categoria sugerida pela secção do talão (para um artigo novo).
  final String? categoriaSugerida;

  int get pagoCent => linha.brutoCent - descontoTotalCent;
}

class TalaoAnalisado {
  const TalaoAnalisado({
    required this.ficheiro,
    required this.talao,
    required this.loja,
    required this.estado,
    required this.linhas,
    this.substitui,
  });

  final String ficheiro;
  final TalaoLido talao;
  final Loja loja;
  final EstadoTalao estado;
  final List<LinhaAnalisada> linhas;

  /// Compra da Lista que este talão substitui (se a caixa ficar marcada).
  final CompraExistente? substitui;
}

class NaoReconhecido {
  const NaoReconhecido(this.ficheiro, this.motivo);
  final String ficheiro;
  final String motivo;
}

/// Escolha feita na pré-visualização para um texto de uma loja.
sealed class EscolhaArtigo {
  const EscolhaArtigo();
}

/// Ligar o texto a um artigo que já existe.
class LigarArtigo extends EscolhaArtigo {
  const LigarArtigo(this.artigoId);
  final String artigoId;
}

/// Criar um artigo novo com outro nome e/ou categoria.
class NovoArtigo extends EscolhaArtigo {
  const NovoArtigo({required this.nome, this.categoriaId});
  final String nome;
  final String? categoriaId;
}

/// Chave das escolhas: o mesmo texto na mesma loja liga-se junto.
String chaveEscolha(String lojaId, String texto) =>
    '$lojaId|${normalizar(texto).trim()}';

/// "PAO FORMA 14 CEREAIS" → "Pao forma 14 cereais".
String nomeDoTexto(String texto) {
  final t = texto.trim().toLowerCase();
  return t.isEmpty ? t : t[0].toUpperCase() + t.substring(1);
}

/// Reparte [desconto] por [valores] em proporção, com a soma exata: os
/// cêntimos que sobram vão para os maiores valores; nenhum fica com mais
/// desconto do que o seu valor.
List<int> repartirDesconto(List<int> valores, int desconto) {
  final soma = valores.fold(0, (a, b) => a + b);
  if (valores.isEmpty || desconto <= 0 || soma <= 0) {
    return List.filled(valores.length, 0);
  }
  if (desconto >= soma) return [...valores];
  final partes = [for (final v in valores) desconto * v ~/ soma];
  var resto = desconto - partes.fold(0, (a, b) => a + b);
  final ordem = List.generate(valores.length, (i) => i)
    ..sort((a, b) => valores[b].compareTo(valores[a]));
  for (var k = 0; resto > 0; k = (k + 1) % ordem.length) {
    final i = ordem[k];
    if (partes[i] < valores[i]) {
      partes[i]++;
      resto--;
    }
  }
  return partes;
}

/// Um talão lido, com o ficheiro (ou fotografia) de onde veio.
typedef TalaoDoFicheiro = ({String ficheiro, TalaoLido talao});

/// Lê o texto de cada talão; os que não se leem ficam com o motivo.
({List<TalaoDoFicheiro> lidos, List<NaoReconhecido> falhas}) lerTaloes(
  List<({String ficheiro, String texto})> textos,
) {
  final lidos = <TalaoDoFicheiro>[];
  final falhas = <NaoReconhecido>[];
  for (final (:ficheiro, :texto) in textos) {
    try {
      switch (lerTalao(texto)) {
        case final t?:
          lidos.add((ficheiro: ficheiro, talao: t));
        case null:
          falhas.add(
            NaoReconhecido(ficheiro, 'Formato de talão não reconhecido'),
          );
      }
    } on FormatException catch (e) {
      falhas.add(NaoReconhecido(ficheiro, e.message));
    }
  }
  return (lidos: lidos, falhas: falhas);
}

/// Lê os talões, reconhece a loja e marca os repetidos.
({List<TalaoAnalisado> taloes, List<NaoReconhecido> naoReconhecidos})
analisarTaloes(
  List<({String ficheiro, String texto})> textos,
  Catalogo cat,
  List<CompraExistente> existentes,
) {
  final l = lerTaloes(textos);
  final r = analisarLidos(l.lidos, cat, existentes);
  final ordem = {for (final (i, t) in textos.indexed) t.ficheiro: i};
  return (
    taloes: r.taloes,
    naoReconhecidos: [...l.falhas, ...r.naoReconhecidos]
      ..sort((a, b) => ordem[a.ficheiro]!.compareTo(ordem[b.ficheiro]!)),
  );
}

/// Analisa talões já lidos (também depois de corrigidos na
/// pré-visualização): loja, estado, repetidos e artigo de cada linha. Os
/// repetidos dependem do lote todo, por isso analisa-se sempre o lote todo.
({List<TalaoAnalisado> taloes, List<NaoReconhecido> naoReconhecidos})
analisarLidos(
  List<TalaoDoFicheiro> lidos,
  Catalogo cat,
  List<CompraExistente> existentes,
) {
  final taloes = <TalaoAnalisado>[];
  final falhas = <NaoReconhecido>[];
  final vistos = <String>{};

  for (final (:ficheiro, talao: t) in lidos) {
    final loja = cat.loja(t.loja);
    if (loja == null) {
      falhas.add(
        NaoReconhecido(
          ficheiro,
          'A loja ${t.loja} não existe; cria-a em Artigos',
        ),
      );
      continue;
    }

    final chave =
        '${loja.id}|${t.numero ?? '${dataIso(t.data)}|${t.totalCent}'}';
    // As compras da Lista não contam: o talão delas entra e substitui-as.
    final jaExiste = existentes.any(
      (e) =>
          e.origem != 'lista' &&
          e.lojaId == loja.id &&
          dataIso(e.data) == dataIso(t.data) &&
          e.totalCent == t.totalCent,
    );
    final estado = jaExiste
        ? EstadoTalao.jaExiste
        : !vistos.add(chave)
        ? EstadoTalao.repetidoNoLote
        : t.bate && t.naoReconhecidas.isEmpty
        ? EstadoTalao.novo
        : EstadoTalao.aRever;

    final parte = repartirDesconto([
      for (final l in t.linhas) l.brutoCent - l.descontoCent,
    ], t.descontoCompraCent);
    taloes.add(
      TalaoAnalisado(
        ficheiro: ficheiro,
        talao: t,
        loja: loja,
        estado: estado,
        linhas: [
          for (final (i, l) in t.linhas.indexed)
            LinhaAnalisada(
              linha: l,
              descontoTotalCent: l.descontoCent + parte[i],
              artigo: cat.artigo(l.texto) ?? cat.artigo(nomeDoTexto(l.texto)),
              nomeNovo: nomeDoTexto(l.texto),
              categoriaSugerida: switch (categoriaDaSeccao(l.seccao)) {
                final nome? => cat.categoria(nome)?.id,
                null => null,
              },
            ),
        ],
      ),
    );
  }
  return (
    taloes: _comSubstituicoes(taloes, existentes),
    naoReconhecidos: falhas,
  );
}

/// Dá a cada talão que entra a compra da Lista que substitui: mesma loja,
/// data a ± 1 dia; primeiro a data mais próxima e depois o total mais
/// próximo. Cada compra serve um só talão, e os pares melhores do lote todo
/// escolhem primeiro.
List<TalaoAnalisado> _comSubstituicoes(
  List<TalaoAnalisado> taloes,
  List<CompraExistente> existentes,
) {
  int dias(DateTime a, DateTime b) => DateTime.utc(
    a.year,
    a.month,
    a.day,
  ).difference(DateTime.utc(b.year, b.month, b.day)).inDays.abs();
  final pares = <({int i, CompraExistente c, int dias, int diferenca})>[
    for (final (i, t) in taloes.indexed)
      if (t.estado.importa)
        for (final c in existentes)
          if (c.origem == 'lista' &&
              c.lojaId == t.loja.id &&
              dias(c.data, t.talao.data) <= 1)
            (
              i: i,
              c: c,
              dias: dias(c.data, t.talao.data),
              diferenca: (c.totalCent - t.talao.totalCent).abs(),
            ),
  ];
  pares.sort((a, b) {
    for (final r in [
      a.dias.compareTo(b.dias),
      a.diferenca.compareTo(b.diferenca),
      a.i.compareTo(b.i),
    ]) {
      if (r != 0) return r;
    }
    return a.c.id.compareTo(b.c.id);
  });
  final porTalao = <int, CompraExistente>{};
  final usadas = <String>{};
  for (final p in pares) {
    if (!porTalao.containsKey(p.i) && usadas.add(p.c.id)) porTalao[p.i] = p.c;
  }
  return [
    for (final (i, t) in taloes.indexed)
      TalaoAnalisado(
        ficheiro: t.ficheiro,
        talao: t.talao,
        loja: t.loja,
        estado: t.estado,
        linhas: t.linhas,
        substitui: porTalao[i],
      ),
  ];
}

/// Texto de talão a guardar como alias depois de importar.
typedef AliasNovo = ({String lojaId, String texto, String artigoId});

/// O lote para a RPC importar_lote com os talões que entram
/// ([EstadoTalao.importa]); [escolhas] (por [chaveEscolha]) trocam o artigo
/// de uma linha. [aliases]: os textos que não ligavam a nenhum artigo
/// (novos ou ligados à mão), para gravar depois de importar — da próxima
/// vez ligam sozinhos, mesmo que o artigo mude de nome. Os ficheiros em
/// [naoSubstituir] entram sem substituir a compra da Lista.
({LoteImportacao lote, List<AliasNovo> aliases}) loteDosTaloes(
  List<TalaoAnalisado> taloes,
  Map<String, EscolhaArtigo> escolhas,
  Catalogo cat, {
  Set<String> naoSubstituir = const {},
  String Function()? novoId,
}) {
  final lote = LoteImportacao();
  final r = Resolvedor(cat, lote, novoId: novoId);
  final nomeCategoria = {for (final c in cat.categorias) c.id: c.nome};
  final aliases = <String, AliasNovo>{};

  String artigoDe(TalaoAnalisado t, LinhaAnalisada l) {
    final unidade = l.linha.pesoG != null ? Unidade.kg : Unidade.un;
    switch (escolhas[chaveEscolha(t.loja.id, l.linha.texto)]) {
      case LigarArtigo(:final artigoId):
        return artigoId;
      case NovoArtigo(:final nome, :final categoriaId):
        return (r.artigoExistente(nome) ??
                r.criarArtigo(
                  nome,
                  categoria: nomeCategoria[categoriaId],
                  unidade: unidade,
                ))
            .id;
      case null:
        return (l.artigo ??
                r.artigoExistente(l.nomeNovo) ??
                r.criarArtigo(
                  l.nomeNovo,
                  categoria: nomeCategoria[l.categoriaSugerida],
                  unidade: unidade,
                ))
            .id;
    }
  }

  for (final t in taloes.where((t) => t.estado.importa)) {
    final compraId = r.novoId();
    final data = dataIso(t.talao.data);
    if (t.substitui case final c? when !naoSubstituir.contains(t.ficheiro)) {
      lote.substitui.add(c.id);
    }
    lote.compras.add({
      'id': compraId,
      'loja_id': t.loja.id,
      'local': t.talao.local,
      'data': data,
      'total_cent': t.talao.totalCent,
      'poupanca_cent': t.linhas.fold(0, (s, l) => s + l.descontoTotalCent),
      'ficheiro': t.ficheiro,
      'rever': t.estado == EstadoTalao.aRever,
    });
    for (final l in t.linhas) {
      final artigoId = artigoDe(t, l);
      final chave = chaveEscolha(t.loja.id, l.linha.texto);
      if (l.artigo == null || escolhas.containsKey(chave)) {
        aliases[chave] = (
          lojaId: t.loja.id,
          texto: l.linha.texto,
          artigoId: artigoId,
        );
      }
      lote.linhas.add({
        'id': r.novoId(),
        'compra_id': compraId,
        'artigo_id': artigoId,
        'texto_original': l.linha.texto,
        'quantidade': l.linha.quantidade,
        'peso_g': l.linha.pesoG,
        'preco_unit_cent': l.linha.precoUnitCent,
        'bruto_cent': l.linha.brutoCent,
        'desconto_cent': l.descontoTotalCent,
        'pago_cent': l.pagoCent,
      });
      lote.precos.add({
        'id': r.novoId(),
        'artigo_id': artigoId,
        'loja_id': t.loja.id,
        'data': data,
        'preco_cent': l.linha.precoUnitCent,
        'origem': 'talao',
        'texto': l.linha.texto,
      });
    }
  }
  return (lote: lote, aliases: aliases.values.toList());
}
