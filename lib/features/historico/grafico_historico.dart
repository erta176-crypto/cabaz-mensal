import 'dart:math';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/formatos.dart';
import '../../core/tema.dart';
import '../estatisticas/cores.dart';

final _mesCurto = DateFormat('MMM', 'pt_PT');
final _mesLongo = DateFormat("MMMM 'de' y", 'pt_PT');

/// Barras dos meses no cabeçalho azul do Histórico: o mês [selecionado] a
/// branco, os outros translúcidos. Tocar numa barra chama [aoTocar].
class MiniGraficoMeses extends StatelessWidget {
  const MiniGraficoMeses({
    super.key,
    required this.meses,
    required this.selecionado,
    required this.aoTocar,
  });

  /// Do mais antigo ao mais recente.
  final List<({DateTime mes, int cent})> meses;
  final DateTime? selecionado;
  final ValueChanged<DateTime> aoTocar;

  static const alturaBarras = 44.0;

  @override
  Widget build(BuildContext context) {
    final cores = CoresCabaz.of(context);
    final tema = Theme.of(context);
    final maximo = meses.map((m) => m.cent).fold(0, max);
    final rotulo = tema.textTheme.labelSmall?.copyWith(
      color: cores.sobreGradiente,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: alturaBarras,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final m in meses)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: m.mes == selecionado,
                    label:
                        '${_mesLongo.format(m.mes)}: ${formatarCent(m.cent)}',
                    excludeSemantics: true,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => aoTocar(m.mes),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          widthFactor: 0.6,
                          // Mínimo de 3 px: um mês sem compras também se vê.
                          heightFactor: maximo <= 0
                              ? 3 / alturaBarras
                              : max(3 / alturaBarras, m.cent / maximo),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: m.mes == selecionado
                                  ? cores.sobreGradiente
                                  : cores.brancoSobreAzul25,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: Row(
            children: [
              Text(_mesCurto.format(meses.first.mes), style: rotulo),
              const Spacer(),
              Text(_mesCurto.format(meses.last.mes), style: rotulo),
            ],
          ),
        ),
      ],
    );
  }
}

/// Quadrado de 34 px na cor da loja com as iniciais (branco ou escuro, o
/// que tiver mais contraste). As iniciais são letra grande (22 px negrito),
/// para a qual chega 3:1: com algumas cores (verde do Mercadona) nem o
/// branco nem o escuro chegam a 4,5:1.
class LogoLoja extends StatelessWidget {
  const LogoLoja({super.key, required this.nome, required this.cor});

  final String nome;
  final Color cor;

  static const tamanho = 34.0;

  @override
  Widget build(BuildContext context) {
    final iniciais = iniciaisLoja(nome);
    // Com letra muito grande só a primeira inicial cabe no quadrado (o nome
    // da loja está ao lado; o logótipo é decorativo).
    final grande = MediaQuery.textScalerOf(context).scale(1) > 1.15;
    return ExcludeSemantics(
      child: Container(
        width: tamanho,
        height: tamanho,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: cor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          grande ? iniciais.characters.first : iniciais,
          maxLines: 1,
          softWrap: false,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: textoSobre(cor),
            fontWeight: FontWeight.bold,
            height: 1,
          ),
        ),
      ),
    );
  }
}
