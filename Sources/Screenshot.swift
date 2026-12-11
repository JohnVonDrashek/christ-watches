import AppKit

enum Screenshot {
    /// Saves a picture of the screen you're typing on, or gives back nil if it couldn't.
    /// macOS's own tool takes it, so the memory that needs is never this app's.
    static func take(then done: @escaping (URL?) -> Void) {
        _ = try? Files.prepare()
        let file = Files.screenshots.appending(path: timestamp() + ".jpg")
        let screen = CGDisplayBounds(activeDisplay())
        let area = [screen.minX, screen.minY, screen.width, screen.height].map { String(Int($0)) }

        let capture = Process()
        capture.executableURL = URL(filePath: "/usr/sbin/screencapture")
        capture.arguments = ["-x", "-t", "jpg", "-R", area.joined(separator: ","), file.path]
        capture.terminationHandler = { _ in
            let saved = FileManager.default.fileExists(atPath: file.path)
            DispatchQueue.main.async { done(saved ? file : nil) }
        }
        do { try capture.run() } catch { done(nil) }
    }

    /// Like "2026-12-10 19.12.27.732". DateFormatter would load far more than this needs.
    private static func timestamp() -> String {
        var now = timeval(), parts = tm()
        gettimeofday(&now, nil)
        localtime_r(&now.tv_sec, &parts)
        var text = [CChar](repeating: 0, count: 32)
        strftime(&text, text.count, "%Y-%m-%d %H.%M.%S", &parts)
        return String(cString: text) + String(format: ".%03d", now.tv_usec / 1000)
    }

    /// The display holding the frontmost app's top window.
    private static func activeDisplay() -> CGDirectDisplayID {
        let pid = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID)
            as? [[CFString: Any]] ?? []
        let top = windows.first {
            $0[kCGWindowOwnerPID] as? pid_t == pid && $0[kCGWindowLayer] as? Int == 0
        }
        guard let top, let dict = top[kCGWindowBounds] as? NSDictionary,
              let bounds = CGRect(dictionaryRepresentation: dict) else { return CGMainDisplayID() }

        var display = CGMainDisplayID()
        var count: UInt32 = 0
        CGGetDisplaysWithPoint(CGPoint(x: bounds.midX, y: bounds.midY), 1, &display, &count)
        return count > 0 ? display : CGMainDisplayID()
    }
}
