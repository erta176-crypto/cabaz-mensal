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

/// "262,50 €" → "262,50 euros", para o leitor de ecrã.
String emEuros(int cent) =>
    formatarCent(cent).replaceAll(RegExp(r'\s*€'), ' euros');

/// Previsão do mês de [hoje]; null sem dados, sem base, sem rede ou com erro.
PrevisaoFecho? lerPrevisao(WidgetRef ref, DateTime hoje) {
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
  return compras == null ? null : calcularPrevisao(compras, hoje);
}

/// Como mostrar a previsão face ao orçamento; [frase] é para o leitor de ecrã.
typedef AspetoPrevisao = ({
  String texto,
  IconData icone,
  Color cor,
  String frase,
});

AspetoPrevisao aspetoPrevisao(
  BuildContext context,
  PrevisaoFecho p,
  int totalCent,
) {
  final esquema = Theme.of(context).colorScheme;
  final diferenca = p.previsaoCent - totalCent;
  return switch (estadoPrevisao(p, totalCent)) {
    EstadoPrevisao.dentro => (
      texto: 'Deve ficar dentro do orçamento',
      icone: Icons.check_circle_outline,
      cor: CoresCabaz.of(context).ok,
      frase: ' Deve ficar dentro do orçamento.',
    ),
    EstadoPrevisao.podePassar => (
      texto: 'Pode passar o orçamento',
      icone: Icons.warning_amber,
      cor: esquema.tertiary,
      frase: ' Pode passar o orçamento.',
    ),
    EstadoPrevisao.devePassar => (
      texto: 'Deve passar o orçamento em ≈\u00A0${formatarCent(diferenca)}',
      icone: Icons.error_outline,
      cor: esquema.error,
      frase: ' Deve passar o orçamento em cerca de ${emEuros(diferenca)}.',
    ),
  };
}

/// Ícone e texto do estado da previsão (cartão e folha do orçamento).
class LinhaEstadoPrevisao extends StatelessWidget {
  const LinhaEstadoPrevisao({super.key, required this.aspeto});

  final AspetoPrevisao aspeto;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(aspeto.icone, size: 18, color: aspeto.cor),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          aspeto.texto,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: aspeto.cor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    ],
  );
}

/// Cartão "Previsão para o fim do mês" do Painel (só com "Este mês" e todas
/// as lojas). Sem dados, sem base ou com erro não ocupa espaço.
class PrevisaoFechoCartao extends ConsumerWidget {
  const PrevisaoFechoCartao({super.key, required this.hoje});

  final DateTime hoje;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = lerPrevisao(ref, hoje);
    if (p == null) return const SizedBox.shrink();

    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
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

    var rotulo =
        'Previsão para o fim de $nomeMes, cerca de ${emEuros(p.previsaoCent)}';
    if (temIntervalo) {
      rotulo +=
          ', normalmente entre ${emEuros(p.minCent)} e ${emEuros(p.maxCent)}';
    }
    rotulo += ', com base em ${p.nMeses} meses.';

    final aspeto = total == null ? null : aspetoPrevisao(context, p, total);
    rotulo += aspeto?.frase ?? '';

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
                if (aspeto != null) ...[
                  const SizedBox(height: 8),
                  LinhaEstadoPrevisao(aspeto: aspeto),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
