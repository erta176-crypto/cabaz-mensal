import 'package:cabaz_mensal/core/formatos.dart';
import 'package:cabaz_mensal/core/valor_destaque.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final cent in [0, 5, 12345, 123456789, -12345]) {
    testWidgets('$cent: euros grandes, cêntimos a metade e um só nó', (
      t,
    ) async {
      final semantica = t.ensureSemantics();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValorDestaque(
              cent: cent,
              estilo: const TextStyle(fontSize: 32),
            ),
          ),
        ),
      );
      final textos = t.widgetList<Text>(find.byType(Text)).toList();
      expect(textos.map((x) => x.data).join(), formatarCent(cent));
      expect(textos.first.style!.fontSize, 32);
      expect(textos.last.data, startsWith(','));
      expect(textos.last.style!.fontSize, 16);
      for (final x in textos) {
        expect(x.style!.fontFeatures, const [FontFeature.tabularFigures()]);
      }
      expect(find.bySemanticsLabel(formatarCent(cent)), findsOneWidget);
      semantica.dispose();
    });
  }

  testWidgets('sem largura, os cêntimos passam para baixo', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 130,
            child: ValorDestaque(cent: 12345, estilo: TextStyle(fontSize: 40)),
          ),
        ),
      ),
    );
    final textos = find.byType(Text);
    expect(
      t.getTopLeft(textos.last).dy,
      greaterThanOrEqualTo(t.getBottomLeft(textos.first).dy),
    );
    expect(t.takeException(), isNull);
  });
}
