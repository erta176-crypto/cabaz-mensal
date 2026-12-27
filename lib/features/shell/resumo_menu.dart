import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/formatos.dart';
import '../../core/tema.dart';
import '../../core/valor_destaque.dart';
import '../../data/providers.dart';
import '../../domain/estatisticas.dart';
import '../../domain/orcamento.dart';

final _nomeMes = DateFormat('MMMM', 'pt_PT');

/// Gasto do mês no topo do menu lateral, com o orçamento se houver. A
/// carregar, sem dados ou com erro não ocupa espaço.
class ResumoMenu extends ConsumerWidget {
  const ResumoMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dados = ref
        .watch(painelProvider((periodo: Periodo.esteMes, lojaId: null)))
        .value
        ?.dados;
    if (dados == null) return const SizedBox.shrink();

    final hoje = DateTime.now();
    final mes = DateTime(hoje.year, hoje.month);
    final total = compararOrcamento([
      for (final o
          in ref.watch(orcamentosProvider).value ?? const <Orcamento>[])
        if (o.mes == mes) o,
    ], dados).total;

    final cores = CoresCabaz.of(context);
    final texto = Theme.of(context).textTheme;
    final branco = texto.bodyMedium?.copyWith(
      color: cores.sobreGradiente,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final passou = total?.nivel == NivelOrcamento.passou;
    return Padding(
      padding: const EdgeInsets.only(top: 12, right: 8, bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Gasto em ${_nomeMes.format(hoje)}', style: branco),
          ValorDestaque(
            cent: dados.totalCent,
            estilo: texto.headlineMedium?.copyWith(
              color: cores.sobreGradiente,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (total != null) ...[
            Text(
              [
                'de ${formatarCent(total.orcamentoCent)}',
                if (passou) 'passou ${formatarCent(-total.faltaCent)}',
              ].join(' · '),
              style: branco,
            ),
            const SizedBox(height: 8),
            // Os valores já estão em texto.
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: total.orcamentoCent <= 0
                    ? 1
                    : min(total.gastoCent / total.orcamentoCent, 1),
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
                backgroundColor: cores.brancoSobreAzul25,
                color: passou ? cores.anelPassou : cores.anelOk,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
