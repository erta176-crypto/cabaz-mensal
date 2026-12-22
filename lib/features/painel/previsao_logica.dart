import '../../domain/estatisticas.dart';

/// Estado da previsão face ao orçamento total do mês.
enum EstadoPrevisao { dentro, podePassar, devePassar }

/// Previsão do fecho do mês e intervalo habitual.
class PrevisaoFecho {
  const PrevisaoFecho({
    required this.previsaoCent,
    required this.minCent,
    required this.maxCent,
    required this.nMeses,
    required this.primeiroMes,
    required this.ultimoMes,
  });

  final int previsaoCent;
  final int minCent;
  final int maxCent;
  final int nMeses;
  final DateTime primeiroMes;
  final DateTime ultimoMes;
}

/// Gasto atual do mês de [hoje] (dias até ao dia de hoje) mais a mediana do
/// que faltou nos [nMeses] meses completos anteriores. Menos de 3 → null.
PrevisaoFecho? calcularPrevisao(
  List<CompraResumo> compras,
  DateTime hoje, {
  int nMeses = 6,
}) {
  final ultimoDiaMesAtual = DateTime(hoje.year, hoje.month + 1, 0).day;
  final meses = [
    for (var i = 1; i <= nMeses; i++) DateTime(hoje.year, hoje.month - i),
  ];
  final mesesRef = meses.toSet();
  var gastoAtual = 0;
  final totais = <DateTime, int>{};
  final faltou = <DateTime, int>{};

  for (final c in compras) {
    if (c.esperaTalao) continue;
    final d = c.data;
    if (d.year == hoje.year && d.month == hoje.month) {
      if (d.day <= hoje.day) gastoAtual += c.totalCent;
      continue;
    }
    final mes = DateTime(d.year, d.month);
    if (!mesesRef.contains(mes)) continue;
    totais[mes] = (totais[mes] ?? 0) + c.totalCent;
    if (d.day > hoje.day && d.day <= ultimoDiaMesAtual) {
      faltou[mes] = (faltou[mes] ?? 0) + c.totalCent;
    }
  }

  final usados = [
    for (final m in meses)
      if ((totais[m] ?? 0) > 0) m,
  ];
  if (usados.length < 3) return null;

  final valores = [for (final m in usados) faltou[m] ?? 0]..sort();
  final n = valores.length;
  final mediana = n.isOdd
      ? valores[n ~/ 2]
      : (valores[n ~/ 2 - 1] + valores[n ~/ 2] + 1) ~/ 2;
  final intervalo = n >= 5 ? valores.sublist(1, n - 1) : valores;
  usados.sort();

  return PrevisaoFecho(
    previsaoCent: gastoAtual + mediana,
    minCent: gastoAtual + intervalo.first,
    maxCent: gastoAtual + intervalo.last,
    nMeses: n,
    primeiroMes: usados.first,
    ultimoMes: usados.last,
  );
}

/// Estado da previsão face ao orçamento total do mês.
EstadoPrevisao estadoPrevisao(PrevisaoFecho p, int orcamentoCent) {
  if (p.maxCent <= orcamentoCent) return EstadoPrevisao.dentro;
  if (p.previsaoCent <= orcamentoCent) return EstadoPrevisao.podePassar;
  return EstadoPrevisao.devePassar;
}
