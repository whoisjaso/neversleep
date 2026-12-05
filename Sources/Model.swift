import Foundation
import SwiftUI

@MainActor
final class Model: ObservableObject {
    @Published var isOn = false
    @Published var startedAt: Date?
    @Published var screenHeld = false
    @Published var macHeld = false
    @Published var onCharger = true
    @Published var batteryPercent: Int?
    @Published var opensAtLogin = false
    @Published var busy = false
    @Published var failed = false

    let isPreview: Bool
    private var timer: Timer?

    init() {
        isPreview = false
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
    }

    /// Fixed state for rendering screenshots without touching the machine.
    init(previewOn: Bool) {
        isPreview = true
        isOn = previewOn
        startedAt = previewOn ? Date().addingTimeInterval(-(2 * 3600 + 14 * 60)) : nil
        screenHeld = previewOn
        macHeld = previewOn
        onCharger = true
        batteryPercent = 100
        opensAtLogin = true
    }

    func refresh() {
        guard !isPreview else { return }
        Task.detached(priority: .userInitiated) {
            let pid = Engine.runningPID()
            let started = pid.flatMap { Engine.startDate(of: $0) }
            let assertions = Engine.assertions()
            let power = Engine.power()
            let login = Engine.opensAtLogin
            await MainActor.run {
                guard !self.busy else { return }
                self.isOn = pid != nil
                self.startedAt = started
                self.screenHeld = pid != nil && assertions.display
                self.macHeld = pid != nil && assertions.system
                self.onCharger = power.onCharger
                self.batteryPercent = power.batteryPercent
                self.opensAtLogin = login
            }
        }
    }

    func setOn(_ on: Bool) {
        guard !isPreview, !busy else { return }
        busy = true
        failed = false
        isOn = on
        Task.detached(priority: .userInitiated) {
            let ok = on ? Engine.start() : Engine.stop()
            await MainActor.run {
                self.busy = false
                self.failed = !ok
                self.refresh()
            }
        }
    }

    func setOpensAtLogin(_ enabled: Bool) {
        guard !isPreview else { return }
        opensAtLogin = enabled
        let path = Bundle.main.bundlePath
        Task.detached {
            _ = Engine.setOpensAtLogin(enabled, appPath: path)
            await MainActor.run { self.refresh() }
        }
    }
}

func formatDuration(_ interval: TimeInterval) -> String {
    let total = max(0, Int(interval))
    let days = total / 86_400
    let hours = (total % 86_400) / 3600
    let minutes = (total % 3600) / 60
    let seconds = total % 60
    if days > 0 { return "\(days)d \(hours)h" }
    if hours > 0 { return "\(hours)h \(minutes)m" }
    if minutes > 0 { return "\(minutes)m \(String(format: "%02d", seconds))s" }
    return "\(seconds)s"
}
