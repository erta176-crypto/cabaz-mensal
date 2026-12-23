import 'dart:math';

import 'package:flutter/material.dart';

/// Forma da barra inferior: cantos de cima redondos e um entalhe à volta do
/// "+" feito só com arcos tangentes, sem bicos (decisão 0029).
class EntalheBarra extends NotchedShape {
  const EntalheBarra({required this.canto, this.ombro = 12});

  /// Raio dos cantos de cima da barra.
  final double canto;

  /// Raio da curva entre o topo da barra e o entalhe.
  final double ombro;

  @override
  Path getOuterPath(Rect host, Rect? guest) {
    final topo = host.top;
    final caminho = Path()
      ..moveTo(host.left, host.bottom)
      ..lineTo(host.left, topo + canto)
      ..arcToPoint(
        Offset(host.left + canto, topo),
        radius: Radius.circular(canto),
      );
    if (guest != null && host.overlaps(guest)) {
      // O arco do ombro toca no topo da barra e no círculo do entalhe: a
      // distância entre os dois centros é a soma dos raios.
      final raio = guest.width / 2;
      final centro = Offset(guest.center.dx, guest.center.dy - topo);
      final soma = raio + ombro;
      final altura = ombro - centro.dy;
      if (soma > altura.abs()) {
        final afastamento = sqrt(soma * soma - altura * altura);
        final x = afastamento * raio / soma;
        final y = topo + centro.dy + altura * raio / soma;
        caminho
          ..lineTo(centro.dx - afastamento, topo)
          ..arcToPoint(Offset(centro.dx - x, y), radius: Radius.circular(ombro))
          ..arcToPoint(
            Offset(centro.dx + x, y),
            radius: Radius.circular(raio),
            clockwise: false,
          )
          ..arcToPoint(
            Offset(centro.dx + afastamento, topo),
            radius: Radius.circular(ombro),
          );
      }
    }
    return caminho
      ..lineTo(host.right - canto, topo)
      ..arcToPoint(
        Offset(host.right, topo + canto),
        radius: Radius.circular(canto),
      )
      ..lineTo(host.right, host.bottom)
      ..close();
  }
}
