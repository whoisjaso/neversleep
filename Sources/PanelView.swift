import AppKit
import CoreText
import SwiftUI

/// Bright white, deep ink, one sky blue. Quiet on purpose.
struct Palette {
    let field: Color
    let card: Color
    let ink: Color
    let soft: Color
    let line: Color
    let sky: Color
    let knob: Color

    init(_ scheme: ColorScheme) {
        if scheme == .dark {
            field = Color(hex: 0x121820)
            card = Color(hex: 0x1B232D)
            ink = Color(hex: 0xFFFFFF)
            soft = Color(hex: 0xA9B4BE)
            line = Color(hex: 0x2A343F)
            sky = Color(hex: 0x6FB4DA)
            knob = Color(hex: 0x121820)
        } else {
            field = Color(hex: 0xFFFFFF)
            card = Color(hex: 0xF2F6F9)
            ink = Color(hex: 0x121820)
            soft = Color(hex: 0x46525E)
            line = Color(hex: 0xDCE3E9)
            sky = Color(hex: 0x1C6A94)
            knob = Color(hex: 0xFFFFFF)
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

enum Typeface {
    /// Registers the bundled Manrope so the panel can use it. Falls back to the system font.
    static let isAvailable: Bool = {
        guard let url = Bundle.main.url(forResource: "Manrope", withExtension: "ttf") else { return false }
        CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        return NSFont(name: "Manrope", size: 12) != nil
    }()

    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        isAvailable ? Font.custom("Manrope", fixedSize: size).weight(weight) : Font.system(size: size, weight: weight)
    }
}

/// An ink pill. Drawn from plain shapes so it looks the same live and in a rendered screenshot.
struct Switch: View {
    let isOn: Bool
    let palette: Palette
    var width: CGFloat = 56
    var height: CGFloat = 32
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule().fill(isOn ? palette.ink : palette.line)
                Circle()
                    .fill(isOn ? palette.knob : Color.white)
                    .padding(4)
            }
            .frame(width: width, height: height)
            .animation(.easeOut(duration: 0.24), value: isOn)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(.isToggle)
        .accessibilityValue(isOn ? "On" : "Off")
    }
}

struct PanelView: View {
    @ObservedObject var model: Model
    @Environment(\.colorScheme) private var scheme

    private static let logo: NSImage? = {
        guard let url = Bundle.main.url(forResource: "Logo", withExtension: "png") else { return nil }
        return NSImage(contentsOf: url)
    }()

    var body: some View {
        let p = Palette(scheme)
        VStack(alignment: .leading, spacing: 0) {
            header(p)
            hero(p).padding(.top, 32)
            rows(p).padding(.top, 32)
            footer(p).padding(.top, 16)
        }
        .padding(24)
        .frame(width: 320)
        .background(p.field)
        .onAppear { model.refresh() }
    }

    private func header(_ p: Palette) -> some View {
        HStack(spacing: 10) {
            if let logo = Self.logo {
                Image(nsImage: logo)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 22, height: 22)
            }
            Text("NEVER SLEEP")
                .font(Typeface.font(11, .medium))
                .tracking(2.4)
                .foregroundStyle(p.ink)
            Spacer()
        }
    }

    private func hero(_ p: Palette) -> some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.isOn ? "Awake" : "Off")
                    .font(Typeface.font(44, .light))
                    .tracking(-1.3)
                    .foregroundStyle(p.ink)
                heroLine(p)
            }
            Spacer()
            Switch(isOn: model.isOn, palette: p) { model.setOn(!model.isOn) }
                .opacity(model.busy ? 0.6 : 1)
                .accessibilityLabel("Keep the screen on")
        }
    }

    @ViewBuilder
    private func heroLine(_ p: Palette) -> some View {
        if model.failed {
            Text("Could not change it. Try again.")
                .font(Typeface.font(13))
                .foregroundStyle(Color(hex: 0xA3261A))
        } else if model.isOn, let started = model.startedAt {
            TimelineView(.periodic(from: .now, by: 1)) { context in
                Text("On for \(formatDuration(context.date.timeIntervalSince(started)))")
                    .font(Typeface.font(13).monospacedDigit())
                    .foregroundStyle(p.soft)
            }
        } else if model.isOn {
            Text("Starting")
                .font(Typeface.font(13))
                .foregroundStyle(p.soft)
        } else {
            Text("Screen sleeps as usual")
                .font(Typeface.font(13))
                .foregroundStyle(p.soft)
        }
    }

    private func rows(_ p: Palette) -> some View {
        VStack(spacing: 0) {
            row("Screen", model.screenHeld ? "Held on" : "Can sleep", lit: model.screenHeld, p)
            p.line.frame(height: 1)
            row("Mac", model.macHeld ? "Held awake" : "Can sleep", lit: model.macHeld, p)
            p.line.frame(height: 1)
            row("Power", powerText, lit: model.onCharger, p)
        }
        .padding(.horizontal, 16)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(p.card))
    }

    private var powerText: String {
        if model.onCharger { return "On charger" }
        if let percent = model.batteryPercent { return "Battery \(percent)%" }
        return "Battery"
    }

    private func row(_ title: String, _ value: String, lit: Bool, _ p: Palette) -> some View {
        HStack(spacing: 8) {
            Text(title)
                .font(Typeface.font(13, .medium))
                .foregroundStyle(p.ink)
            Spacer()
            Circle()
                .fill(lit ? p.sky : p.line)
                .frame(width: 6, height: 6)
            Text(value)
                .font(Typeface.font(13))
                .foregroundStyle(p.soft)
        }
        .frame(height: 44)
    }

    private func footer(_ p: Palette) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Open at login")
                    .font(Typeface.font(13, .medium))
                    .foregroundStyle(p.ink)
                Spacer()
                Switch(isOn: model.opensAtLogin, palette: p, width: 40, height: 24) {
                    model.setOpensAtLogin(!model.opensAtLogin)
                }
                .accessibilityLabel("Open at login")
            }
            .padding(.horizontal, 16)

            HStack(alignment: .firstTextBaseline) {
                Text("Closing the lid still turns the screen off.")
                    .font(Typeface.font(11))
                    .foregroundStyle(p.soft)
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.plain)
                    .font(Typeface.font(12, .semibold))
                    .foregroundStyle(p.ink)
                    .help(model.isOn ? "Hides this menu. The screen stays on." : "Quit Never Sleep")
            }
            .padding(.horizontal, 16)
        }
    }
}
