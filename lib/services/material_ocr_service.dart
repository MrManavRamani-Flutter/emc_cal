import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/material_product.dart';
import '../models/supplier.dart';
import '../utils/material_challan_parser.dart';

/// Cross-platform offline OCR service (100% pure coding + on-device OCR, no AI).
/// - Android / iOS: Google ML Kit TextRecognizer
/// - macOS: Apple Vision (VNRecognizeTextRequest) via MethodChannel
class MaterialOcrService {
  static const MethodChannel _macOsChannel = MethodChannel('emb_cal/ocr');

  static bool get isSupported {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS;
  }

  static Future<String> recognizeTextFromImage(String imagePath) async {
    if (kIsWeb) {
      throw UnsupportedError('Offline OCR is not supported on Web.');
    }

    if (Platform.isAndroid || Platform.isIOS) {
      final inputImage = InputImage.fromFilePath(imagePath);
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final recognized = await recognizer.processImage(inputImage);
        return recognized.text;
      } finally {
        await recognizer.close();
      }
    }

    if (Platform.isMacOS) {
      final result = await _macOsChannel.invokeMethod<String>(
        'recognizeText',
        {'path': imagePath},
      );
      return result ?? '';
    }

    throw UnsupportedError('Offline OCR is supported on Android, iOS, and macOS.');
  }

  static Future<ParsedMaterialChallan> scanAndParse(
    String imagePath, {
    required List<Supplier> suppliers,
    List<MaterialProduct> masterProducts = const [],
  }) async {
    final rawText = await recognizeTextFromImage(imagePath);
    return MaterialChallanParser.parse(
      rawText,
      suppliers: suppliers,
      masterProducts: masterProducts,
    );
  }
}

