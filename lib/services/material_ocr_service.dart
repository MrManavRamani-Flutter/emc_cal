import 'dart:convert' show utf8;
import 'dart:io' show Platform, Process;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/material_product.dart';
import '../models/supplier.dart';
import '../utils/material_challan_parser.dart';

/// Cross-platform offline OCR service (100% pure coding + on-device OCR, no AI).
/// - Android / iOS: Google ML Kit TextRecognizer
/// - macOS: Apple Vision (VNRecognizeTextRequest) via MethodChannel
/// - Windows: Built-in Windows 10/11 WinRT OcrEngine via PowerShell
class MaterialOcrService {
  static const MethodChannel _macOsChannel = MethodChannel('emb_cal/ocr');

  static bool get isSupported {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS || Platform.isMacOS || Platform.isWindows;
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

    if (Platform.isWindows) {
      return await _recognizeTextWindows(imagePath);
    }

    throw UnsupportedError('Offline OCR is supported on Android, iOS, macOS, and Windows.');
  }

  static Future<String> _recognizeTextWindows(String imagePath) async {
    final escapedPath = imagePath.replaceAll("'", "''");
    final psScript = '''
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
Add-Type -AssemblyName System.Runtime.WindowsRuntime
\$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { \$_.Name -eq 'AsTask' -and \$_.GetParameters().Count -eq 1 -and \$_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
Function Await(\$WinRtTask, \$ResultType) {
  \$asTask = \$asTaskGeneric.MakeGenericMethod(\$ResultType)
  \$netTask = \$asTask.Invoke(\$null, @(\$WinRtTask))
  \$netTask.Wait(-1) | Out-Null
  \$netTask.Result
}
[Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.BitmapDecoder,Windows.Graphics.Imaging,ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.BitmapTransform,Windows.Graphics.Imaging,ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.BitmapPixelFormat,Windows.Graphics.Imaging,ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.BitmapAlphaMode,Windows.Graphics.Imaging,ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.ExifOrientationMode,Windows.Graphics.Imaging,ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.ColorManagementMode,Windows.Graphics.Imaging,ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.BitmapInterpolationMode,Windows.Graphics.Imaging,ContentType=WindowsRuntime] | Out-Null
[Windows.Graphics.Imaging.BitmapRotation,Windows.Graphics.Imaging,ContentType=WindowsRuntime] | Out-Null
[Windows.Media.Ocr.OcrEngine,Windows.Media.Ocr,ContentType=WindowsRuntime] | Out-Null
[Windows.Globalization.Language,Windows.Globalization,ContentType=WindowsRuntime] | Out-Null

\$file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync('$escapedPath')) ([Windows.Storage.StorageFile])
\$stream = Await (\$file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
\$decoder = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync(\$stream)) ([Windows.Graphics.Imaging.BitmapDecoder])

\$engine = \$null
try {
  \$enLang = [Windows.Globalization.Language]::new('en-US')
  if ([Windows.Media.Ocr.OcrEngine]::IsLanguageSupported(\$enLang)) {
    \$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage(\$enLang)
  }
} catch {}
if (\$null -eq \$engine) {
  \$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
}
if (\$null -eq \$engine) { throw 'Windows OCR language pack not available.' }

\$maxDim = [int][Windows.Media.Ocr.OcrEngine]::MaxImageDimension
\$origW = [int]\$decoder.PixelWidth
\$origH = [int]\$decoder.PixelHeight
\$scale = 1.0
if ([Math]::Min(\$origW, \$origH) -lt 1600) {
  \$scale = 2.0
}
\$scaledW = [uint32][Math]::Min([Math]::Round(\$origW * \$scale), \$maxDim)
\$scaledH = [uint32][Math]::Min([Math]::Round(\$origH * \$scale), \$maxDim)

Function Run-OcrWithRotation(\$rotation) {
  \$transform = [Windows.Graphics.Imaging.BitmapTransform]::new()
  \$transform.ScaledWidth = \$scaledW
  \$transform.ScaledHeight = \$scaledH
  \$transform.InterpolationMode = [Windows.Graphics.Imaging.BitmapInterpolationMode]::Fant
  \$transform.Rotation = \$rotation
  \$bmp = Await (\$decoder.GetSoftwareBitmapAsync(
    [Windows.Graphics.Imaging.BitmapPixelFormat]::Bgra8,
    [Windows.Graphics.Imaging.BitmapAlphaMode]::Premultiplied,
    \$transform,
    [Windows.Graphics.Imaging.ExifOrientationMode]::RespectExifOrientation,
    [Windows.Graphics.Imaging.ColorManagementMode]::DoNotColorManage
  )) ([Windows.Graphics.Imaging.SoftwareBitmap])
  \$ocrResult = Await (\$engine.RecognizeAsync(\$bmp)) ([Windows.Media.Ocr.OcrResult])
  \$lines = \$ocrResult.Lines | ForEach-Object { \$_.Text }
  return [string]::Join("`n", \$lines)
}

Function Score-ChallanText([string]\$txt) {
  if ([string]::IsNullOrWhiteSpace(\$txt)) { return 0 }
  \$lower = \$txt.ToLowerInvariant()
  \$score = 0
  foreach (\$kw in @('challan','invoice','date','qty','rate','amount','amt','product','total','mtr','mm','net wt','m/s')) {
    if (\$lower.Contains(\$kw)) { \$score += 3 }
  }
  \$digitMatches = [regex]::Matches(\$txt, '\\d+(?:\\.\\d+)?').Count
  \$lineCount = (\$txt -split "`n").Count
  return \$score + [Math]::Min(\$digitMatches, 25) + [Math]::Min(\$lineCount, 20)
}

\$bestText = Run-OcrWithRotation ([Windows.Graphics.Imaging.BitmapRotation]::None)
\$bestScore = Score-ChallanText \$bestText

if (\$bestScore -lt 22) {
  foreach (\$rot in @(
    [Windows.Graphics.Imaging.BitmapRotation]::Clockwise90Degrees,
    [Windows.Graphics.Imaging.BitmapRotation]::Clockwise270Degrees,
    [Windows.Graphics.Imaging.BitmapRotation]::Clockwise180Degrees
  )) {
    \$candidate = Run-OcrWithRotation \$rot
    \$candScore = Score-ChallanText \$candidate
    if (\$candScore -gt \$bestScore) {
      \$bestScore = \$candScore
      \$bestText = \$candidate
    }
  }
}

\$bestText
''';

    final res = await Process.run(
      'powershell',
      ['-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-Command', psScript],
      stdoutEncoding: utf8,
      stderrEncoding: utf8,
    );

    if (res.exitCode != 0) {
      final err = (res.stderr ?? '').toString().trim();
      throw Exception(err.isEmpty ? 'Windows OCR failed with exit code ${res.exitCode}' : err);
    }
    return (res.stdout ?? '').toString().trim();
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

