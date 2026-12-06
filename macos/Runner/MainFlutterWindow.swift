import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    let audioOutput = FlutterMethodChannel(
      name: "kikizik/audio_output",
      binaryMessenger: flutterViewController.engine.binaryMessenger
    )
    audioOutput.setMethodCallHandler { call, result in
      guard call.method == "openSoundSettings" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let pane = if #available(macOS 13, *) {
        "com.apple.Sound-Settings.extension"
      } else {
        "com.apple.preference.sound"
      }
      let url = URL(string: "x-apple.systempreferences:\(pane)")!
      result(NSWorkspace.shared.open(url))
    }

    super.awakeFromNib()
  }
}
