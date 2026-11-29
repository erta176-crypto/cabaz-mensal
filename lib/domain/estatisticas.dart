/// Estatísticas do Painel e dados do Histórico. Funções puras e modelos,
/// sem Flutter nem Supabase. Dinheiro sempre em cêntimos inteiros.
library;

import 'dart:math';

import 'texto.dart';

/// Período dos filtros do Painel e do Histórico.
enum Periodo {
  esteMes('Este mês'),
  ultimos3Meses('Últimos 3 meses'),
  ultimos12Meses('Últimos 12 meses'),
  esteAno('Este ano'),
  tudo('Todo o histórico');

  const Periodo(this.rotulo);
  final String rotulo;
}

/// Datas inclusivas [de, ate] do período, a contar de [hoje] (só a data conta).
/// Os períodos em meses são de calendário: `de` é o dia 1 do primeiro mês.
({DateTime de, DateTime ate}) intervaloDe(Periodo p, DateTime hoje) {
  final ate = DateTime(hoje.year, hoje.month, hoje.day);
  final de = switch (p) {
    Periodo.esteMes => DateTime(hoje.year, hoje.month, 1),
    Periodo.ultimos3Meses => DateTime(hoje.year, hoje.month - 2, 1),
    Periodo.ultimos12Meses => DateTime(hoje.year, hoje.month - 11, 1),
    Periodo.esteAno => DateTime(hoje.year, 1, 1),
    Periodo.tudo => DateTime(2000, 1, 1),
  };
  return (de: de, ate: ate);
}

/// Filtro do painel e do histórico. Record: tem igualdade de valor (serve de
/// chave do provider family).
typedef FiltroCompras = ({Periodo periodo, String? lojaId});

int _int(Object? v) => (v as num).toInt();

/// O PostgREST devolve `numeric` como número; aceita também texto.
double _double(Object? v) => switch (v) {
  num n => n.toDouble(),
  String s => double.parse(s),
  _ => throw FormatException('Número inválido: $v'),
};

class TotalMes {
  const TotalMes(this.mes, this.totalCent, this.nCompras);

  /// Dia 1 do mês.
  final DateTime mes;
  final int totalCent;
  final int nCompras;
}

class TotalLoja {
  const TotalLoja(this.lojaId, this.totalCent, this.nCompras);
  final String lojaId;
  final int totalCent;
  final int nCompras;
}

class TotalCategoria {
  const TotalCategoria(this.categoriaId, this.totalCent);

  /// null = sem categoria.
  final String? categoriaId;
  final int totalCent;
}

class TotalArtigo {
  const TotalArtigo(this.artigoId, this.totalCent, this.nLinhas);
  final String artigoId;
  final int totalCent;
  final int nLinhas;
}

/// Resultado da RPC `painel`.
class DadosPainel {
  const DadosPainel({
    required this.totalCent,
    required this.nCompras,
    required this.poupancaCent,
    required this.porMes,
    required this.porLoja,
    required this.porCategoria,
    required this.artigos,
  });

  final int totalCent;
  final int nCompras;
  final int poupancaCent;
  final List<TotalMes> porMes;
  final List<TotalLoja> porLoja;
  final List<TotalCategoria> porCategoria;
  final List<TotalArtigo> artigos;

  /// Média por compra em cêntimos, arredondada; 0 se não há compras.
  int get mediaCent => nCompras == 0 ? 0 : (totalCent / nCompras).round();

  /// Lê o JSON da RPC (os números podem chegar como `int` ou `num`).
  factory DadosPainel.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> lista(String chave) =>
        (j[chave] as List).cast<Map<String, dynamic>>();
    return DadosPainel(
      totalCent: _int(j['total_cent']),
      nCompras: _int(j['n_compras']),
      poupancaCent: _int(j['poupanca_cent']),
      porMes: [
        for (final m in lista('por_mes'))
          TotalMes(
            _mesDeTexto(m['mes'] as String),
            _int(m['total_cent']),
            _int(m['n_compras']),
          ),
      ],
      porLoja: [
        for (final m in lista('por_loja'))
          TotalLoja(
            m['loja_id'] as String,
            _int(m['total_cent']),
            _int(m['n_compras']),
          ),
      ],
      porCategoria: [
        for (final m in lista('por_categoria'))
          TotalCategoria(m['categoria_id'] as String?, _int(m['total_cent'])),
      ],
      artigos: [
        for (final m in lista('artigos'))
          TotalArtigo(
            m['artigo_id'] as String,
            _int(m['total_cent']),
            _int(m['n_linhas']),
          ),
      ],
    );
  }

  /// Mesmo formato que a RPC devolve (para a cache).
  Map<String, dynamic> toJson() => {
    'total_cent': totalCent,
    'n_compras': nCompras,
    'poupanca_cent': poupancaCent,
    'por_mes': [
      for (final m in porMes)
        {
          'mes': _mesParaTexto(m.mes),
          'total_cent': m.totalCent,
          'n_compras': m.nCompras,
        },
    ],
    'por_loja': [
      for (final l in porLoja)
        {
          'loja_id': l.lojaId,
          'total_cent': l.totalCent,
          'n_compras': l.nCompras,
        },
    ],
    'por_categoria': [
      for (final c in porCategoria)
        {'categoria_id': c.categoriaId, 'total_cent': c.totalCent},
    ],
    'artigos': [
      for (final a in artigos)
        {
          'artigo_id': a.artigoId,
          'total_cent': a.totalCent,
          'n_linhas': a.nLinhas,
        },
    ],
  };
}

