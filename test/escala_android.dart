import 'package:flutter/painting.dart';

/// Escala da letra como a do Android 14 ou mais recente: a letra pequena
/// cresce quase por inteiro e a grande quase nada (100 fica em 100). Tem os
/// valores das tabelas do Android para 115 %, 130 % e 200 %; as escalas no
/// meio são interpoladas.
class EscalaAndroid extends TextScaler {
  const EscalaAndroid(this.escala) : assert(escala >= 1 && escala <= 2);

  final double escala;

  static const _tamanhos = [8.0, 10.0, 12.0, 14.0, 18.0, 20.0, 24.0, 30.0, 100];
  static const _tabelas = [
    (1.0, _tamanhos),
    (1.15, [9.2, 11.5, 13.8, 16.4, 19.8, 21.8, 25.2, 30.0, 100]),
    (1.3, [10.4, 13.0, 15.6, 18.8, 21.6, 23.6, 26.4, 30.0, 100]),
    (2.0, [16.0, 20.0, 24.0, 26.0, 30.0, 34.0, 36.0, 38.0, 100]),
  ];

  static double _entre(double x, num x0, num x1, num y0, num y1) =>
      y0 + (y1 - y0) * (x - x0) / (x1 - x0);

  static double _daTabela(List<num> valores, double tamanho) {
    if (tamanho <= _tamanhos.first) {
      return tamanho * valores.first / _tamanhos.first;
    }
    if (tamanho >= _tamanhos.last) return tamanho;
    final i = _tamanhos.indexWhere((t) => t >= tamanho);
    return _entre(
      tamanho,
      _tamanhos[i - 1],
      _tamanhos[i],
      valores[i - 1],
      valores[i],
    );
  }

  @override
  double scale(double fontSize) {
    final i = _tabelas.indexWhere((t) => t.$1 >= escala);
    final (e1, v1) = _tabelas[i];
    if (i == 0) return fontSize;
    final (e0, v0) = _tabelas[i - 1];
    return _entre(
      escala,
      e0,
      e1,
      _daTabela(v0, fontSize),
      _daTabela(v1, fontSize),
    );
  }

  @override
  double get textScaleFactor => escala;

  @override
  bool operator ==(Object other) =>
      other is EscalaAndroid && other.escala == escala;

  @override
  int get hashCode => escala.hashCode;
}
