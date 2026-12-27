import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/formatos.dart';
import '../../core/medir_texto.dart';
import '../../core/tema.dart';
import '../../domain/estatisticas.dart';

final _mesLongo = DateFormat('MMMM y', 'pt_PT');

const _tabular = [FontFeature.tabularFigures()];

/// Gasto por mês: uma linha por mês, do mais recente para o mais antigo, com o
/// valor à direita e uma barra proporcional ao maior (decisão 0021). Lista em
/// vez do gráfico de barras, por causa da leitura com dislexia. O [mesAtual]
/// distingue-se pela cor, pelo nome a negrito e pelo texto "este mês, até hoje".
class GraficoMeses extends StatefulWidget {
  const GraficoMeses({super.key, required this.meses, this.mesAtual});

  final List<TotalMes> meses;

  /// Dia 1 do mês atual.
  final DateTime? mesAtual;

  @override
  State<GraficoMeses> createState() => _GraficoMesesState();
}

class _GraficoMesesState extends State<GraficoMeses> {
  bool _todos = false;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final cores = CoresCabaz.of(context);
    final maior = widget.meses.fold<int>(
      0,
      (m, t) => t.totalCent > m ? t.totalCent : m,
    );
    final invertidos = widget.meses.reversed.toList();
    final visiveis = _todos ? invertidos : invertidos.take(12).toList();

    final estiloAtual = tema.textTheme.bodyMedium!.copyWith(
      color: cores.realceTexto,
      fontWeight: FontWeight.bold,
    );
    final estiloValor = tema.textTheme.bodyMedium!.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: _tabular,
    );
    // Se um mês não couber ao lado do valor, passam todos para baixo: as
    // linhas ficam iguais.
    final minimo =
        larguraMaior(
          context,
          visiveis.map((m) => _mesLongo.format(m.mes)),
          estiloAtual,
        ) +
        8 +
        larguraMaior(
          context,
          visiveis.map((m) => formatarCent(m.totalCent)),
          estiloValor,
        );

    return LayoutBuilder(
      builder: (context, c) {
        final porBaixo = c.maxWidth < minimo;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final m in visiveis)
              Semantics(
                label:
                    '${_mesLongo.format(m.mes)}'
                    '${m.mes == widget.mesAtual ? ', este mês até hoje' : ''}'
                    ': ${formatarCent(m.totalCent)}',
                excludeSemantics: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      NomeEValores(
                        porBaixo: porBaixo,
                        nome: Text(
                          _mesLongo.format(m.mes),
                          style: m.mes == widget.mesAtual ? estiloAtual : null,
                        ),
                        valores: Text(
                          formatarCent(m.totalCent),
                          style: estiloValor,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        height: 8,
                        alignment: AlignmentDirectional.centerStart,
                        decoration: BoxDecoration(
                          color: cores.pista,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: FractionallySizedBox(
                          widthFactor: maior <= 0 ? 0 : m.totalCent / maior,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: gradienteBarra(
                                m.mes == widget.mesAtual
                                    ? cores.realceBarra
                                    : esquema.secondary,
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ),
                      if (m.mes == widget.mesAtual) ...[
                        const SizedBox(height: 4),
                        Text(
                          'este mês, até hoje',
                          style: tema.textTheme.bodySmall?.copyWith(
                            color: cores.realceTexto,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            if (widget.meses.length > 12)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => setState(() => _todos = !_todos),
                  child: Text(
                    _todos
                        ? 'Ver só os últimos 12'
                        : 'Ver os ${widget.meses.length} meses',
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