/// `YYYY-MM` → dia 1 desse mês.
DateTime _mesDeTexto(String s) {
  final partes = s.split('-');
  return DateTime(int.parse(partes[0]), int.parse(partes[1]), 1);
}

String _mesParaTexto(DateTime m) =>
    '${m.year.toString().padLeft(4, '0')}-${m.month.toString().padLeft(2, '0')}';

/// Um [TotalMes] por cada mês de [de] a [ate], com zeros nos meses sem compras.
List<TotalMes> mesesCompletos(
  List<TotalMes> porMes,
  DateTime de,
  DateTime ate,
) {
  final existentes = {for (final m in porMes) m.mes: m};
  final fim = DateTime(ate.year, ate.month, 1);
  final r = <TotalMes>[];
  for (var m = DateTime(de.year, de.month, 1); !m.isAfter(fim);) {
    r.add(existentes[m] ?? TotalMes(m, 0, 0));
    m = DateTime(m.year, m.month + 1, 1);
  }
  return r;
}

/// As [n] primeiras categorias e o resto somado em `outrasCent` (0 se não
/// houver resto). A lista já vem ordenada.
({List<TotalCategoria> topo, int outrasCent}) categoriasTopo(
  List<TotalCategoria> todas, {
  int n = 8,
}) {
  final topo = todas.take(n).toList();
  final outras = todas.skip(n).fold<int>(0, (s, c) => s + c.totalCent);
  return (topo: topo, outrasCent: outras);
}

/// Um artigo da lista de uma barra do Painel (RPC `artigos_do_painel`).
class ArtigoDetalhe {
  const ArtigoDetalhe({
    required this.artigoId,
    required this.totalCent,
    required this.quantidade,
    required this.pesoG,
    required this.nCompras,
  });

  final String artigoId;

  /// Soma do `pago_cent` das linhas.
  final int totalCent;
  final int quantidade;
  final int pesoG;
  final int nCompras;

  /// Comprado ao peso (mostra-se em kg).
  bool get porPeso => pesoG > 0;
}

/// Barra do Painel tocada: o filtro do Painel e o que a barra representa.
/// Igualdade por valor (é a chave do `detalhePainelProvider`).
class BarraPainel {
  const BarraPainel({
    required this.filtro,
    this.lojaId,
    this.categoriaIds = const [],
    this.semCategoria = false,
  });

  final FiltroCompras filtro;

  /// Loja da barra (vista por loja); null = a do filtro.
  final String? lojaId;

  /// Categorias da barra (uma, ou várias em "Outras").
  final List<String> categoriaIds;

  /// Inclui as linhas sem categoria ("Sem categoria" ou dentro de "Outras").
  final bool semCategoria;

  @override
  bool operator ==(Object other) =>
      other is BarraPainel &&
      other.filtro == filtro &&
      other.lojaId == lojaId &&
      other.semCategoria == semCategoria &&
      other.categoriaIds.length == categoriaIds.length &&
      Iterable<int>.generate(categoriaIds.length)
          .every((i) => other.categoriaIds[i] == categoriaIds[i]);

  @override
  int get hashCode =>
      Object.hash(filtro, lojaId, semCategoria, Object.hashAll(categoriaIds));
}

/// Artigos que dão o valor de uma barra do Painel (Fase 14). A soma
/// [totalCent] é igual ao valor da barra.
class DetalhePainel {
  const DetalhePainel({
    required this.artigos,
    required this.semArtigoCent,
    required this.diferencaCent,
  });

  /// Por ordem do total, do maior para o menor.
  final List<ArtigoDetalhe> artigos;

  /// Linhas sem artigo.
  final int semArtigoCent;

  /// Só por loja: total das compras menos a soma das suas linhas.
  final int diferencaCent;

  int get totalCent =>
      artigos.fold(0, (s, a) => s + a.totalCent) +
      semArtigoCent +
      diferencaCent;

  factory DetalhePainel.fromJson(Map<String, dynamic> j) => DetalhePainel(
    artigos: [
      for (final m in (j['artigos'] as List).cast<Map<String, dynamic>>())
        ArtigoDetalhe(
          artigoId: m['artigo_id'] as String,
          totalCent: _int(m['total_cent']),
          quantidade: _int(m['quantidade']),
          pesoG: _int(m['peso_g']),
          nCompras: _int(m['n_compras']),
        ),
    ],
    semArtigoCent: _int(j['sem_artigo_cent']),
    diferencaCent: _int(j['diferenca_cent']),
  );
}

/// Resultado do painel com a origem: do servidor ou da cache.
class ResultadoPainel {
  const ResultadoPainel(this.dados, {this.guardadoEm});
  final DadosPainel dados;

