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

    let iconChannel = FlutterMethodChannel(
      name: "emb_cal/app_icon",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    iconChannel.setMethodCallHandler { call, result in
      guard call.method == "setAppIcon",
            let args = call.arguments as? [String: Any],
            let logoPath = args["path"] as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      DispatchQueue.main.async {
        let trimmed = logoPath.trimmingCharacters(in: .whitespacesAndNewlines)
        var newImage: NSImage? = nil
        let resolvedAsset: String? = trimmed.hasPrefix("asset:")
            ? String(trimmed.dropFirst("asset:".count))
            : (trimmed.isEmpty ? "assets/images/om_logo_classic.jpg" : nil)
        if let assetRel = resolvedAsset {
          if let bundlePath = Bundle.main.path(forResource: "flutter_assets/\(assetRel)", ofType: nil, inDirectory: nil) {
            newImage = NSImage(contentsOfFile: bundlePath)
          } else {
            let fwAssets = (Bundle.main.bundlePath as NSString).appendingPathComponent("Contents/Frameworks/App.framework/Resources/flutter_assets/\(assetRel)")
            newImage = NSImage(contentsOfFile: fwAssets)
          }
        } else {
          newImage = NSImage(contentsOfFile: trimmed)
        }

        NSApplication.shared.applicationIconImage = newImage
        var bundleTargets: Set<String> = [Bundle.main.bundlePath]
        var notifyTargets: Set<String> = [Bundle.main.bundlePath]
        let desktopApp = (NSHomeDirectory() as NSString).appendingPathComponent("Desktop/All Over Task.app")
        let appsApp = "/Applications/All Over Task.app"
        for candidate in [desktopApp, appsApp] {
          if FileManager.default.fileExists(atPath: candidate) {
            notifyTargets.insert(candidate)
            let resolved = URL(fileURLWithPath: candidate).resolvingSymlinksInPath().path
            if FileManager.default.fileExists(atPath: resolved) {
              bundleTargets.insert(resolved)
              notifyTargets.insert(resolved)
            }
          }
        }
        for targetPath in bundleTargets {
          NSWorkspace.shared.setIcon(nil, forFile: targetPath, options: [])
          let customIconFile = (targetPath as NSString).appendingPathComponent("Icon\r")
          if FileManager.default.fileExists(atPath: customIconFile) {
            try? FileManager.default.removeItem(atPath: customIconFile)
          }
          NSWorkspace.shared.setIcon(newImage, forFile: targetPath, options: [])
          try? FileManager.default.setAttributes([.modificationDate: Date()], ofItemAtPath: targetPath)
        }
        for notifyPath in notifyTargets {
          NSWorkspace.shared.noteFileSystemChanged(notifyPath)
          let parentDir = (notifyPath as NSString).deletingLastPathComponent
          if !parentDir.isEmpty {
            NSWorkspace.shared.noteFileSystemChanged(parentDir)
          }
        }
        result(true)
      }
    }

    super.awakeFromNib()
  }
}
