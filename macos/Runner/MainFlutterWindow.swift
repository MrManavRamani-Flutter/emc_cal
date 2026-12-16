import Cocoa
import FlutterMacOS
import Vision

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    var frame = self.frame
    frame.size = NSSize(width: 1440, height: 860)
    self.setFrame(frame, display: true)
    self.minSize = NSSize(width: 1024, height: 700)
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    let ocrChannel = FlutterMethodChannel(
      name: "emb_cal/ocr",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    ocrChannel.setMethodCallHandler { call, result in
      guard call.method == "recognizeText",
            let args = call.arguments as? [String: Any],
            let imagePath = args["path"] as? String else {
        result(FlutterMethodNotImplemented)
        return
      }

      DispatchQueue.global(qos: .userInitiated).async {
        let fileUrl = URL(fileURLWithPath: imagePath)
        let request = VNRecognizeTextRequest { request, error in
          if let error = error {
            DispatchQueue.main.async {
              result(FlutterError(code: "OCR_ERROR", message: error.localizedDescription, details: nil))
            }
            return
          }
          let observations = request.results as? [VNRecognizedTextObservation] ?? []
          let lines = observations.compactMap { $0.topCandidates(1).first?.string }
          DispatchQueue.main.async {
            result(lines.joined(separator: "\n"))
          }
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(url: fileUrl, options: [:])
        do {
          try handler.perform([request])
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "OCR_HANDLER_ERROR", message: error.localizedDescription, details: nil))
          }
        }
      }
    }

    super.awakeFromNib()
  }
}
