import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Paleta azul: cabeçalho em gradiente, fundo e cartões em creme suave, verde/
/// âmbar/vermelho para os níveis (decisão 0011, que substitui a 0008; decisão
/// 0022, que tira o branco puro dos cartões no tema claro).
abstract final class Cores {
  // Claro.
  static const azul = Color(0xFF0B57D0);
  static const azul2 = Color(0xFF1A6CE8);
  static const azulEscuro = Color(0xFF0846AB);
  static const azulClaro = Color(0xFFD3E3FD);
  static const azulSuave = Color(0xFFE8F0FE);
  static const ambar = Color(0xFFA85C00);
  static const ambarClaro = Color(0xFFFEEFC3);
  static const textoAmbar = Color(0xFF6E3900);
  static const vermelho = Color(0xFFC5221F);
  static const vermelhoClaro = Color(0xFFFCE8E6);
  static const textoVermelho = Color(0xFF8C1D18);
  static const verde = Color(0xFF1E7E34);

  /// Creme suave dos cartões e superfícies do tema claro (decisão 0022).
  static const fundo = Color(0xFFFDFBF5);
  static const texto = Color(0xFF1A1C1E);
  static const textoSecundario = Color(0xFF5F6368);
  static const contorno = Color(0xFFDDE3EA);
  static const pista = Color(0xFFE3E8EF);

  // "Herói com cor" (decisão 0016): fundo cinzento-azulado por trás dos
  // cartões brancos, sombra, divisor suave e o verde do anel sobre o azul.
  static const fundoApp = Color(0xFFF2F5FA);
  static const sombra = Color(0xFF101828);
  static const divisorSuave = Color(0xFFEEF1F5);
  static const anelOk = Color(0xFF7CF0A6);
  static const anelPassou = Color(0xFFFFCDC7);

  /// Barra inferior com o "+" ao centro (decisão 0029); no escuro, o azul do
  /// cabeçalho.
  static const barraInferior = Color(0xFF0B3E9C);
  static const barraInferiorEscura = Color(0xFF0B3A8C);

  // Lojas sem cor guardada (pelo nome).
  static const lojaLidl = Color(0xFFF2B705);
  static const lojaMercadona = Color(0xFF12A150);
  static const lojaPingoDoce = Color(0xFFE8641B);
  static const lojaIntermarche = Color(0xFFD6302A);

  // Categorias: fundo do quadrado e realce (barras, faixas).
  static const categoriaVerdeFundo = Color(0xFFE6F4EA);
  static const categoriaVerde = Color(0xFF2E9C4B);
  static const categoriaAmbarFundo = Color(0xFFFDF1E1);
  static const categoriaVermelhoFundo = Color(0xFFFCE8E6);
  static const categoriaVermelho = Color(0xFFD6302A);
  static const categoriaNeutroFundo = Color(0xFFEEF1F5);

  // Escuro.
  static const azulEscuroTema = Color(0xFFA8C7FA);
  static const sobreAzulEscuroTema = Color(0xFF062E6F);
  static const azulClaroEscuro = Color(0xFF1F3A6B);
  static const ambarEscuro = Color(0xFFF6B26B);
  static const vermelhoEscuro = Color(0xFFF2B8B5);
  static const verdeEscuro = Color(0xFF6DD58C);
  static const fundoEscuro = Color(0xFF111418);
  static const cartaoEscuro = Color(0xFF1A1F27);
  static const textoEscuro = Color(0xFFE4E7EC);
  static const textoSecundarioEscuro = Color(0xFFA9B1BD);
  static const contornoEscuro = Color(0xFF2E3642);

  /// Contorno de 1 px dos cartões no escuro (decisão 0024): a sombra não se
  /// vê sobre um fundo quase preto.
  static const contornoCartaoEscuro = Color(0xFF4A5462);

  /// Parte vazia das barras no escuro (decisão 0024); a [contornoEscuro]
  /// fica nos divisores.
  static const pistaEscura = Color(0xFF3A4350);
}

/// Cores que o [ColorScheme] não tem: o gradiente do cabeçalho, o verde de
/// "dentro do limite" e a parte vazia das barras.
@immutable
class CoresCabaz extends ThemeExtension<CoresCabaz> {
  const CoresCabaz({
    required this.gradienteInicio,
    required this.gradienteFim,
    required this.sobreGradiente,
    required this.ok,
    required this.pista,
    required this.fundoFiltro,
    required this.textoFiltro,
    required this.fundo,
    required this.sombraCartao,
    required this.divisorSuave,
    required this.anelOk,
    required this.anelPassou,
    required this.barraInferior,
  });

