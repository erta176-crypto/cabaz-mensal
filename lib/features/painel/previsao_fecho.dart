import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/formatos.dart';
import '../../core/tema.dart';
import '../../data/providers.dart';
import '../../domain/orcamento.dart';
import 'previsao_logica.dart';

final _nomeMes = DateFormat('MMMM', 'pt_PT');
final _mesAbrev = DateFormat('MMM', 'pt_PT');

/// Cartão "Previsão para o fim do mês" do Painel (só com "Este mês" e todas
/// as lojas). Sem dados, sem base ou com erro não ocupa espaço.
class PrevisaoFechoCartao extends ConsumerWidget {
  const PrevisaoFechoCartao({super.key, required this.hoje});

  final DateTime hoje;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compras = ref.watch(
      comprasPrevisaoProvider.select(
        (c) => c.when(
          skipLoadingOnReload: true,
          data: (l) => l,
          loading: () => null,
          error: (_, _) => null,
        ),
      ),
    );
    if (compras == null) return const SizedBox.shrink();
    final p = calcularPrevisao(compras, hoje);
    if (p == null) return const SizedBox.shrink();

    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final cores = CoresCabaz.of(context);
    final mes = DateTime(hoje.year, hoje.month);
    final orcamentos =
        ref.watch(orcamentosProvider).value ?? const <Orcamento>[];
    final total = [
      for (final o in orcamentos)
        if (o.mes == mes && o.categoriaId == null) o.valorCent,
    ].firstOrNull;

    final nomeMes = _nomeMes.format(hoje);
    final intervaloDeMeses =
        '${_mesAbrev.format(p.primeiroMes)}–${_mesAbrev.format(p.ultimoMes)}';
    final temIntervalo = p.minCent != p.maxCent;
    final linha2 = temIntervalo
        ? 'Normalmente entre ${formatarCent(p.minCent)} e '
              '${formatarCent(p.maxCent)} · com base em ${p.nMeses} meses '
              '($intervaloDeMeses)'
        : 'Com base em ${p.nMeses} meses ($intervaloDeMeses)';

    String emEuros(int cent) =>
        formatarCent(cent).replaceAll(RegExp(r'\s*€'), ' euros');

    var rotulo =
        'Previsão para o fim de $nomeMes, cerca de ${emEuros(p.previsaoCent)}';
    if (temIntervalo) {
      rotulo +=
          ', normalmente entre ${emEuros(p.minCent)} e ${emEuros(p.maxCent)}';
    }
    rotulo += ', com base em ${p.nMeses} meses.';

    String? textoEstado;
    IconData? iconeEstado;
    Color? corEstado;
    if (total != null) {
      final estado = estadoPrevisao(p, total);
      final diferenca = p.previsaoCent - total;
      final (texto, icone, cor, frase) = switch (estado) {
        EstadoPrevisao.dentro => (
          'Deve ficar dentro do orçamento',
          Icons.check_circle_outline,
          cores.ok,
          ' Deve ficar dentro do orçamento.',
        ),
        EstadoPrevisao.podePassar => (
          'Pode passar o orçamento',
          Icons.warning_amber,
          esquema.tertiary,
          ' Pode passar o orçamento.',
        ),
        EstadoPrevisao.devePassar => (
          'Deve passar o orçamento em ≈\u00A0${formatarCent(diferenca)}',
          Icons.error_outline,
          esquema.error,
          ' Deve passar o orçamento em cerca de ${emEuros(diferenca)}.',
        ),
      };
      textoEstado = texto;
      iconeEstado = icone;
      corEstado = cor;
      rotulo += frase;
    }

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: rotulo,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: 'Previsão para o fim de $nomeMes: ',
                    children: [
                      TextSpan(
                        text: '≈\u00A0${formatarCent(p.previsaoCent)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  style: tema.textTheme.bodyLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  linha2,
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: esquema.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (textoEstado != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(iconeEstado, size: 18, color: corEstado),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          textoEstado,
                          style: tema.textTheme.bodyMedium?.copyWith(
                            color: corEstado,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
