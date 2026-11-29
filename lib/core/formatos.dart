import 'package:intl/intl.dart';

import '../domain/medida.dart';

final _moeda = NumberFormat.currency(locale: 'pt_PT', symbol: '€');
final _euros = NumberFormat.currency(
  locale: 'pt_PT',
  symbol: '€',
  decimalDigits: 0,
);
final _data = DateFormat('d MMM y', 'pt_PT');
final _inteiro = NumberFormat.decimalPattern('pt_PT');
final _kg = NumberFormat('0.000', 'pt_PT');

/// 465226 → "4652,26 €" (pt-PT; o separador de milhares é um espaço fino).
String formatarCent(int cent) => _moeda.format(cent / 100);

/// Arredondado ao euro, para legendas: 12350 → "124 €".
String formatarEuros(int cent) => _euros.format((cent / 100).round());

/// Valor em euros para um campo de texto: 123 → "1,23".
String centParaCampo(int cent) =>
    '${cent ~/ 100},${(cent % 100).toString().padLeft(2, '0')}';

String formatarData(DateTime d) => _data.format(d);

String formatarInteiro(int n) => _inteiro.format(n);

/// Tamanho de uma embalagem: "500 g", "1,5 kg", "330 ml", "1,5 L".
String formatarMedida(Medida m) {
  final (pequena, grande) = m.tipo == TipoMedida.g ? ('g', 'kg') : ('ml', 'L');
  return m.quantidade < 1000
      ? '${m.quantidade} $pequena'
      : '${_inteiro.format(m.quantidade / 1000)} $grande';
}

/// Preço por kg ou por litro: "3,98 €/kg", "0,89 €/L".
String formatarPorMedida(int precoCent, TipoMedida tipo) =>
    '${formatarCent(precoCent)}/${tipo == TipoMedida.g ? 'kg' : 'L'}';

/// 1250 g → "1,250 kg".
String formatarKg(int gramas) => '${_kg.format(gramas / 1000)} kg';