  /// Raio dos cartões e dos cartões pequenos (KPIs).
  static const raioCartao = 16.0;
  static const raioKpi = 14.0;

  /// Raio dos cantos de cima da barra inferior.
  static const raioBarra = 18.0;

  final Color gradienteInicio;
  final Color gradienteFim;

  /// Texto e ícones sobre o gradiente.
  final Color sobreGradiente;

  /// Dentro do limite, poupança.
  final Color ok;

  /// Parte vazia das barras.
  final Color pista;

  /// Pílulas e pesquisa do cabeçalho: claras nos dois temas, para se verem
  /// contra o gradiente (≥ 3:1).
  final Color fundoFiltro;
  final Color textoFiltro;

  /// Fundo dos ecrãs, por trás dos cartões.
  final Color fundo;

  /// Cor da sombra dos cartões (o `CardTheme` usa-a com elevação 1).
  final Color sombraCartao;

  /// Divisor entre linhas dentro de um cartão.
  final Color divisorSuave;

  /// Progresso do anel e das barras sobre o gradiente (≥ 3:1).
  final Color anelOk;

  /// Anel do orçamento ultrapassado, sobre o gradiente (≥ 3:1).
  final Color anelPassou;

  /// Fundo da barra inferior; por cima, [sobreGradiente].
  final Color barraInferior;

  /// Fundos brancos translúcidos sobre o gradiente (botões, pista do anel).
  Color get brancoSobreAzul16 => sobreGradiente.withValues(alpha: 0.16);
  Color get brancoSobreAzul25 => sobreGradiente.withValues(alpha: 0.25);

  static const claro = CoresCabaz(
    gradienteInicio: Cores.azul,
    gradienteFim: Cores.azul2,
    sobreGradiente: Color(0xFFFFFFFF),
    ok: Cores.verde,
    pista: Cores.pista,
    fundoFiltro: Cores.fundo,
    textoFiltro: Cores.texto,
    fundo: Cores.fundoApp,
    sombraCartao: Cores.sombra,
    divisorSuave: Cores.divisorSuave,
    anelOk: Cores.anelOk,
    anelPassou: Cores.anelPassou,
    barraInferior: Cores.barraInferior,
  );

  static const escuro = CoresCabaz(
    gradienteInicio: Color(0xFF0B3A8C),
    gradienteFim: Color(0xFF1250B8),
    sobreGradiente: Color(0xFFFFFFFF),
    ok: Cores.verdeEscuro,
    pista: Cores.pistaEscura,
    fundoFiltro: Cores.textoEscuro,
    textoFiltro: Cores.texto,
    fundo: Cores.fundoEscuro,
    sombraCartao: Color(0xFF000000),
    divisorSuave: Cores.contornoEscuro,
    anelOk: Cores.anelOk,
    anelPassou: Cores.anelPassou,
    barraInferior: Cores.barraInferiorEscura,
  );

  /// As cores do tema atual. Lança se o tema não as tiver (não falhar em
  /// silêncio com cores por omissão).
  static CoresCabaz of(BuildContext context) =>
      Theme.of(context).extension<CoresCabaz>() ??
      (throw StateError('O tema não tem CoresCabaz'));

  @override
  CoresCabaz copyWith({
    Color? gradienteInicio,
    Color? gradienteFim,
    Color? sobreGradiente,
    Color? ok,
    Color? pista,
    Color? fundoFiltro,
    Color? textoFiltro,
    Color? fundo,
    Color? sombraCartao,
    Color? divisorSuave,
    Color? anelOk,
    Color? anelPassou,
    Color? barraInferior,
  }) => CoresCabaz(
    gradienteInicio: gradienteInicio ?? this.gradienteInicio,
    gradienteFim: gradienteFim ?? this.gradienteFim,
    sobreGradiente: sobreGradiente ?? this.sobreGradiente,
    ok: ok ?? this.ok,
    pista: pista ?? this.pista,
    fundoFiltro: fundoFiltro ?? this.fundoFiltro,
    textoFiltro: textoFiltro ?? this.textoFiltro,
    fundo: fundo ?? this.fundo,
    sombraCartao: sombraCartao ?? this.sombraCartao,
    divisorSuave: divisorSuave ?? this.divisorSuave,
    anelOk: anelOk ?? this.anelOk,
    anelPassou: anelPassou ?? this.anelPassou,
    barraInferior: barraInferior ?? this.barraInferior,
  );

