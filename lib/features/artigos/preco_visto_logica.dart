/// Lógica pura da folha "Preço visto na loja" (Fase 28).
///
/// Sem Flutter: só regras sobre os modelos do domínio.
library;

import '../../domain/dinheiro.dart';
import '../../domain/ean.dart';
import '../../domain/modelos.dart';

/// Resultado de procurar um artigo pelos códigos lidos de uma fotografia (D4).
sealed class ResultadoCodigo {}

/// Nenhum código válido na fotografia.
final class SemCodigo extends ResultadoCodigo {}

/// O código é de um artigo ativo.
final class ArtigoAchado extends ResultadoCodigo {
  ArtigoAchado(this.artigo);
  final Artigo artigo;
}

/// O código é de um artigo desativado.
final class ArtigoDesativado extends ResultadoCodigo {
  ArtigoDesativado(this.artigo);
  final Artigo artigo;
}

/// O código ainda não está em nenhum artigo.
final class CodigoNovo extends ResultadoCodigo {
  CodigoNovo(this.ean);
  final String ean;
}

/// Usa o primeiro código válido (ver `normalizarEan`) e procura o artigo
/// ativo; se só houver um desativado, devolve-o; senão é um código novo.
ResultadoCodigo artigoPeloCodigo(List<String> lidos, List<Artigo> artigos) {
  String? ean;
  for (final lido in lidos) {
    final normalizado = normalizarEan(lido);
    if (normalizado != null) {
      ean = normalizado;
      break;
    }
  }
  if (ean == null) return SemCodigo();
  for (final artigo in artigos) {
    if (artigo.ativo && artigo.ean == ean) return ArtigoAchado(artigo);
  }
  for (final artigo in artigos) {
    if (!artigo.ativo && artigo.ean == ean) return ArtigoDesativado(artigo);
  }
  return CodigoNovo(ean);
}

/// Último registo da loja na lista (já ordenada por data e `criado_em`).
RegistoPreco? ultimoNaLoja(List<RegistoPreco> registos, String lojaId) {
  for (final registo in registos.reversed) {
    if (registo.lojaId == lojaId) return registo;
  }
  return null;
}

/// Texto do último registo da loja que tenha texto não vazio (D3).
String? textoDaEmbalagem(List<RegistoPreco> registos, String lojaId) {
  for (final registo in registos.reversed) {
    if (registo.lojaId != lojaId) continue;
    final texto = registo.texto;
    if (texto != null && texto.isNotEmpty) return texto;
  }
  return null;
}

const _duasHoras = Duration(hours: 2);
const _separador = '|';

/// Valor a guardar em `estado` com a última loja desta folha (D5).
String valorLojaGuardada(String lojaId, DateTime agora) =>
    '$lojaId$_separador${agora.toUtc().toIso8601String()}';

/// Loja guardada há menos de 2 h; null se não houver, já passou o tempo ou o
/// valor está estragado.
String? lojaGuardada(String? valor, DateTime agora) {
  if (valor == null) return null;
  final partes = valor.split(_separador);
  if (partes.length != 2) return null;
  final quando = DateTime.tryParse(partes[1]);
  if (quando == null) return null;
  if (agora.difference(quando) >= _duasHoras) return null;
  return partes[0];
}

/// Preço escrito no campo em cêntimos, ou null se inválido ou não positivo (D6).
int? precoDoCampo(String texto) {
  final cent = centDeTexto(texto);
  if (cent == null || cent <= 0) return null;
  return cent;
}
