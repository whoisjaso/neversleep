import Foundation
import IOKit.ps
import IOKit.pwr_mgt

/// The engine is a launchd agent that runs `/usr/bin/caffeinate -d -i -m -s`.
/// launchd starts it at login and restarts it if it ever dies, so the screen
/// stays on whether or not this menu app is running.
enum Engine {
    static let label = "com.neversleep.engine"
    static let menuLabel = "com.neversleep.menu"

    static var agentsDir: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/LaunchAgents", isDirectory: true)
    }
    static func plistURL(_ label: String) -> URL {
        agentsDir.appendingPathComponent("\(label).plist")
    }
    static var domain: String { "gui/\(getuid())" }

    // MARK: launchctl

    @discardableResult
    static func run(_ tool: String, _ args: [String]) -> (status: Int32, output: String) {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = args
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe
        do { try process.run() } catch { return (-1, "\(error)") }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        return (process.terminationStatus, String(data: data, encoding: .utf8) ?? "")
    }

    private static func launchctl(_ args: String...) -> (status: Int32, output: String) {
        run("/bin/launchctl", args)
    }

    /// The pid of the running engine, or nil when it is not loaded or not running.
    static func runningPID() -> Int32? {
        let result = launchctl("print", "\(domain)/\(label)")
        guard result.status == 0 else { return nil }
        for line in result.output.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("pid = "), let pid = Int32(trimmed.dropFirst(6)) {
                return pid
            }
        }
        return nil
    }

    /// When the engine process started, read from `ps`.
    static func startDate(of pid: Int32) -> Date? {
        let result = run("/bin/ps", ["-o", "etime=", "-p", "\(pid)"])
        guard result.status == 0 else { return nil }
        // etime is [[dd-]hh:]mm:ss
        let text = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        var days = 0
        var clock = Substring(text)
        if let dash = text.firstIndex(of: "-") {
            days = Int(text[..<dash]) ?? 0
            clock = text[text.index(after: dash)...]
        }
        let parts = clock.split(separator: ":").compactMap { Int($0) }
        guard !parts.isEmpty else { return nil }
        var seconds = 0
        for part in parts { seconds = seconds * 60 + part }
        seconds += days * 86_400
        return Date().addingTimeInterval(-Double(seconds))
    }

    static func start() -> Bool {
        if runningPID() != nil { return true }
        let plist: [String: Any] = [
            "Label": label,
            "ProgramArguments": ["/usr/bin/caffeinate", "-d", "-i", "-m", "-s"],
            "RunAtLoad": true,
            "KeepAlive": true,
            "ProcessType": "Interactive",
        ]
        guard write(plist, to: plistURL(label)) else { return false }
        _ = launchctl("bootout", "\(domain)/\(label)")
        // bootstrap can race the bootout that precedes it; retry briefly.
        for _ in 0..<10 {
            if launchctl("bootstrap", domain, plistURL(label).path).status == 0 { break }
            usleep(300_000)
        }
        for _ in 0..<10 {
            if runningPID() != nil { return true }
            usleep(200_000)
        }
        return false
    }

    static func stop() -> Bool {
        removeAgent(label)
        for _ in 0..<10 {
            if runningPID() == nil { return true }
            usleep(200_000)
        }
        return false
    }

    private static func removeAgent(_ label: String) {
        _ = launchctl("bootout", "\(domain)/\(label)")
        try? FileManager.default.removeItem(at: plistURL(label))
    }

    private static func write(_ plist: [String: Any], to url: URL) -> Bool {
        do {
            try FileManager.default.createDirectory(at: agentsDir, withIntermediateDirectories: true)
            let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
            try data.write(to: url, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    // MARK: menu app at login

    static var opensAtLogin: Bool {
        FileManager.default.fileExists(atPath: plistURL(menuLabel).path)
    }

    static func setOpensAtLogin(_ enabled: Bool, appPath: String) -> Bool {
        guard enabled else {
            removeAgent(menuLabel)
            return true
        }
        return write([
            "Label": menuLabel,
            "ProgramArguments": ["/usr/bin/open", "-g", appPath],
            "RunAtLoad": true,
        ], to: plistURL(menuLabel))
    }

    // MARK: what macOS reports

    struct Assertions {
        var display = false
        var system = false
    }

    /// The system-wide sleep assertions, straight from the power manager.
    static func assertions() -> Assertions {
        var unmanaged: Unmanaged<CFDictionary>?
        guard IOPMCopyAssertionsStatus(&unmanaged) == kIOReturnSuccess,
              let status = unmanaged?.takeRetainedValue() as? [String: Int] else {
            return Assertions()
        }
        return Assertions(
            display: (status["PreventUserIdleDisplaySleep"] ?? 0) > 0,
            system: (status["PreventUserIdleSystemSleep"] ?? 0) > 0
                || (status["PreventSystemSleep"] ?? 0) > 0
        )
    }

    struct Power {
        var onCharger = true
        var batteryPercent: Int?
    }

    static func power() -> Power {
        var power = Power()
        guard let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else { return power }
        if let type = IOPSGetProvidingPowerSourceType(snapshot)?.takeUnretainedValue() {
            power.onCharger = (type as String) == kIOPMACPowerKey
        }
        let sources = (IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef]) ?? []
        for source in sources {
            guard let info = IOPSGetPowerSourceDescription(snapshot, source)?
                .takeUnretainedValue() as? [String: Any] else { continue }
            if let capacity = info[kIOPSCurrentCapacityKey] as? Int {
                power.batteryPercent = capacity
            }
        }
        return power
    }
}