  @override
  CoresCabaz lerp(CoresCabaz? other, double t) {
    if (other == null) return this;
    return CoresCabaz(
      gradienteInicio: Color.lerp(gradienteInicio, other.gradienteInicio, t)!,
      gradienteFim: Color.lerp(gradienteFim, other.gradienteFim, t)!,
      sobreGradiente: Color.lerp(sobreGradiente, other.sobreGradiente, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      pista: Color.lerp(pista, other.pista, t)!,
      fundoFiltro: Color.lerp(fundoFiltro, other.fundoFiltro, t)!,
      textoFiltro: Color.lerp(textoFiltro, other.textoFiltro, t)!,
      fundo: Color.lerp(fundo, other.fundo, t)!,
      sombraCartao: Color.lerp(sombraCartao, other.sombraCartao, t)!,
      divisorSuave: Color.lerp(divisorSuave, other.divisorSuave, t)!,
      anelOk: Color.lerp(anelOk, other.anelOk, t)!,
      anelPassou: Color.lerp(anelPassou, other.anelPassou, t)!,
      barraInferior: Color.lerp(barraInferior, other.barraInferior, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CoresCabaz &&
      other.gradienteInicio == gradienteInicio &&
      other.gradienteFim == gradienteFim &&
      other.sobreGradiente == sobreGradiente &&
      other.ok == ok &&
      other.pista == pista &&
      other.fundoFiltro == fundoFiltro &&
      other.textoFiltro == textoFiltro &&
      other.fundo == fundo &&
      other.sombraCartao == sombraCartao &&
      other.divisorSuave == divisorSuave &&
      other.anelOk == anelOk &&
      other.anelPassou == anelPassou &&
      other.barraInferior == barraInferior;

  @override
  int get hashCode => Object.hash(
    gradienteInicio,
    gradienteFim,
    sobreGradiente,
    ok,
    pista,
    fundoFiltro,
    textoFiltro,
    fundo,
    sombraCartao,
    divisorSuave,
    anelOk,
    anelPassou,
    barraInferior,
  );
}

/// Botões sobre o gradiente (☰ e sol/lua): 36 px à vista, fundo branco a
/// 16 %, raio 10, área de toque de 48 px.
ButtonStyle estiloBotaoSobreGradiente(CoresCabaz cores) => IconButton.styleFrom(
  foregroundColor: cores.sobreGradiente,
  backgroundColor: cores.brancoSobreAzul16,
  minimumSize: const Size.square(36),
  fixedSize: const Size.square(36),
  padding: EdgeInsets.zero,
  iconSize: 20,
  tapTargetSize: MaterialTapTargetSize.padded,
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
);

ColorScheme _esquema(Brightness b) {
  if (b == Brightness.light) {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Cores.azul,
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Cores.azulClaro,
      onPrimaryContainer: Cores.azulEscuro,
      secondary: Cores.azul2,
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Cores.azulSuave,
      onSecondaryContainer: Cores.azulEscuro,
      tertiary: Cores.ambar,
      onTertiary: Color(0xFFFFFFFF),
      tertiaryContainer: Cores.ambarClaro,
      onTertiaryContainer: Cores.textoAmbar,
      error: Cores.vermelho,
      onError: Color(0xFFFFFFFF),
      errorContainer: Cores.vermelhoClaro,
      onErrorContainer: Cores.textoVermelho,
      surface: Cores.fundo,
      onSurface: Cores.texto,
      onSurfaceVariant: Cores.textoSecundario,
      surfaceContainerLowest: Cores.fundo,
      surfaceContainerLow: Cores.fundo,
      surfaceContainer: Color(0xFFF6F8FC),
      surfaceContainerHigh: Color(0xFFEEF2F8),
      surfaceContainerHighest: Cores.pista,
      outline: Color(0xFF8A94A3),
      outlineVariant: Cores.contorno,
      inverseSurface: Color(0xFF2E3135),
      onInverseSurface: Color(0xFFF1F3F6),
    );
  }
  return const ColorScheme(
    brightness: Brightness.dark,
    primary: Cores.azulEscuroTema,
    onPrimary: Cores.sobreAzulEscuroTema,
    primaryContainer: Cores.azulClaroEscuro,
    onPrimaryContainer: Cores.azulClaro,
    secondary: Color(0xFF8AB4F8),
    onSecondary: Color(0xFF0B2A5C),
    secondaryContainer: Color(0xFF243A5E),
    onSecondaryContainer: Color(0xFFD6E3F7),
    tertiary: Cores.ambarEscuro,
    onTertiary: Color(0xFF3D2400),
    tertiaryContainer: Color(0xFF4A3216),
    onTertiaryContainer: Color(0xFFFFDDB3),
    error: Cores.vermelhoEscuro,
    onError: Color(0xFF601410),
    errorContainer: Color(0xFF5C1714),
    onErrorContainer: Color(0xFFF9DEDC),
    surface: Cores.fundoEscuro,
    onSurface: Cores.textoEscuro,
    onSurfaceVariant: Cores.textoSecundarioEscuro,
    surfaceContainerLowest: Color(0xFF0C0F13),
    surfaceContainerLow: Cores.cartaoEscuro,
    surfaceContainer: Color(0xFF1E242C),
    surfaceContainerHigh: Color(0xFF252C36),
    surfaceContainerHighest: Cores.contornoEscuro,
    outline: Color(0xFF6F7A89),
    outlineVariant: Cores.contornoEscuro,
    inverseSurface: Cores.textoEscuro,
    onInverseSurface: Cores.texto,
  );
}

/// [fontesGoogle] é false nos testes (sem rede).
ThemeData construirTema(Brightness brilho, {bool fontesGoogle = true}) {
  final esquema = _esquema(brilho);
  final cores = brilho == Brightness.light
      ? CoresCabaz.claro
      : CoresCabaz.escuro;
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: cores.fundo,
  );

  var texto = base.textTheme;
  if (fontesGoogle) {
    texto = texto.apply(fontFamily: GoogleFonts.instrumentSans().fontFamily);
    final titulos = GoogleFonts.bricolageGrotesque().fontFamily;
    TextStyle? t(TextStyle? s) =>
        s?.copyWith(fontFamily: titulos, fontWeight: FontWeight.w600);
    texto = texto.copyWith(
      displayLarge: t(texto.displayLarge),
      displayMedium: t(texto.displayMedium),
      displaySmall: t(texto.displaySmall),
      headlineLarge: t(texto.headlineLarge),
      headlineMedium: t(texto.headlineMedium),
      headlineSmall: t(texto.headlineSmall),
      titleLarge: t(texto.titleLarge),
    );
  }
  texto = texto.apply(
    bodyColor: esquema.onSurface,
    displayColor: esquema.onSurface,
  );

  final superficieCartao = esquema.surfaceContainerLow;

  return base.copyWith(
    textTheme: texto,
    extensions: [cores],
    // Cabeçalho azul: a Pagina pinta o gradiente por cima; os ecrãs que
    // abrem por cima ficam com o azul sólido.
    appBarTheme: AppBarTheme(
      backgroundColor: cores.gradienteInicio,
      foregroundColor: cores.sobreGradiente,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
      titleTextStyle: texto.titleLarge?.copyWith(color: cores.sobreGradiente),
      systemOverlayStyle: SystemUiOverlayStyle.light,
    ),
    // Cartões brancos sem contorno sobre o fundo cinzento: a sombra de
    // elevação 1 marca o limite (decisão 0016). No escuro, têm contorno de
    // 1 px (decisão 0024).
    cardTheme: CardThemeData(
      color: superficieCartao,
      elevation: 1,
      shadowColor: cores.sombraCartao,
      surfaceTintColor: Colors.transparent,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(CoresCabaz.raioCartao),
        side: brilho == Brightness.dark
            ? const BorderSide(color: Cores.contornoCartaoEscuro)
            : BorderSide.none,
      ),
    ),
    dividerTheme: DividerThemeData(color: esquema.outlineVariant, space: 1),
    navigationDrawerTheme: NavigationDrawerThemeData(
      backgroundColor: superficieCartao,
      indicatorColor: esquema.primaryContainer,
      indicatorShape: const StadiumBorder(),
      tileHeight: 52,
      surfaceTintColor: Colors.transparent,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => texto.labelLarge?.copyWith(
          color: s.contains(WidgetState.selected)
              ? esquema.onPrimaryContainer
              : esquema.onSurface,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : null,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? esquema.primary
              : esquema.onSurfaceVariant,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: superficieCartao,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: esquema.outlineVariant),
      ),
      // Rótulo sempre por cima do campo.
      floatingLabelBehavior: FloatingLabelBehavior.always,
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dialogTheme: DialogThemeData(backgroundColor: superficieCartao),
  );
}

/// Gradiente do preenchimento de uma barra: de [cor] até [cor] com 10 % de
/// branco. Mais claro do que isto, a ponta deixava de ter 3:1 contra a pista.
LinearGradient gradienteBarra(Color cor) => LinearGradient(
  colors: [cor, Color.alphaBlend(Colors.white.withValues(alpha: 0.1), cor)],
);
