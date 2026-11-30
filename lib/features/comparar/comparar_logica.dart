/// Comparação de preços entre os meus registos e os preços online (P2, bloco
/// B2). Regras puras, sem Flutter nem rede; preços por kg, por litro ou por
/// unidade (nunca se misturam escalas, como na Fase 18).
library;

import '../../domain/medida.dart';
import '../../domain/modelos.dart';
import '../../domain/produto_online.dart';
import '../../domain/texto.dart';

/// Escala de uma oferta.
enum Escala { kg, litro, unidade }

/// Uma oferta do Comparar: um preço meu numa loja, ou um produto online.
class Oferta {
  const Oferta({
    required this.nome,
    required this.lojaNome,
    this.artigo,
    required this.precoCent,
    required this.escala,
    required this.precoEscalaCent,
    required this.data,
    required this.online,
    required this.antigo,
    required this.desatualizado,
    this.promocao,
    this.precoAntesCent,
  });

  final String nome;
  final String lojaNome;

  /// null nas ofertas online.
  final Artigo? artigo;

  /// Como foi pago ou anunciado (por kg nos artigos 'kg' e nos online por_kg).
  final int precoCent;

  final Escala escala;

  /// €/kg, €/L ou por unidade.
  final int precoEscalaCent;

  final DateTime data;
  final bool online;

  /// Registo com mais de 183 dias (Q3 A).
  final bool antigo;

  /// Preço online fora da validade (D4).
  final bool desatualizado;

  final String? promocao;
  final int? precoAntesCent;

  /// Conta para a mais barata e para o "+N %".
  bool get conta => !antigo && !desatualizado;
}

/// As ofertas de uma escala, primeiro as que contam.
class SecaoComparacao {
  const SecaoComparacao(this.escala, this.ofertas);

  final Escala escala;
  final List<Oferta> ofertas;

  /// A primeira que conta, só se houver pelo menos 2 que contam.
  Oferta? get maisBarata {
    final contam = ofertas.where((o) => o.conta).toList();
    return contam.length >= 2 ? contam.first : null;
  }

  /// "+N %" em relação à mais barata; null quando não se aplica.
  int? percentagemAcima(Oferta o) {
    final barata = maisBarata;
    if (barata == null ||
        !o.conta ||
        identical(o, barata) ||
        barata.precoEscalaCent == 0) {
      return null;
    }
    return ((o.precoEscalaCent - barata.precoEscalaCent) /
            barata.precoEscalaCent *
            100)
        .round();
  }
}

/// Ofertas que batem com [pesquisa], em secções por escala (D1 a D4, Q3 A).
/// Com menos de 2 letras devolve `[]`.
List<SecaoComparacao> compararOfertas({
  required String pesquisa,
  required List<Artigo> artigos,
  required List<Loja> lojas,
  required List<RegistoPreco> ultimos,
  required List<ProdutoOnline> online,
  required DateTime hoje,
}) {
  final p = normalizar(pesquisa).trim();
  if (p.length < 2) return [];
  final palavras = p.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);

  bool bate(String texto) {
    final alvo = normalizar(texto);
    return palavras.every(alvo.contains);
  }

  final artigosPorId = {for (final a in artigos) a.id: a};
  final lojasPorId = {for (final l in lojas) l.id: l};
  final lojasPorSlug = {for (final l in lojas) l.slug: l};
  // Dias de calendário: com DateTime local, a hora de verão tira horas à
  // diferença e o inDays perdia um dia na passagem (bug do B2).
  final diaHoje = DateTime.utc(hoje.year, hoje.month, hoje.day);
  final ofertas = <Oferta>[];

  for (final r in ultimos) {
    final artigo = artigosPorId[r.artigoId];
    if (artigo == null || !artigo.ativo) continue;
    final loja = lojasPorId[r.lojaId];
    if (loja == null || loja.arquivada) continue;
    if (!bate(artigo.nome)) continue;

    var precoEscala = r.precoCent;
    late final Escala escala;
    if (artigo.unidade == Unidade.kg) {
      escala = Escala.kg;
    } else if (medidaDoRegisto(r, artigo.embalagens, artigo.nome)
        case final m?) {
      escala = m.medida.tipo == TipoMedida.g ? Escala.kg : Escala.litro;
      precoEscala = precoPorMilCent(r.precoCent, m.medida);
    } else {
      escala = Escala.unidade;
    }
    final dia = DateTime.utc(r.data.year, r.data.month, r.data.day);
    ofertas.add(
      Oferta(
        nome: artigo.nome,
        lojaNome: loja.nome,
        artigo: artigo,
        precoCent: r.precoCent,
        escala: escala,
        precoEscalaCent: precoEscala,
        data: r.data,
        online: false,
        antigo: diaHoje.difference(dia).inDays > 183,
        desatualizado: false,
      ),
    );
  }

  for (final prod in online) {
    final marca = prod.marca;
    if (!bate(marca == null ? prod.nome : '${prod.nome} $marca')) continue;

    var precoEscala = prod.precoCent;
    late final Escala escala;
    if (prod.porKg) {
      escala = Escala.kg;
    } else if (medidaDeTexto(prod.medida ?? '') case final m?) {
      escala = m.tipo == TipoMedida.g ? Escala.kg : Escala.litro;
      precoEscala = precoPorMilCent(prod.precoCent, m);
    } else {
      escala = Escala.unidade;
    }
    ofertas.add(
      Oferta(
        nome: marca == null ? prod.nome : '${prod.nome} · $marca',
        lojaNome: lojasPorSlug[prod.cadeia]?.nome ?? prod.cadeia,
        precoCent: prod.precoCent,
        escala: escala,
        precoEscalaCent: precoEscala,
        data: prod.obtidoEm.toLocal(),
        online: true,
        antigo: false,
        desatualizado: prod.desatualizado,
        promocao: prod.promocao,
        precoAntesCent: prod.precoAntesCent,
      ),
    );
  }

  int compararPreco(Oferta a, Oferta b) {
    final porPreco = a.precoEscalaCent.compareTo(b.precoEscalaCent);
    return porPreco != 0
        ? porPreco
        : normalizar(a.nome).compareTo(normalizar(b.nome));
  }

  final secoes = <SecaoComparacao>[];
  for (final escala in Escala.values) {
    final daEscala = ofertas.where((o) => o.escala == escala).toList();
    if (daEscala.isEmpty) continue;
    final contam = daEscala.where((o) => o.conta).toList()..sort(compararPreco);
    final outras = daEscala.where((o) => !o.conta).toList()
      ..sort(compararPreco);
    secoes.add(SecaoComparacao(escala, [...contam, ...outras]));
  }
  return secoes;
}
