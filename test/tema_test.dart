import 'package:cabaz_mensal/core/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final (claro, escuro) = la > lb ? (la, lb) : (lb, la);
  return (claro + 0.05) / (escuro + 0.05);
}

void main() {
  for (final brilho in Brightness.values) {
    final tema = construirTema(brilho, fontesGoogle: false);
    final e = tema.colorScheme;
    final c = tema.extension<CoresCabaz>()!;

    group('contraste de texto ≥ 4,5:1 (${brilho.name})', () {
      final pares = {
        'onPrimary/primary': (e.onPrimary, e.primary),
        'onPrimaryContainer/primaryContainer': (
          e.onPrimaryContainer,
          e.primaryContainer,
        ),
        'onSecondary/secondary': (e.onSecondary, e.secondary),
        'onSecondaryContainer/secondaryContainer': (
          e.onSecondaryContainer,
          e.secondaryContainer,
        ),
        'onTertiary/tertiary': (e.onTertiary, e.tertiary),
        'onTertiaryContainer/tertiaryContainer': (
          e.onTertiaryContainer,
          e.tertiaryContainer,
        ),
        'onError/error': (e.onError, e.error),
        'onErrorContainer/errorContainer': (
          e.onErrorContainer,
          e.errorContainer,
        ),
        'onSurface/surface': (e.onSurface, e.surface),
        'onSurface/surfaceContainerLow': (e.onSurface, e.surfaceContainerLow),
        'onSurface/surfaceContainerHighest': (
          e.onSurface,
          e.surfaceContainerHighest,
        ),
        'onSurfaceVariant/surface': (e.onSurfaceVariant, e.surface),
        'onSurfaceVariant/surfaceContainerLow': (
          e.onSurfaceVariant,
          e.surfaceContainerLow,
        ),
        'onSurfaceVariant/surfaceContainerHighest': (
          e.onSurfaceVariant,
          e.surfaceContainerHighest,
        ),
        'onInverseSurface/inverseSurface': (
          e.onInverseSurface,
          e.inverseSurface,
        ),
        'sobreGradiente/gradienteInicio': (c.sobreGradiente, c.gradienteInicio),
        'sobreGradiente/gradienteFim': (c.sobreGradiente, c.gradienteFim),
        'primary/surface': (e.primary, e.surface),
        'primary/surfaceContainerLow': (e.primary, e.surfaceContainerLow),
        'tertiary/surface': (e.tertiary, e.surface),
        'tertiary/surfaceContainerLow': (e.tertiary, e.surfaceContainerLow),
        'error/surface': (e.error, e.surface),
        'error/surfaceContainerLow': (e.error, e.surfaceContainerLow),
        'sobreGradiente/barraInferior': (c.sobreGradiente, c.barraInferior),
        // Pílula do destino ativo, por cima da barra.
        'sobreGradiente/pílula da barra': (
          c.sobreGradiente,
          Color.alphaBlend(c.brancoSobreAzul25, c.barraInferior),
        ),
        'textoFiltro/fundoFiltro': (c.textoFiltro, c.fundoFiltro),
        'ok/surface': (c.ok, e.surface),
        'ok/surfaceContainerLow': (c.ok, e.surfaceContainerLow),
        // Texto fora dos cartões, sobre o fundo dos ecrãs (decisão 0016).
        'onSurface/fundo': (e.onSurface, c.fundo),
        'onSurfaceVariant/fundo': (e.onSurfaceVariant, c.fundo),
        'primary/fundo': (e.primary, c.fundo),
        'tertiary/fundo': (e.tertiary, c.fundo),
        'error/fundo': (e.error, c.fundo),
        'ok/fundo': (c.ok, c.fundo),
        // Coral (decisão 0030).
        'sobreRealce/realce': (c.sobreRealce, c.realce),
        'realceTexto/surface': (c.realceTexto, e.surface),
        'realceTexto/surfaceContainerLow': (
          c.realceTexto,
          e.surfaceContainerLow,
        ),
        'realceTexto/fundo': (c.realceTexto, c.fundo),
      };
      for (final MapEntry(key: nome, value: (texto, fundo)) in pares.entries) {
        test(nome, () {
          expect(_contraste(texto, fundo), greaterThanOrEqualTo(4.5));
        });
      }
    });

    test('pílulas contra o gradiente e ícone ≥ 3:1 (${brilho.name})', () {
      for (final azul in [c.gradienteInicio, c.gradienteFim]) {
        expect(_contraste(c.fundoFiltro, azul), greaterThanOrEqualTo(3));
      }
      expect(
        _contraste(c.gradienteInicio, c.fundoFiltro),
        greaterThanOrEqualTo(3),
      );
    });

    test('anel e progresso sobre o gradiente ≥ 3:1 (${brilho.name})', () {
      for (final azul in [c.gradienteInicio, c.gradienteFim]) {
        expect(_contraste(c.anelOk, azul), greaterThanOrEqualTo(3));
        expect(_contraste(c.anelPassou, azul), greaterThanOrEqualTo(3));
      }
    });

    test('fundo dos ecrãs e cartões distintos (${brilho.name})', () {
      expect(c.fundo, isNot(e.surfaceContainerLow));
      expect(tema.scaffoldBackgroundColor, c.fundo);
      expect(tema.cardTheme.elevation, greaterThan(0));
      final forma = tema.cardTheme.shape! as RoundedRectangleBorder;
      // Claro: sem contorno (decisão 0016). Escuro: contorno de 1 px (0024).
      expect(
        forma.side,
        brilho == Brightness.dark
            ? const BorderSide(color: Color(0xFF5E564D))
            : BorderSide.none,
      );
      expect(forma.borderRadius, BorderRadius.circular(CoresCabaz.raioCartao));
    });

    test('barras sobre a pista ≥ 3:1 (${brilho.name})', () {
      for (final cor in [
        c.ok,
        e.tertiary,
        e.error,
        ...gradienteBarra(e.primary).colors,
        ...gradienteBarra(e.secondary).colors,
        ...gradienteBarra(c.realceBarra).colors,
      ]) {
        expect(_contraste(cor, c.pista), greaterThanOrEqualTo(3));
      }
    });
  }

  group('contraste do modo escuro (decisão 0024)', () {
    final tema = construirTema(Brightness.dark, fontesGoogle: false);
    final e = tema.colorScheme;
    final c = tema.extension<CoresCabaz>()!;

    test('contorno do cartão contra o fundo ≥ 2,4:1', () {
      final forma = tema.cardTheme.shape! as RoundedRectangleBorder;
      expect(_contraste(forma.side.color, c.fundo), greaterThanOrEqualTo(2.4));
    });

    test('pista contra o cartão ≥ 1,6:1', () {
      expect(
        _contraste(c.pista, e.surfaceContainerLow),
        greaterThanOrEqualTo(1.6),
      );
    });
  });

  test('paleta azul do plano (tema claro)', () {
    final tema = construirTema(Brightness.light, fontesGoogle: false);
    final e = tema.colorScheme;
    final c = tema.extension<CoresCabaz>()!;
    expect(e.primary, const Color(0xFF0B57D0));
    expect(e.primaryContainer, const Color(0xFFD3E3FD));
    expect(e.tertiary, const Color(0xFFA85C00));
    expect(e.error, const Color(0xFFC5221F));
    expect(e.surface, const Color(0xFFFDFBF5));
    expect(c.gradienteInicio, const Color(0xFF0B57D0));
    expect(c.gradienteFim, const Color(0xFF1A6CE8));
    expect(c.ok, const Color(0xFF1E7E34));
    expect(c.fundo, const Color(0xFFF9F4EA));
    expect(c.anelOk, const Color(0xFF7CF0A6));
    expect(c.divisorSuave, const Color(0xFFF5F0E7));
    expect(e.surfaceContainerLow, const Color(0xFFFDFBF5));
  });

  test('coral só nos tokens de realce; avisos em âmbar (decisão 0030)', () {
    expect(CoresCabaz.claro.realce, const Color(0xFFCC4B2B));
    expect(CoresCabaz.escuro.realce, const Color(0xFFCC4B2B));
    expect(CoresCabaz.claro.realceTexto, const Color(0xFFB8432A));
    expect(CoresCabaz.escuro.realceTexto, const Color(0xFFFFA27F));
    expect(CoresCabaz.claro.realceBarra, const Color(0xFFCC4B2B));
    expect(CoresCabaz.escuro.realceBarra, const Color(0xFFFFA27F));
    // Cada campo novo conta para a igualdade e passa pelo copyWith.
    const outra = Color(0xFF123456);
    const claro = CoresCabaz.claro;
    for (final mudada in [
      claro.copyWith(realce: outra),
      claro.copyWith(sobreRealce: outra),
      claro.copyWith(realceTexto: outra),
      claro.copyWith(realceBarra: outra),
    ]) {
      expect(mudada, isNot(claro));
    }
    expect(claro.copyWith(), claro);
    expect(claro.copyWith().hashCode, claro.hashCode);
    expect(claro.lerp(CoresCabaz.escuro, 0), claro);
    expect(claro.lerp(CoresCabaz.escuro, 1), CoresCabaz.escuro);
  });

  test('sem branco puro nas superfícies do tema claro', () {
    final tema = construirTema(Brightness.light, fontesGoogle: false);
    final e = tema.colorScheme;
    final c = tema.extension<CoresCabaz>()!;
    for (final cor in [
      e.surface,
      e.surfaceContainerLowest,
      e.surfaceContainerLow,
      c.fundoFiltro,
    ]) {
      expect(cor, isNot(const Color(0xFFFFFFFF)));
    }
  });

  test('barras do sistema: faixa transparente, sem véu, e ícones ao contrário '
      'do que está por trás', () {
    const claro = Brightness.light;
    const escuro = Brightness.dark;
    for (final (tema, sobreAzul, cabecalhoAzul, botoes, estado) in [
      (claro, false, true, escuro, claro),
      (claro, true, true, claro, claro),
      (claro, false, false, escuro, escuro),
      (escuro, false, true, claro, claro),
      (escuro, true, true, claro, claro),
      (escuro, false, false, claro, claro),
    ]) {
      final e = estiloBarrasSistema(
        tema,
        sobreAzul: sobreAzul,
        cabecalhoAzul: cabecalhoAzul,
      );
      expect(e.systemNavigationBarColor, Colors.transparent);
      expect(e.systemNavigationBarContrastEnforced, isFalse);
      expect(e.systemNavigationBarIconBrightness, botoes);
      expect(e.statusBarIconBrightness, estado);
    }
    for (final brilho in Brightness.values) {
      expect(
        construirTema(
          brilho,
          fontesGoogle: false,
        ).appBarTheme.systemOverlayStyle,
        estiloBarrasSistema(brilho),
      );
    }
  });

  testWidgets('CoresCabaz.of nos dois temas', (t) async {
    for (final brilho in Brightness.values) {
      late CoresCabaz lido;
      await t.pumpWidget(
        MaterialApp(
          theme: construirTema(brilho, fontesGoogle: false),
          home: Builder(
            builder: (context) {
              lido = CoresCabaz.of(context);
              return const SizedBox();
            },
          ),
        ),
      );
      // O MaterialApp anima a troca de tema: esperar pelo fim.
      await t.pumpAndSettle();
      expect(
        lido,
        brilho == Brightness.light ? CoresCabaz.claro : CoresCabaz.escuro,
      );
    }
  });

  test('lerp entre claro e escuro devolve as pontas', () {
    expect(CoresCabaz.claro.lerp(CoresCabaz.escuro, 0).ok, CoresCabaz.claro.ok);
    expect(
      CoresCabaz.claro.lerp(CoresCabaz.escuro, 1).ok,
      CoresCabaz.escuro.ok,
    );
  });
}
