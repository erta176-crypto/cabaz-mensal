/// Leitura do código de barras da embalagem numa fotografia tirada com a
/// câmara do sistema, com o ML Kit (Fase 28, D4).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart';
import 'package:image_picker/image_picker.dart';

/// Códigos lidos de uma fotografia, ou null se a câmara fechou sem
/// fotografia. Só Android (fotosNoAparelho). Substituído nos testes.
typedef LeitorCodigo = Future<List<String>?> Function();

final leitorCodigoProvider = Provider<LeitorCodigo>(
  (_) => () async {
    final foto = await ImagePicker().pickImage(source: ImageSource.camera);
    if (foto == null) return null;
    final leitor = BarcodeScanner(
      formats: const [
        BarcodeFormat.ean13,
        BarcodeFormat.ean8,
        BarcodeFormat.upca,
      ],
    );
    try {
      final codigos = await leitor.processImage(
        InputImage.fromFilePath(foto.path),
      );
      return [
        for (final c in codigos)
          if (c.rawValue != null) c.rawValue!,
      ];
    } finally {
      await leitor.close();
    }
  },
);
