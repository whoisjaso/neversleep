import AppKit
import SwiftUI

struct NeverSleepApp: App {
    @StateObject private var model = Model()

    var body: some Scene {
        MenuBarExtra {
            PanelView(model: model)
        } label: {
            Image(systemName: model.isOn ? "eye.fill" : "eye.slash")
                .accessibilityLabel(model.isOn ? "Never Sleep, on" : "Never Sleep, off")
        }
        .menuBarExtraStyle(.window)
    }
}

@main
enum Entry {
    @MainActor
    static func main() {
        let args = Array(CommandLine.arguments.dropFirst())
        guard let command = args.first, command.hasPrefix("--") else {
            NeverSleepApp.main()
            return
        }
        switch command {
        case "--on":
            exit(Engine.start() ? 0 : 1)
        case "--off":
            exit(Engine.stop() ? 0 : 1)
        case "--login":
            let enabled = args.dropFirst().first != "off"
            exit(Engine.setOpensAtLogin(enabled, appPath: Bundle.main.bundlePath) ? 0 : 1)
        case "--status":
            let pid = Engine.runningPID()
            let assertions = Engine.assertions()
            let power = Engine.power()
            print("engine: \(pid.map { "running (pid \($0))" } ?? "off")")
            print("screen: \(pid != nil && assertions.display ? "held on" : "can sleep")")
            print("mac:    \(pid != nil && assertions.system ? "held awake" : "can sleep")")
            print("power:  \(power.onCharger ? "on charger" : "battery")")
            exit(pid != nil ? 0 : 1)
        case "--snapshot":
            // --snapshot <out.png> [on|off] [light|dark]
            guard args.count >= 2 else { exit(2) }
            let on = !args.contains("off")
            let dark = args.contains("dark")
            let view = PanelView(model: Model(previewOn: on))
                .environment(\.colorScheme, dark ? .dark : .light)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            guard let image = renderer.nsImage,
                  let tiff = image.tiffRepresentation,
                  let rep = NSBitmapImageRep(data: tiff),
                  let png = rep.representation(using: .png, properties: [:]) else { exit(1) }
            do { try png.write(to: URL(fileURLWithPath: args[1])) } catch { exit(1) }
            exit(0)
        default:
            print("usage: NeverSleep [--on | --off | --status | --login on|off | --snapshot <out.png> [on|off] [light|dark]]")
            exit(2)
        }
    }
}
