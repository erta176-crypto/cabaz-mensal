import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/formatos.dart';
import '../../core/tema.dart';
import '../../domain/estatisticas.dart';

final _mesLongo = DateFormat('MMMM y', 'pt_PT');

const _tabular = [FontFeature.tabularFigures()];

/// Gasto por mês: uma linha por mês, do mais recente para o mais antigo, com o
/// valor à direita e uma barra proporcional ao maior (decisão 0021). Lista em
/// vez do gráfico de barras, por causa da leitura com dislexia.
class GraficoMeses extends StatefulWidget {
  const GraficoMeses({super.key, required this.meses});

  final List<TotalMes> meses;

  @override
  State<GraficoMeses> createState() => _GraficoMesesState();
}

class _GraficoMesesState extends State<GraficoMeses> {
  bool _todos = false;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final pista = CoresCabaz.of(context).pista;
    final maior = widget.meses.fold<int>(
      0,
      (m, t) => t.totalCent > m ? t.totalCent : m,
    );
    final invertidos = widget.meses.reversed.toList();
    final visiveis = _todos ? invertidos : invertidos.take(12).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final m in visiveis)
          Semantics(
            label: '${_mesLongo.format(m.mes)}: ${formatarCent(m.totalCent)}',
            excludeSemantics: true,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: Text(_mesLongo.format(m.mes))),
                      const SizedBox(width: 8),
                      Text(
                        formatarCent(m.totalCent),
                        style: tema.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          fontFeatures: _tabular,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: maior <= 0 ? 0 : m.totalCent / maior,
                      minHeight: 8,
                      color: esquema.secondary,
                      backgroundColor: pista,
                    ),
                  ),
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
  }
}
