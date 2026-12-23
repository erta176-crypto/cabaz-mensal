import 'dart:math';

import 'package:cabaz_mensal/core/tema.dart';
import 'package:cabaz_mensal/features/shell/entalhe_barra.dart';
import 'package:cabaz_mensal/features/shell/shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Ordem de leitura da barra: dois destinos, o "+" e os outros dois.
SemanticsSortKey ordemNaBarra(int posicao) =>
    OrdinalSortKey(posicao.toDouble(), name: 'barra');

/// Barra inferior azul com um entalhe ao centro para o [BotaoMais]
/// (decisão 0029). Os nomes só aparecem se os quatro couberem inteiros.
class BarraInferior extends StatelessWidget {
  const BarraInferior({
    super.key,
    required this.selecionado,
    required this.aoEscolher,
  });

  /// Índice em [destinosBarraInferior].
  final int selecionado;
  final ValueChanged<int> aoEscolher;

  /// Espaço livre ao centro, por baixo do "+".
  static const _centro = 72.0;
  static const _alturaPilula = 32.0;
  static const _margem = 8.0;
  static const _alturaMinima = 64.0;

  /// Tamanho do maior nome a negrito, com a letra e o espaço do texto atuais.
  Size _maiorNome(BuildContext context, TextStyle estilo) {
    var largura = 0.0;
    var altura = 0.0;
    for (final d in destinosBarraInferior) {
      final medida = TextPainter(
        text: TextSpan(
          text: d.rotuloCurto,
          style: estilo.copyWith(
            height: MediaQuery.maybeLineHeightScaleFactorOverrideOf(context),
            letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(context),
            wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(context),
          ),
        ),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      largura = max(largura, medida.width);
      altura = max(altura, medida.height);
      medida.dispose();
    }
    return Size(largura, altura);
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresCabaz.of(context);
    final estilo = Theme.of(context).textTheme.labelMedium!
        .copyWith(color: cores.sobreGradiente, fontWeight: FontWeight.w700);
    final nome = _maiorNome(context, estilo);
    final margens = MediaQuery.paddingOf(context);
    return LayoutBuilder(
      builder: (context, c) {
        final porDestino =
            (c.maxWidth - margens.horizontal - _centro) /
            destinosBarraInferior.length;
        final comNomes = nome.width <= porDestino;
        Widget destino(int i) => Expanded(
          child: _DestinoBarra(
            destino: destinosBarraInferior[i],
            // O "+" fica com a posição do meio.
            ordem: i < 2 ? i : i + 1,
            ativo: i == selecionado,
            estilo: comNomes ? estilo : null,
            aoTocar: () => aoEscolher(i),
          ),
        );
        return BottomAppBar(
          color: cores.barraInferior,
          shape: const EntalheBarra(canto: CoresCabaz.raioBarra),
          notchMargin: 6,
          elevation: 0,
          padding: EdgeInsets.zero,
          height: max(
            _alturaMinima,
            _alturaPilula + 2 * _margem + (comNomes ? nome.height : 0),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              destino(0),
              destino(1),
              const SizedBox(width: _centro),
              destino(2),
              destino(3),
            ],
          ),
        );
      },
    );
  }
}

/// Destino da barra. O ativo distingue-se pela forma (pílula e ícone
/// preenchido), não só pela cor.
class _DestinoBarra extends StatelessWidget {
  const _DestinoBarra({
    required this.destino,
    required this.ordem,
    required this.ativo,
    required this.estilo,
    required this.aoTocar,
  });

  final Destino destino;
  final int ordem;
  final bool ativo;

  /// Null: os nomes não cabem e só aparece o ícone, maior.
  final TextStyle? estilo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cores = CoresCabaz.of(context);
    final estilo = this.estilo;
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      selected: ativo,
      label: destino.rotuloCurto,
      onTap: aoTocar,
      sortKey: ordemNaBarra(ordem),
      child: Tooltip(
        message: destino.rotuloCurto,
        child: InkResponse(
          onTap: aoTocar,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 56,
                height: BarraInferior._alturaPilula,
                decoration: ShapeDecoration(
                  color: ativo ? cores.brancoSobreAzul25 : null,
                  shape: const StadiumBorder(),
                ),
                child: Icon(
                  ativo ? destino.iconeSelecionado : destino.icone,
                  size: estilo == null ? 28 : 24,
                  color: cores.sobreGradiente,
                ),
              ),
              if (estilo != null)
                Text(
                  destino.rotuloCurto,
                  style: ativo
                      ? estilo
                      : estilo.copyWith(fontWeight: FontWeight.w500),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "+" ao centro da barra: abre os atalhos de talões e de preços.
class BotaoMais extends StatelessWidget {
  const BotaoMais({super.key, required this.aoTocar});

  final VoidCallback aoTocar;

  static const tamanho = 56.0;

  /// Espaço a reservar por cima da barra: a metade do "+" que sobressai e
  /// 8 px de intervalo.
  static const folga = tamanho / 2 + 8;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Semantics(
      sortKey: ordemNaBarra(2),
      child: SizedBox.square(
        dimension: tamanho,
        child: FloatingActionButton(
          heroTag: null,
          tooltip: 'Adicionar talão ou preço',
          shape: const CircleBorder(),
          backgroundColor: esquema.primary,
          foregroundColor: esquema.onPrimary,
          onPressed: aoTocar,
          child: const Icon(Icons.add),
        ),
      ),
    );
  }
}
