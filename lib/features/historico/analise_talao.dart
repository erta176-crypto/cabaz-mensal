/// Análise do talão no detalhe da compra (Fase 27, decisão 0023). Regras
/// puras, sem Flutter nem rede: compara cada linha com os preços do mesmo
/// artigo nos 6 meses anteriores, na mesma escala (decisão 0018).
library;

import '../../domain/estatisticas.dart';
import '../../domain/medida.dart';
import '../../domain/modelos.dart';
import '../comparar/comparar_logica.dart';

/// Estado do preço de uma linha face à base.
enum EstadoPreco { bom, perto, caro, semBase }

/// O preço mais baixo da base, com a loja e o dia do registo.
class Referencia {
  const Referencia({
    required this.precoEscalaCent,
    required this.lojaId,
    required this.data,
  });

  final int precoEscalaCent;
  final String lojaId;
  final DateTime data;
}

/// A análise de uma linha, na escala em que foi comparada.
class AnaliseLinha {
  const AnaliseLinha({
    required this.estado,
    this.escala,
    this.precoEscalaCent,
    this.referencia,
    this.percentagem,
    this.comDesconto = false,
  });

  final EstadoPreco estado;
  final Escala? escala;

  /// O preço da linha na escala (€/kg, €/L ou por unidade).
  final int? precoEscalaCent;

  final Referencia? referencia;

  /// "+N %" acima do mais baixo, só em [EstadoPreco.perto] e
  /// [EstadoPreco.caro].
  final int? percentagem;

  /// A linha foi comparada pelo preço pago, depois do desconto (Fase 27b).
  final bool comDesconto;
}

/// A análise de todas as linhas de uma compra, pela mesma ordem recebida.
class AnaliseCompra {
  const AnaliseCompra({
    required this.linhas,
    required this.comBase,
    required this.bons,
    required this.caros,
  });

  /// Uma análise por linha de [analisarCompra], na ordem das linhas.
  final List<AnaliseLinha> linhas;

  /// Linhas com estado diferente de [EstadoPreco.semBase].
  final int comBase;

  final int bons;
  final int caros;
}

/// Analisa cada linha de [compra] contra os registos do mesmo artigo, de
/// qualquer loja e origem, com dia de calendário em `[d − 183 dias, d)`.
AnaliseCompra analisarCompra({
  required CompraResumo compra,
  required List<LinhaCompra> linhas,
  required Map<String, Artigo> artigos,
  required Map<String, List<RegistoPreco>> registosPorArtigo,
}) {
  final dia = DateTime.utc(
    compra.data.year,
    compra.data.month,
    compra.data.day,
  );
  final inicio = dia.subtract(const Duration(days: 183));
  final analises = [
    for (final linha in linhas)
      _analisarLinha(
        linha: linha,
        lojaId: compra.lojaId,
        artigos: artigos,
        registosPorArtigo: registosPorArtigo,
        dia: dia,
        inicio: inicio,
      ),
  ];
  return AnaliseCompra(
    linhas: analises,
    comBase: analises.where((a) => a.estado != EstadoPreco.semBase).length,
    bons: analises.where((a) => a.estado == EstadoPreco.bom).length,
    caros: analises.where((a) => a.estado == EstadoPreco.caro).length,
  );
}

AnaliseLinha _analisarLinha({
  required LinhaCompra linha,
  required String lojaId,
  required Map<String, Artigo> artigos,
  required Map<String, List<RegistoPreco>> registosPorArtigo,
  required DateTime dia,
  required DateTime inicio,
}) {
  const semBase = AnaliseLinha(estado: EstadoPreco.semBase);
  final artigoId = linha.artigoId;
  final precoUnit = linha.precoUnitCent;
  if (artigoId == null || precoUnit == null) return semBase;
  final artigo = artigos[artigoId];
  if (artigo == null) return semBase;

  final registos = registosPorArtigo[artigoId] ?? const <RegistoPreco>[];
  final base = <(int, RegistoPreco)>[];
  late final Escala escala;
  late final int precoLinha;
  var comDesconto = false;

  if (artigo.unidade == Unidade.kg) {
    final peso = linha.pesoG;
    if (peso == null) return semBase;
    escala = Escala.kg;
    if (linha.descontoCent > 0 && peso > 0) {
      precoLinha = (linha.pagoCent * 1000 / peso).round();
      comDesconto = true;
    } else {
      precoLinha = precoUnit;
    }
    for (final r in registos) {
      if (_naJanela(r, inicio, dia)) base.add((r.precoCent, r));
    }
  } else {
    final medidaLinha = medidaDoRegisto(
      RegistoPreco(
        id: linha.id,
        artigoId: artigoId,
        lojaId: lojaId,
        data: dia,
        precoCent: precoUnit,
        origem: OrigemPreco.talao,
        texto: linha.textoOriginal,
      ),
      artigo.embalagens,
      artigo.nome,
    )?.medida;
    if (medidaLinha != null) {
      escala = medidaLinha.tipo == TipoMedida.g ? Escala.kg : Escala.litro;
      final quantidade = linha.quantidade;
      if (linha.descontoCent > 0 && quantidade != null && quantidade > 0) {
        precoLinha = precoPorMilCent(
          (linha.pagoCent / quantidade).round(),
          medidaLinha,
        );
        comDesconto = true;
      } else {
        precoLinha = precoPorMilCent(precoUnit, medidaLinha);
      }
      for (final r in registos) {
        if (!_naJanela(r, inicio, dia)) continue;
        final medida = medidaDoRegisto(
          r,
          artigo.embalagens,
          artigo.nome,
        )?.medida;
        if (medida != null && medida.tipo == medidaLinha.tipo) {
          base.add((precoPorMilCent(r.precoCent, medida), r));
        }
      }
    } else {
      escala = Escala.unidade;
      final quantidade = linha.quantidade;
      if (linha.descontoCent > 0 && quantidade != null && quantidade > 0) {
        precoLinha = (linha.pagoCent / quantidade).round();
        comDesconto = true;
      } else {
        precoLinha = precoUnit;
      }
      for (final r in registos) {
        if (!_naJanela(r, inicio, dia)) continue;
        if (medidaDoRegisto(r, artigo.embalagens, artigo.nome) == null) {
          base.add((r.precoCent, r));
        }
      }
    }
  }

  if (base.length < 2) return semBase;

  var melhorPreco = base.first.$1;
  var melhor = base.first.$2;
  for (final (preco, registo) in base.skip(1)) {
    if (preco <= melhorPreco) {
      melhorPreco = preco;
      melhor = registo;
    }
  }

  final EstadoPreco estado;
  if (precoLinha <= melhorPreco) {
    estado = EstadoPreco.bom;
  } else if (precoLinha * 100 <= melhorPreco * 105) {
    estado = EstadoPreco.perto;
  } else {
    estado = EstadoPreco.caro;
  }

  return AnaliseLinha(
    estado: estado,
    escala: escala,
    precoEscalaCent: precoLinha,
    referencia: Referencia(
      precoEscalaCent: melhorPreco,
      lojaId: melhor.lojaId,
      data: melhor.data,
    ),
    percentagem: estado == EstadoPreco.bom || melhorPreco == 0
        ? null
        : ((precoLinha - melhorPreco) * 100 / melhorPreco).round(),
    comDesconto: comDesconto,
  );
}

bool _naJanela(RegistoPreco registo, DateTime inicio, DateTime dia) {
  final d = DateTime.utc(
    registo.data.year,
    registo.data.month,
    registo.data.day,
  );
  return !d.isBefore(inicio) && d.isBefore(dia);
}
