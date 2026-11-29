import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/tema.dart';
import '../../domain/modelos.dart';
import '../../domain/texto.dart';
import '../../export/texto_lista.dart';

final _hex = RegExp(r'^#[0-9a-fA-F]{6}$');

/// Cor guardada na loja (`#rrggbb`, como grava o diálogo das lojas); null se
/// não tem cor ou o valor é inválido.
Color? corDeHex(String? hex) => hex != null && _hex.hasMatch(hex)
    ? Color(0xFF000000 | int.parse(hex.substring(1), radix: 16))
    : null;

/// Cor da loja, regra única da app: a guardada; sem ela, a da cadeia pelo
/// nome (Lidl, Mercadona, Pingo Doce, Intermarché); senão `primary`.
Color corDaLoja(Loja loja, ColorScheme esquema) =>
    corDeHex(loja.cor) ??
    _corPeloNome(loja.cadeia ?? loja.nome) ??
    _corPeloNome(loja.nome) ??
    esquema.primary;

Color? _corPeloNome(String nome) {
  final n = normalizar(nome);
  if (n.contains('lidl')) return Cores.lojaLidl;
  if (n.contains('mercadona')) return Cores.lojaMercadona;
  if (n.contains('pingo doce')) return Cores.lojaPingoDoce;
  if (n.contains('intermarch')) return Cores.lojaIntermarche;
  return null;
}

/// Texto sobre uma cor de loja: branco ou o texto escuro do tema, o que
/// tiver mais contraste (≥ 3:1 com as cores das cadeias; é para letra
/// grande, como as iniciais do logótipo).
Color textoSobre(Color fundo) {
  double contraste(Color a, Color b) {
    final (la, lb) = (a.computeLuminance(), b.computeLuminance());
    return (max(la, lb) + 0.05) / (min(la, lb) + 0.05);
  }

  const branco = Color(0xFFFFFFFF);
  return contraste(branco, fundo) >= contraste(Cores.texto, fundo)
      ? branco
      : Cores.texto;
}

/// Iniciais para o logótipo da loja: "Pingo Doce" → "PD", "E.Leclerc" →
/// "EL", "Lidl" → "Li".
String iniciaisLoja(String nome) {
  final palavras = [
    for (final p in nome.split(RegExp(r'[^\p{L}\p{N}]+', unicode: true)))
      if (p.isNotEmpty) p,
  ];
  if (palavras.isEmpty) return '?';
  if (palavras.length == 1) {
    final p = palavras.single;
    return p.length == 1 ? p.toUpperCase() : p[0].toUpperCase() + p[1];
  }
  return (palavras[0][0] + palavras[1][0]).toUpperCase();
}

/// Quadrado de uma categoria: [fundo] atrás do [emoji] e [realce] nas
/// barras e faixas (≥ 3:1 contra o cartão, nos dois temas).
typedef CoresCategoria = ({Color fundo, Color realce, String emoji});

/// Palavras-chave no nome normalizado → cor (claro, escuro). A ordem conta,
/// como no [emojiCategoria]: "mercearia vegetariana" é vegetariano.
const _coresCategoria = [
  (['vegetarian', 'vegan'], (Cores.verde, Cores.verdeEscuro)),
  (
    ['fruta', 'legum', 'verdura', 'horta'],
    (Cores.categoriaVerde, Cores.verdeEscuro),
  ),
  (['padaria', 'pastelaria', 'pao'], (Cores.ambar, Cores.ambarEscuro)),
  (
    ['carne', 'charcut', 'talho'],
    (Cores.categoriaVermelho, Cores.vermelhoEscuro),
  ),
  (
    ['latic', 'lactic', 'ovos', 'leite', 'queijo'],
    (Cores.azul, Cores.azulEscuroTema),
  ),
];

CoresCategoria coresCategoria(String? nome, Brightness brilho) {
  final escuro = brilho == Brightness.dark;
  final n = normalizar(nome ?? '');
  for (final (chaves, (claro, noEscuro)) in _coresCategoria) {
    if (chaves.any(n.contains)) {
      final realce = escuro ? noEscuro : claro;
      return (
        fundo: escuro ? realce.withValues(alpha: 0.2) : _fundoClaro(claro),
        realce: realce,
        emoji: emojiCategoria(nome ?? ''),
      );
    }
  }
  final realce = escuro ? Cores.textoSecundarioEscuro : Cores.textoSecundario;
  return (
    fundo: escuro ? realce.withValues(alpha: 0.2) : Cores.categoriaNeutroFundo,
    realce: realce,
    emoji: nome == null ? '🛍️' : emojiCategoria(nome),
  );
}

Color _fundoClaro(Color realce) => switch (realce) {
  Cores.ambar => Cores.categoriaAmbarFundo,
  Cores.categoriaVermelho => Cores.categoriaVermelhoFundo,
  Cores.azul => Cores.azulSuave,
  _ => Cores.categoriaVerdeFundo,
};
