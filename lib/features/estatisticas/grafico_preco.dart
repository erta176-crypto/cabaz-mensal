import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/formatos.dart';
import '../../domain/medida.dart';
import '../../domain/modelos.dart';
import 'cores.dart';

/// Evolução do preço de um artigo: uma linha por loja.
class GraficoPreco extends StatelessWidget {
  const GraficoPreco({
    super.key,
    required this.registos,
    required this.lojas,
    this.medidas,
  });

  /// Registos de um artigo, por data crescente.
  final List<RegistoPreco> registos;
  final List<Loja> lojas;

  /// Tamanho de cada registo (pelo id), todos da mesma medida: o gráfico passa
  /// a preço por kg ou por litro. null: o preço de cada registo.
  final Map<String, Medida>? medidas;

  @override
  Widget build(BuildContext context) {
    if (registos.length < 2) {
      return const Text('Ainda não há registos suficientes para o gráfico.');
    }
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final porId = {for (final l in lojas) l.id: l};
    final porLoja = <String, List<RegistoPreco>>{};
    for (final r in registos) {
      (porLoja[r.lojaId] ??= []).add(r);
    }
    final ids = porLoja.keys.toList();
    String nome(String id) => porId[id]?.nome ?? 'Loja';
    Color cor(String id) {
      final l = porId[id];
      return l == null ? esquema.primary : corDaLoja(l, esquema);
    }

    final tipo = medidas?[registos.first.id]!.tipo;
    int valor(RegistoPreco r) => medidas == null
        ? r.precoCent
        : precoPorMilCent(r.precoCent, medidas![r.id]!);
    String escrito(RegistoPreco r) => tipo == null
        ? formatarCent(r.precoCent)
        : formatarPorMedida(valor(r), tipo);
    // Na dica: o preço (por kg ou litro) e, por baixo, o que se pagou.
    String dica(RegistoPreco r) => [
      '${nome(r.lojaId)}\n${formatarData(r.data)}: ${escrito(r)}',
      if (medidas case final m?)
        '${formatarCent(r.precoCent)} · ${formatarMedida(m[r.id]!)}',
    ].join('\n');

    final inicio = registos.first.data;
    double x(RegistoPreco r) =>
        DateTime.utc(r.data.year, r.data.month, r.data.day)
            .difference(DateTime.utc(inicio.year, inicio.month, inicio.day))
            .inDays
            .toDouble();
    final precos = registos.map(valor);
    final menor = precos.reduce(min);
    final maior = precos.reduce(max);
    final folga = max((maior - menor) * 0.2, 10) / 100;
    final dias = x(registos.last);
    // Margem nas pontas: o último ponto e a linha vertical não ficam na borda.
    final margemX = max(1, dias * 0.08).toDouble();

    final descricao = [
      for (final id in ids)
        '${nome(id)}: ${escrito(porLoja[id]!.last)} '
            'em ${formatarData(porLoja[id]!.last.data)}',
    ].join('; ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: 'Evolução do preço. Último preço: $descricao',
          child: ExcludeSemantics(
            child: SizedBox(
              height: 200,
              child: LineChart(
                LineChartData(
                  minX: -margemX,
                  maxX: dias + margemX,
                  minY: max(0, menor / 100 - folga),
                  maxY: maior / 100 + folga,
                  gridData: const FlGridData(drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    rightTitles: const AxisTitles(),
                    topTitles: const AxisTitles(),
                    bottomTitles: const AxisTitles(),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 64,
                        // Só os rótulos do intervalo, sem o mínimo e o máximo.
                        minIncluded: false,
                        maxIncluded: false,
                        getTitlesWidget: (valor, meta) => SideTitleWidget(
                          meta: meta,
                          child: Text(
                            formatarCent((valor * 100).round()),
                            style: tema.textTheme.bodySmall,
                          ),
                        ),
                      ),
                    ),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      getTooltipColor: (_) => esquema.inverseSurface,
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (pontos) => [
                        for (final p in pontos)
                          LineTooltipItem(
                            dica(porLoja[ids[p.barIndex]]![p.spotIndex]),
                            TextStyle(color: esquema.onInverseSurface),
                          ),
                      ],
                    ),
                  ),
                  lineBarsData: [
                    for (final id in ids)
                      LineChartBarData(
                        spots: [
                          for (final r in porLoja[id]!)
                            FlSpot(x(r), valor(r) / 100),
                        ],
                        color: cor(id),
                        barWidth: 2,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 16,
          runSpacing: 4,
          children: [
            for (final id in ids)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: cor(id),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(child: Text(nome(id))),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
