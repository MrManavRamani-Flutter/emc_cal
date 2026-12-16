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
        let desktopApp = (NSHomeDirectory() as NSString).appendingPathComponent("Desktop/All Over Task.app")
        let appsApp = "/Applications/All Over Task.app"
        for candidate in [desktopApp, appsApp] {
          if FileManager.default.fileExists(atPath: candidate) {
            let resolved = URL(fileURLWithPath: candidate).resolvingSymlinksInPath().path
            if FileManager.default.fileExists(atPath: resolved) {
              bundleTargets.insert(resolved)
            }
          }
        }

        // Rebuild real AppIcon.icns inside each .app bundle and refresh Finder/IconServices off the main thread.
        if let img = newImage,
           let tiff = img.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiff),
           let pngData = bitmap.representation(using: .png, properties: [:]) {
          let targetList = Array(bundleTargets)
          DispatchQueue.global(qos: .userInitiated).async {
            let fm = FileManager.default
            let srcPng = "/tmp/emb_cal_icon_src.png"
            let iconsetDir = "/tmp/emb_cal_icon.iconset"
            let outIcns = "/tmp/emb_cal_AppIcon.icns"
            try? fm.removeItem(atPath: iconsetDir)
            try? fm.removeItem(atPath: outIcns)
            try? fm.createDirectory(atPath: iconsetDir, withIntermediateDirectories: true)
            do {
              try pngData.write(to: URL(fileURLWithPath: srcPng))
            } catch {
              return
            }

            let sizes: [(Int, String)] = [
              (16, "icon_16x16.png"),
              (32, "icon_16x16@2x.png"),
              (32, "icon_32x32.png"),
              (64, "icon_32x32@2x.png"),
              (128, "icon_128x128.png"),
              (256, "icon_128x128@2x.png"),
              (256, "icon_256x256.png"),
              (512, "icon_256x256@2x.png"),
              (512, "icon_512x512.png"),
              (1024, "icon_512x512@2x.png"),
            ]
            for (px, name) in sizes {
              let p = Process()
              p.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
              p.arguments = ["-s", "format", "png", "-z", "\(px)", "\(px)", srcPng, "--out", "\(iconsetDir)/\(name)"]
              p.standardOutput = FileHandle.nullDevice
              p.standardError = FileHandle.nullDevice
              try? p.run()
              p.waitUntilExit()
            }

            let iu = Process()
            iu.executableURL = URL(fileURLWithPath: "/usr/bin/iconutil")
            iu.arguments = ["-c", "icns", iconsetDir, "-o", outIcns]
            iu.standardOutput = FileHandle.nullDevice
            iu.standardError = FileHandle.nullDevice
            try? iu.run()
            iu.waitUntilExit()

            if fm.fileExists(atPath: outIcns) {
              for bundlePath in targetList {
                let customIconFile = (bundlePath as NSString).appendingPathComponent("Icon\r")
                try? fm.removeItem(atPath: customIconFile)
                let icnsDest = (bundlePath as NSString).appendingPathComponent("Contents/Resources/AppIcon.icns")
                if fm.fileExists(atPath: (icnsDest as NSString).deletingLastPathComponent) {
                  try? fm.removeItem(atPath: icnsDest)
                  try? fm.copyItem(atPath: outIcns, toPath: icnsDest)
                }
                // Remove CFBundleIconName so macOS reads AppIcon.icns instead of compiled Assets.car
                let infoPlistPath = (bundlePath as NSString).appendingPathComponent("Contents/Info.plist")
                if let plist = NSMutableDictionary(contentsOfFile: infoPlistPath),
                   plist["CFBundleIconName"] != nil {
                  plist.removeObject(forKey: "CFBundleIconName")
                  plist.write(toFile: infoPlistPath, atomically: true)
                }
                try? fm.setAttributes([.modificationDate: Date()], ofItemAtPath: bundlePath)
                let ls = Process()
                ls.executableURL = URL(fileURLWithPath: "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister")
                ls.arguments = ["-f", bundlePath]
                ls.standardOutput = FileHandle.nullDevice
                ls.standardError = FileHandle.nullDevice
                try? ls.run()
                ls.waitUntilExit()
              }
              if fm.fileExists(atPath: desktopApp) {
                let th = Process()
                th.executableURL = URL(fileURLWithPath: "/usr/bin/touch")
                th.arguments = ["-h", desktopApp]
                try? th.run()
                th.waitUntilExit()
              }
              for procName in ["iconservicesagent", "Finder"] {
                let kp = Process()
                kp.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
                kp.arguments = [procName]
                kp.standardOutput = FileHandle.nullDevice
                kp.standardError = FileHandle.nullDevice
                try? kp.run()
                kp.waitUntilExit()
              }
            }
            try? fm.removeItem(atPath: srcPng)
            try? fm.removeItem(atPath: iconsetDir)
            try? fm.removeItem(atPath: outIcns)
          }
        }
        result(true)
      }
    }

    super.awakeFromNib()
  }
}