  /// Preenchido quando os dados vêm da cache (sem rede).
  final DateTime? guardadoEm;
}

/// Uma compra no histórico (linha da RPC `historico_compras`).
class CompraResumo {
  const CompraResumo({
    required this.id,
    required this.lojaId,
    required this.data,
    this.local,
    required this.totalCent,
    required this.poupancaCent,
    required this.origem,
    required this.rever,
    required this.nLinhas,
    this.esperaTalao = false,
  });

  final String id;
  final String lojaId;
  final DateTime data;
  final String? local;
  final int totalCent;
  final int poupancaCent;
  final String origem;
  final bool rever;
  final int nLinhas;

  /// Compra da Lista à espera do talão: aparece, mas não conta.
  final bool esperaTalao;

  factory CompraResumo.fromMap(Map<String, dynamic> m) => CompraResumo(
    id: m['id'] as String,
    lojaId: m['loja_id'] as String,
    data: DateTime.parse(m['data'] as String),
    local: m['local'] as String?,
    totalCent: _int(m['total_cent']),
    poupancaCent: _int(m['poupanca_cent']),
    origem: m['origem'] as String,
    rever: m['rever'] as bool,
    nLinhas: _int(m['n_linhas']),
    esperaTalao: m['espera_talao'] as bool? ?? false,
  );
}

/// O local sem o nome da loja à frente, para não o repetir no Histórico:
/// ("Pingo Doce Entroncamento", "Pingo Doce") → "Entroncamento". Compara
/// sem maiúsculas nem acentos; null se não sobra nada.
String? localSemLoja(String? local, String loja) {
  if (local == null) return null;
  final separador = RegExp(r'[\s\-·,.]+');
  final palavrasLoja = [
    for (final p in normalizar(loja).split(separador))
      if (p.isNotEmpty) p,
  ];
  final palavras = local.trim().split(RegExp(r'\s+'));
  var i = 0;
  var j = 0;
  // Palavra a palavra; "E.Leclerc" no local conta como "e" e "leclerc".
  while (i < palavras.length && j < palavrasLoja.length) {
    final partes = [
      for (final p in normalizar(palavras[i]).split(separador))
        if (p.isNotEmpty) p,
    ];
    if (partes.isEmpty) {
      i++;
      continue;
    }
    if (j + partes.length > palavrasLoja.length) break;
    var igual = true;
    for (var k = 0; k < partes.length; k++) {
      if (partes[k] != palavrasLoja[j + k]) igual = false;
    }
    if (!igual) break;
    i++;
    j += partes.length;
  }
  if (j < palavrasLoja.length) i = 0; // o nome da loja não estava todo
  final resto = palavras
      .skip(i)
      .join(' ')
      .replaceFirst(RegExp(r'^[\s\-·,.]+'), '');
  return resto.isEmpty ? null : resto;
}

/// Meses do mini-gráfico do Histórico: os do período, no máximo 12, até ao
/// mês de [hoje] (o mais antigo primeiro).
List<DateTime> mesesDoGrafico(Periodo p, DateTime hoje) {
  final de = intervaloDe(p, hoje).de;
  final fim = DateTime(hoje.year, hoje.month);
  final n = min(12, (fim.year - de.year) * 12 + fim.month - de.month + 1);
  return [for (var i = n - 1; i >= 0; i--) DateTime(fim.year, fim.month - i)];
}

/// Média de compra de um artigo na janela da sugestão (RPC `sugestao_lista`).
class MediaCompra {
  const MediaCompra({
    required this.artigoId,
    required this.lojaId,
    required this.meses,
    required this.media,
  });

  final String artigoId;

  /// Loja sugerida (a de mais compras na janela; empate: a mais recente).
  final String lojaId;

  /// Meses (de `p_meses`) em que o artigo foi comprado na janela.
  final int meses;

  /// Unidades ou quilos por mês, sem arredondar.
  final double media;

  factory MediaCompra.fromMap(Map<String, dynamic> m) => MediaCompra(
    artigoId: m['artigo_id'] as String,
    lojaId: m['loja_id'] as String,
    meses: (m['meses_com_compra'] as num).toInt(),
    media: _double(m['media']),
  );
}

/// Um mês do Histórico: todas as compras; o número e o total só contam as
/// que não estão à espera do talão.
typedef MesDoHistorico = ({
  DateTime mes,
  List<CompraResumo> compras,
  int nCompras,
  int totalCent,
});

/// Agrupa as compras (já ordenadas por data desc) por mês, mantendo a ordem.
List<MesDoHistorico> porMes(List<CompraResumo> compras) {
  final grupos = <DateTime, List<CompraResumo>>{};
  for (final c in compras) {
    (grupos[DateTime(c.data.year, c.data.month, 1)] ??= []).add(c);
  }
  return [
    for (final e in grupos.entries)
      (
        mes: e.key,
        compras: e.value,
        nCompras: e.value.where((c) => !c.esperaTalao).length,
        totalCent: e.value.fold<int>(
          0,
          (s, c) => c.esperaTalao ? s : s + c.totalCent,
        ),
      ),
  ];
}
