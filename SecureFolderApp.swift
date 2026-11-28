import SwiftUI
import AppKit
import UniformTypeIdentifiers

enum AppTheme: String, CaseIterable, Identifiable {
    case black = "Black"
    case white = "White"
    case system = "Match System"
    var id: String { rawValue }
    var appearance: NSAppearance? {
        switch self {
        case .black: return NSAppearance(named: .darkAqua)
        case .white: return NSAppearance(named: .aqua)
        case .system: return nil
        }
    }
    var fill: AnyShapeStyle {
        switch self {
        case .black: return AnyShapeStyle(Color(red: 0.115, green: 0.115, blue: 0.125))
        case .white: return AnyShapeStyle(Color(red: 0.96, green: 0.96, blue: 0.97))
        case .system: return AnyShapeStyle(Color(nsColor: .windowBackgroundColor))
        }
    }
    @MainActor func apply() {
        NSApp.appearance = appearance
    }
}

enum EncryptionType: String, CaseIterable, Identifiable {
    case aes256 = "AES-256 (strongest)"
    case aes128 = "AES-128 (faster)"
    var id: String { rawValue }
    var code: String { self == .aes256 ? "AES-256" : "AES-128" }
}

enum ImageFormat: String, CaseIterable, Identifiable {
    case growing = "Grows with your files (default)"
    case readWrite = "Fixed size .dmg, read and write"
    case compressed = "Read only, compressed .dmg"
    var id: String { rawValue }
    var code: String {
        switch self {
        case .growing: return "SPARSEBUNDLE"
        case .readWrite: return "UDRW"
        case .compressed: return "UDZO"
        }
    }
    var ext: String { self == .growing ? "sparsebundle" : "dmg" }
}

enum FileSystemType: String, CaseIterable, Identifiable {
    case apfs = "APFS"
    case hfs = "Mac OS Extended (HFS+)"
    var id: String { rawValue }
    var code: String { self == .apfs ? "APFS" : "HFS+" }
}

enum FreeSpace: String, CaseIterable, Identifiable {
    case small = "Small (folder size + 30% + 64 MB)"
    case gb1 = "Folder size + 1 GB"
    case gb5 = "Folder size + 5 GB"
    case gb10 = "Folder size + 10 GB"
    case gb25 = "Folder size + 25 GB"
    var id: String { rawValue }
    func sizeMB(folderMB: Double) -> Int {
        switch self {
        case .small: return Int(folderMB * 1.3) + 64
        case .gb1: return Int(folderMB) + 1024
        case .gb5: return Int(folderMB) + 5 * 1024
        case .gb10: return Int(folderMB) + 10 * 1024
        case .gb25: return Int(folderMB) + 25 * 1024
        }
    }
}

enum SaveLocation: String, CaseIterable, Identifiable {
    case nextTo = "Next to the folder"
    case desktop = "Desktop"
    case ask = "Ask me each time"
    var id: String { rawValue }
}

enum ImageAction {
    case extract
    case shrink
    var title: String { self == .extract ? "Extract" : "Shrink" }
}

enum SheetKind: Identifiable {
    case secure
    case unlock(URL, ImageAction)
    case changePassword(URL)
    var id: String {
        switch self {
        case .secure: return "secure"
        case .unlock(let url, let action): return "unlock-\(action.title)-\(url.path)"
        case .changePassword(let url): return "chpass-\(url.path)"
        }
    }
}

struct SecureError: Error {
    let message: String
}

struct ExecResult {
    let status: Int32
    let output: String
}

final class OpLog: @unchecked Sendable {
    static let shared = OpLog()
    private let lock = NSLock()
    private var lines: [String] = []

    static var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
    }

    static var cpu: String {
        #if arch(arm64)
        return "arm64 (Apple silicon)"
        #else
        return "x86_64 (Intel)"
        #endif
    }

    func start(_ action: String) {
        lock.lock()
        lines = [
            "Secure Folder \(Self.appVersion) error log",
            "Date: \(Date())",
            "macOS: \(ProcessInfo.processInfo.operatingSystemVersionString)",
            "App build: \(Self.cpu)",
            "Action: \(action)",
            "Passwords are never written to this log.",
            ""
        ]
        lock.unlock()
    }

    func add(_ line: String) {
        lock.lock()
        lines.append(line)
        lock.unlock()
    }

    func text() -> String {
        lock.lock()
        defer { lock.unlock() }
        return lines.joined(separator: "\n")
    }
}

struct UpdateInfo: Equatable {
    let version: String
    let tag: String
    let downloadURL: URL
}

enum Updater {
    static let releasesURL = "https://api.github.com/repos/dead-user-xoxo/Secure-Folder/releases/latest"

    static var feedURL: URL? {
        if let override = UserDefaults.standard.string(forKey: "updateFeedURL"), !override.isEmpty {
            return URL(string: override)
        }
        return URL(string: releasesURL)
    }

    static var currentVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    static var archLabel: String {
        #if arch(arm64)
        return "ARM"
        #else
        return "X86"
        #endif
    }

    static func numbers(_ text: String) -> [Int] {
        var s = Substring(text.trimmingCharacters(in: .whitespacesAndNewlines))
        while let first = s.first, !first.isNumber { s = s.dropFirst() }
        if s.isEmpty { return [] }
        return s.split(separator: ".").map { Int($0.prefix(while: { $0.isNumber })) ?? 0 }
    }

    static func isNewer(_ a: String, than b: String) -> Bool {
        let x = numbers(a)
        let y = numbers(b)
        guard !x.isEmpty else { return false }
        for i in 0..<max(x.count, y.count) {
            let l = i < x.count ? x[i] : 0
            let r = i < y.count ? y[i] : 0
            if l != r { return l > r }
        }
        return false
    }

    static func pickAsset(_ assets: [[String: Any]]) -> URL? {
        let dmgs: [(name: String, url: URL)] = assets.compactMap { asset in
            guard let name = asset["name"] as? String, name.lowercased().hasSuffix(".dmg"),
                  let link = asset["browser_download_url"] as? String, let url = URL(string: link) else { return nil }
            return (name, url)
        }
        if let match = dmgs.first(where: { $0.name.uppercased().contains(archLabel) }) { return match.url }
        if let universal = dmgs.first(where: { $0.name.lowercased().contains("universal") }) { return universal.url }
        return dmgs.count == 1 ? dmgs[0].url : nil
    }

    static func check() async -> UpdateInfo? {
        guard let url = feedURL else { return nil }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("SecureFolder-Updater", forHTTPHeaderField: "User-Agent")
        guard let reply = try? await URLSession.shared.data(for: request),
              (reply.1 as? HTTPURLResponse)?.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: reply.0) as? [String: Any],
              let tag = json["tag_name"] as? String else { return nil }
        if (json["draft"] as? Bool) == true || (json["prerelease"] as? Bool) == true { return nil }
        guard isNewer(tag, than: currentVersion),
              let assets = json["assets"] as? [[String: Any]],
              let download = pickAsset(assets) else { return nil }
        let version = numbers(tag).map(String.init).joined(separator: ".")
        return UpdateInfo(version: version, tag: tag, downloadURL: download)
    }
}

@MainActor
final class AppModel: ObservableObject {
    static let shared = AppModel()

    @Published var folder: URL?
    @Published var status: String = ""
    @Published var statusIsError = false
    @Published var sheet: SheetKind?
    @Published var working = false
    @Published var resultURL: URL?
    @Published var dropTargeted = false
    @Published var update: UpdateInfo?
    @Published var updating = false

    var busy: Bool { working || updating || sheet != nil }

    func checkForUpdate() {
        Task {
            let found = await Updater.check()
            self.update = found
        }
    }

    func installUpdate() {
        guard let info = update, !updating, !working else { return }
        updating = true
        status = "Downloading the update…"
        statusIsError = false
        OpLog.shared.start("Update to \(info.version)")
        let pid = ProcessInfo.processInfo.processIdentifier
        Task.detached {
            let result = await Self.runUpdate(info, pid: pid)
            await MainActor.run {
                switch result {
                case .success:
                    NSApp.terminate(nil)
                case .failure(let error):
                    self.updating = false
                    self.finish(.failure(error), success: "", url: Bundle.main.bundleURL, reveal: false)
                }
            }
        }
    }

    nonisolated static func runUpdate(_ info: UpdateInfo, pid: Int32) async -> Result<Void, SecureError> {
        let fm = FileManager.default
        let app = Bundle.main.bundleURL
        let parent = app.deletingLastPathComponent()
        OpLog.shared.add("Current app: \(app.path) (version \(Updater.currentVersion))")
        OpLog.shared.add("New version: \(info.version) (tag \(info.tag))")
        OpLog.shared.add("Download: \(info.downloadURL.absoluteString)")
        if app.path.contains("/AppTranslocation/") {
            return .failure(SecureError(message: "macOS is running Secure Folder from a temporary read-only place. Move Secure Folder.app into your Applications folder, open it from there, then press Update again."))
        }
        guard fm.isWritableFile(atPath: parent.path) else {
            return .failure(SecureError(message: "Secure Folder cannot replace itself because this folder is not writable: \(parent.path). Move the app to a folder you can write to, like Applications, and try again."))
        }
        let work = fm.temporaryDirectory.appendingPathComponent("SecureFolder-Update-" + UUID().uuidString)
        do {
            try fm.createDirectory(at: work, withIntermediateDirectories: true)
        } catch {
            return .failure(SecureError(message: "Could not make a temporary folder: \(error.localizedDescription)"))
        }
        let dmg = work.appendingPathComponent("update.dmg")
        do {
            let (tmp, response) = try await URLSession.shared.download(from: info.downloadURL)
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            guard code == 200 else {
                return .failure(SecureError(message: "The download failed (HTTP \(code))."))
            }
            try fm.moveItem(at: tmp, to: dmg)
        } catch {
            return .failure(SecureError(message: "The download failed: \(error.localizedDescription)"))
        }
        OpLog.shared.add("Downloaded \(sizeMB(dmg)) MB")
        guard let mount = tempMount() else {
            return .failure(SecureError(message: "Could not make a temporary folder."))
        }
        let attached = exec("/usr/bin/hdiutil", ["attach", "-nobrowse", "-readonly", "-noautoopen", "-mountpoint", mount.path, dmg.path])
        if attached.status != 0 {
            try? fm.removeItem(at: mount)
            return .failure(SecureError(message: "Could not open the downloaded update: " + attached.output))
        }
        let names = (try? fm.contentsOfDirectory(atPath: mount.path)) ?? []
        guard let appName = names.first(where: { $0.lowercased().hasSuffix(".app") }) else {
            detach(mount)
            return .failure(SecureError(message: "The downloaded update has no app inside."))
        }
        let staged = parent.appendingPathComponent(".Secure Folder-update-" + UUID().uuidString + ".app")
        let copy = exec("/usr/bin/ditto", [mount.appendingPathComponent(appName).path, staged.path])
        detach(mount)
        if copy.status != 0 {
            try? fm.removeItem(at: staged)
            return .failure(SecureError(message: "Could not copy the new app: " + copy.output))
        }
        let plistURL = staged.appendingPathComponent("Contents/Info.plist")
        let plist = (try? Data(contentsOf: plistURL)).flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: Any] }
        let newID = plist?["CFBundleIdentifier"] as? String
        let newVersion = plist?["CFBundleShortVersionString"] as? String ?? "0"
        OpLog.shared.add("Downloaded app: \(newID ?? "?") version \(newVersion)")
        guard newID == Bundle.main.bundleIdentifier, Updater.isNewer(newVersion, than: Updater.currentVersion) else {
            try? fm.removeItem(at: staged)
            return .failure(SecureError(message: "The downloaded app is not a newer version of Secure Folder, so nothing was changed."))
        }
        let sign = exec("/usr/bin/codesign", ["--verify", "--deep", staged.path])
        if sign.status != 0 {
            try? fm.removeItem(at: staged)
            return .failure(SecureError(message: "The downloaded app failed its signature check, so nothing was changed. " + sign.output))
        }
        _ = exec("/usr/bin/xattr", ["-dr", "com.apple.quarantine", staged.path])
        let trash = fm.urls(for: .trashDirectory, in: .userDomainMask).first ?? work
        let backup = trash.appendingPathComponent("Secure Folder \(Updater.currentVersion) (old) \(UUID().uuidString.prefix(6)).app")
        let script = work.appendingPathComponent("install.sh")
        let text = """
        #!/bin/sh
        PID="$1"; OLD="$2"; NEW="$3"; BACKUP="$4"
        i=0
        while kill -0 "$PID" 2>/dev/null; do
          sleep 0.2
          i=$((i+1))
          if [ "$i" -gt 300 ]; then /bin/rm -rf "$NEW"; exit 1; fi
        done
        if /bin/mv "$OLD" "$BACKUP"; then
          if /bin/mv "$NEW" "$OLD"; then
            /usr/bin/open "$OLD"
          else
            /bin/mv "$BACKUP" "$OLD"
            /bin/rm -rf "$NEW"
            /usr/bin/open "$OLD"
          fi
        else
          /bin/rm -rf "$NEW"
          /usr/bin/open "$OLD"
        fi
        """
        do {
            try text.write(to: script, atomically: true, encoding: .utf8)
        } catch {
            try? fm.removeItem(at: staged)
            return .failure(SecureError(message: "Could not prepare the update: \(error.localizedDescription)"))
        }
        let installer = Process()
        installer.executableURL = URL(fileURLWithPath: "/usr/bin/nohup")
        installer.arguments = ["/bin/sh", script.path, String(pid), app.path, staged.path, backup.path]
        installer.standardInput = FileHandle.nullDevice
        installer.standardOutput = FileHandle.nullDevice
        installer.standardError = FileHandle.nullDevice
        do {
            try installer.run()
        } catch {
            try? fm.removeItem(at: staged)
            return .failure(SecureError(message: "Could not start the update: \(error.localizedDescription)"))
        }
        OpLog.shared.add("Installer started; the app will quit and reopen.")
        return .success(())
    }

    func setFolder(_ url: URL) {
        folder = url
        status = ""
        statusIsError = false
        resultURL = nil
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = false
        panel.prompt = "Open"
        panel.message = "Choose the folder you want to secure"
        if panel.runModal() == .OK, let url = panel.url {
            setFolder(url)
        }
    }

    func handleDrop(_ providers: [NSItemProvider]) -> Bool {
        guard !busy, let provider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) }) else { return false }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            var url: URL?
            if let data = item as? Data { url = URL(dataRepresentation: data, relativeTo: nil) }
            if let direct = item as? URL { url = direct }
            guard let url else { return }
            let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
            let isFolder = (values?.isDirectory ?? false) && !(values?.isPackage ?? false)
            DispatchQueue.main.async {
                if isFolder {
                    self.setFolder(url)
                } else {
                    self.status = "Drop a folder, not a file."
                    self.statusIsError = true
                }
            }
        }
        return true
    }

    static var imageTypes: [UTType] {
        var types: [UTType] = [.diskImage]
        for e in ["dmg", "sparsebundle", "sparseimage"] {
            if let t = UTType(filenameExtension: e) { types.append(t) }
        }
        return types
    }

    func pickImage(message: String) -> URL? {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.treatsFilePackagesAsDirectories = false
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = Self.imageTypes
        panel.prompt = "Open"
        panel.message = message
        return panel.runModal() == .OK ? panel.url : nil
    }

    func chooseImage(_ action: ImageAction) {
        let message = action == .shrink ? "Choose the growing image you want to shrink" : "Choose the image you want to extract"
        if let url = pickImage(message: message) {
            status = ""
            resultURL = nil
            sheet = .unlock(url, action)
        }
    }

    func chooseImageForPasswordChange() {
        if let url = pickImage(message: "Choose the image whose password you want to change") {
            status = ""
            resultURL = nil
            sheet = .changePassword(url)
        }
    }

    func openImage() {
        if let url = pickImage(message: "Choose the image you want to open") {
            NSWorkspace.shared.open(url)
        }
    }

    func outputURL(for folder: URL, location: SaveLocation, ext: String) -> URL? {
        let name = folder.lastPathComponent
        switch location {
        case .ask:
            let panel = NSSavePanel()
            panel.nameFieldStringValue = name + "." + ext
            if let t = UTType(filenameExtension: ext) { panel.allowedContentTypes = [t] }
            panel.canCreateDirectories = true
            return panel.runModal() == .OK ? panel.url : nil
        case .nextTo:
            return Self.uniqueURL(dir: folder.deletingLastPathComponent(), name: name, ext: ext)
        case .desktop:
            let desktop = FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask)[0]
            return Self.uniqueURL(dir: desktop, name: name, ext: ext)
        }
    }

    nonisolated static func uniqueURL(dir: URL, name: String, ext: String) -> URL {
        func make(_ n: String) -> URL {
            ext.isEmpty ? dir.appendingPathComponent(n) : dir.appendingPathComponent(n + "." + ext)
        }
        var url = make(name)
        var n = 2
        while FileManager.default.fileExists(atPath: url.path) {
            url = make("\(name) \(n)")
            n += 1
        }
        return url
    }

    func begin(_ text: String, action: String) {
        working = true
        statusIsError = false
        status = text
        resultURL = nil
        OpLog.shared.start(action)
    }

    func secure(password: String, encryption: EncryptionType, format: ImageFormat, fileSystem: FileSystemType, location: SaveLocation, freeSpace: FreeSpace, reveal: Bool, trashOriginal: Bool) {
        guard let folder else { return }
        guard let out = outputURL(for: folder, location: location, ext: format.ext) else { return }
        begin("Encrypting… this can take a while for big folders.", action: "Secure folder")
        OpLog.shared.add("Folder: \(folder.path)")
        OpLog.shared.add("Image: \(out.path)")
        OpLog.shared.add("Settings: \(format.rawValue), \(encryption.code), \(fileSystem.code), free space \(freeSpace.rawValue)")
        Task.detached {
            let result = Self.runCreate(folder: folder, out: out, password: password, encryption: encryption, format: format, fileSystem: fileSystem, freeSpace: freeSpace)
            await MainActor.run {
                var text = "Done. Encrypted image saved."
                if case .success = result, trashOriginal {
                    do {
                        try FileManager.default.trashItem(at: folder, resultingItemURL: nil)
                        text += " The original folder was moved to the Trash."
                        self.folder = nil
                    } catch {
                        text += " The original folder could not be moved to the Trash: \(error.localizedDescription)"
                    }
                }
                self.finish(result, success: text, url: out, reveal: reveal)
            }
        }
    }

    func runImageAction(_ action: ImageAction, image: URL, password: String, reveal: Bool) {
        switch action {
        case .shrink:
            begin("Shrinking… this can take a while for big images.", action: "Shrink image")
            OpLog.shared.add("Image: \(image.path)")
            Task.detached {
                let result = Self.runShrink(image: image, password: password)
                await MainActor.run {
                    switch result {
                    case .success(let text): self.finish(.success(()), success: text, url: image, reveal: false)
                    case .failure(let error): self.finish(.failure(error), success: "", url: image, reveal: false)
                    }
                }
            }
        case .extract:
            let dest = Self.uniqueURL(dir: image.deletingLastPathComponent(), name: image.deletingPathExtension().lastPathComponent, ext: "")
            begin("Extracting… this can take a while for big images.", action: "Extract image")
            OpLog.shared.add("Image: \(image.path)")
            OpLog.shared.add("Folder: \(dest.path)")
            Task.detached {
                let result = Self.runExtract(dmg: image, password: password, dest: dest)
                await MainActor.run {
                    self.finish(result, success: "Done. Folder extracted.", url: dest, reveal: reveal)
                }
            }
        }
    }

    func changePassword(image: URL, old: String, new: String) {
        begin("Changing the password…", action: "Change password")
        OpLog.shared.add("Image: \(image.path)")
        Task.detached {
            let result = Self.runChangePassword(image: image, old: old, new: new)
            await MainActor.run {
                self.finish(result, success: "Done. Password changed.", url: image, reveal: false)
            }
        }
    }

    func finish(_ result: Result<Void, SecureError>, success: String, url: URL, reveal: Bool) {
        working = false
        switch result {
        case .success:
            status = success
            statusIsError = false
            resultURL = url
            if reveal { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        case .failure(let error):
            status = error.message
            statusIsError = true
            OpLog.shared.add("")
            OpLog.shared.add("RESULT: FAILED")
            OpLog.shared.add(error.message)
            let saved = Self.saveLog(OpLog.shared.text())
            showErrorAlert(error.message, log: saved)
        }
    }

    static func logFolders() -> [URL] {
        var folders = [Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Logs")]
        if let lib = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask).first {
            folders.append(lib.appendingPathComponent("Logs").appendingPathComponent("Secure Folder"))
        }
        return folders
    }

    static func saveLog(_ text: String) -> URL? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd HH-mm-ss"
        let name = "Error \(formatter.string(from: Date())).txt"
        for dir in logFolders() {
            do {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
                let file = uniqueURL(dir: dir, name: (name as NSString).deletingPathExtension, ext: "txt")
                try text.write(to: file, atomically: true, encoding: .utf8)
                return file
            } catch {
                continue
            }
        }
        return nil
    }

    func showErrorAlert(_ message: String, log: URL?) {
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Something went wrong"
        if let log {
            alert.informativeText = message + "\n\nThe full error log was saved here:\n" + log.path
            alert.addButton(withTitle: "OK")
            alert.addButton(withTitle: "Show Log")
            if alert.runModal() == .alertSecondButtonReturn {
                NSWorkspace.shared.activateFileViewerSelecting([log])
            }
        } else {
            alert.informativeText = message + "\n\nThe error log could not be saved."
            alert.addButton(withTitle: "OK")
            alert.runModal()
        }
    }

    func openLogsFolder() {
        for dir in Self.logFolders() where FileManager.default.fileExists(atPath: dir.path) {
            NSWorkspace.shared.open(dir)
            return
        }
        let alert = NSAlert()
        alert.messageText = "No logs yet"
        alert.informativeText = "A Logs folder is made next to the app the first time an error happens."
        alert.runModal()
    }

    nonisolated static func exec(_ path: String, _ args: [String], input: String? = nil) -> ExecResult {
        OpLog.shared.add("$ " + ([path] + args).map { $0.contains(" ") ? "\"\($0)\"" : $0 }.joined(separator: " ") + (input == nil ? "" : "   [password sent privately, not logged]"))
        let process = Process()
        process.executableURL = URL(fileURLWithPath: path)
        process.arguments = args
        let stdin = Pipe()
        let out = Pipe()
        process.standardInput = stdin
        process.standardOutput = out
        process.standardError = out
        do {
            try process.run()
        } catch {
            OpLog.shared.add("  could not start: \(error.localizedDescription)")
            return ExecResult(status: -1, output: error.localizedDescription)
        }
        if let input, let data = input.data(using: .utf8) {
            try? stdin.fileHandleForWriting.write(contentsOf: data)
        }
        try? stdin.fileHandleForWriting.close()
        let data = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let raw = String(data: data, encoding: .utf8) ?? ""
        OpLog.shared.add("  exit code: \(process.terminationStatus)")
        if !raw.isEmpty {
            OpLog.shared.add(raw.split(separator: "\n").map { "  | " + $0 }.joined(separator: "\n"))
        }
        let text = raw
            .split(separator: "\n")
            .filter { !$0.contains("is deprecated") }
            .joined(separator: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return ExecResult(status: process.terminationStatus, output: text)
    }

    nonisolated static func tempMount() -> URL? {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("SecureFolder-" + UUID().uuidString)
        do {
            try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
            return url
        } catch {
            OpLog.shared.add("Could not make temp folder: \(error.localizedDescription)")
            return nil
        }
    }

    nonisolated static func attach(_ image: URL, at mount: URL, password: String, readOnly: Bool) -> ExecResult {
        var args = ["attach", "-stdinpass", "-nobrowse", "-noautoopen", "-mountpoint", mount.path]
        if readOnly { args.append("-readonly") }
        args.append(image.path)
        return exec("/usr/bin/hdiutil", args, input: password)
    }

    @discardableResult
    nonisolated static func detach(_ mount: URL) -> Bool {
        var result = exec("/usr/bin/hdiutil", ["detach", mount.path])
        var tries = 0
        while result.status != 0 && tries < 3 {
            Thread.sleep(forTimeInterval: 1)
            result = exec("/usr/bin/hdiutil", ["detach", tries == 2 ? "-force" : "-quiet", mount.path])
            tries += 1
        }
        if result.status == 0 {
            try? FileManager.default.removeItem(at: mount)
            return true
        }
        return false
    }

    nonisolated static func realPath(_ url: URL) -> String {
        let u = url.standardizedFileURL
        if FileManager.default.fileExists(atPath: u.path) || u.path == "/" {
            return u.resolvingSymlinksInPath().path
        }
        let parent = realPath(u.deletingLastPathComponent())
        return (parent as NSString).appendingPathComponent(u.lastPathComponent)
    }

    nonisolated static func isInside(_ child: URL, _ parent: URL) -> Bool {
        let c = realPath(child)
        let p = realPath(parent)
        return c == p || c.hasPrefix(p.hasSuffix("/") ? p : p + "/")
    }

    nonisolated static func isAttached(_ image: URL) -> Bool {
        let info = exec("/usr/bin/hdiutil", ["info", "-plist"])
        guard let start = info.output.range(of: "<?xml"),
              let data = String(info.output[start.lowerBound...]).data(using: .utf8),
              let plist = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any],
              let images = plist["images"] as? [[String: Any]] else { return false }
        let target = realPath(image)
        return images.contains { entry in
            guard let path = entry["image-path"] as? String else { return false }
            return realPath(URL(fileURLWithPath: path)) == target
        }
    }

    nonisolated static func isJunk(_ name: String) -> Bool {
        let junk: Set<String> = [".fseventsd", ".Spotlight-V100", ".Trashes", ".TemporaryItems", ".DocumentRevisions-V100", ".journal", ".journal_info_block", ".PKInstallSandboxManager-SystemSoftware"]
        return junk.contains(name) || name.contains("HFS+ Private")
    }

    nonisolated static func copyContents(from src: URL, to dest: URL) -> ExecResult {
        let fm = FileManager.default
        do {
            try fm.createDirectory(at: dest, withIntermediateDirectories: true)
            let names = try fm.contentsOfDirectory(atPath: src.path)
            for name in names where !isJunk(name) {
                let r = exec("/usr/bin/ditto", [src.appendingPathComponent(name).path, dest.appendingPathComponent(name).path])
                if r.status != 0 { return r }
            }
            return ExecResult(status: 0, output: "")
        } catch {
            OpLog.shared.add("Copy error: \(error.localizedDescription)")
            return ExecResult(status: -1, output: error.localizedDescription)
        }
    }

    nonisolated static func hideExtension(_ url: URL) {
        var target = url
        var values = URLResourceValues()
        values.hasHiddenExtension = true
        try? target.setResourceValues(values)
    }

    nonisolated static func freeSpaceMB(at url: URL) -> Int? {
        let values = try? url.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey, .volumeAvailableCapacityKey])
        if let important = values?.volumeAvailableCapacityForImportantUsage, important > 0 {
            return Int(important / 1_048_576)
        }
        if let plain = values?.volumeAvailableCapacity {
            return plain / 1_048_576
        }
        return nil
    }

    nonisolated static func sizeMB(_ url: URL) -> Int {
        let du = exec("/usr/bin/du", ["-sm", url.path])
        return Int(du.output.split(whereSeparator: { $0 == "\t" || $0 == " " }).first ?? "") ?? 0
    }

    nonisolated static func checkSpace(needMB: Int, at dir: URL) -> SecureError? {
        guard let free = freeSpaceMB(at: dir) else { return nil }
        OpLog.shared.add("Space check: need about \(needMB) MB, free \(free) MB")
        if free < needMB {
            return SecureError(message: "Not enough free space. About \(needMB) MB is needed but only \(free) MB is free on that drive.")
        }
        return nil
    }

    nonisolated static func volumeName(_ raw: String) -> String {
        var name = raw.replacingOccurrences(of: ":", with: "-").replacingOccurrences(of: "/", with: "-")
        name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.hasPrefix(".") { name = String(name.drop(while: { $0 == "." })) }
        if name.count > 60 { name = String(name.prefix(60)) }
        return name.isEmpty ? "Secure Folder" : name
    }

    nonisolated static func toolsMissing() -> SecureError? {
        for tool in ["/usr/bin/hdiutil", "/usr/bin/ditto", "/usr/bin/du"] where !FileManager.default.isExecutableFile(atPath: tool) {
            return SecureError(message: "This Mac is missing a built-in macOS tool that Secure Folder needs (\(tool)). Please report this with your macOS version.")
        }
        return nil
    }

    nonisolated static func createBlankGrowing(out: URL, password: String, encryption: EncryptionType, fileSystem: FileSystemType, volumeName: String) -> ExecResult {
        exec("/usr/bin/hdiutil", [
            "create",
            "-type", "SPARSEBUNDLE",
            "-encryption", encryption.code,
            "-stdinpass",
            "-size", "8t",
            "-fs", fileSystem.code,
            "-volname", Self.volumeName(volumeName),
            out.path
        ], input: password)
    }

    nonisolated static func runCreateGrowing(folder: URL, out: URL, password: String, encryption: EncryptionType, fileSystem: FileSystemType) -> Result<Void, SecureError> {
        let fm = FileManager.default
        let made = createBlankGrowing(out: out, password: password, encryption: encryption, fileSystem: fileSystem, volumeName: folder.lastPathComponent)
        if made.status != 0 {
            try? fm.removeItem(at: out)
            return .failure(SecureError(message: "Could not make the image: " + made.output))
        }
        guard let mount = tempMount() else {
            try? fm.removeItem(at: out)
            return .failure(SecureError(message: "Could not make a temporary folder."))
        }
        let attached = attach(out, at: mount, password: password, readOnly: false)
        if attached.status != 0 {
            try? fm.removeItem(at: mount)
            try? fm.removeItem(at: out)
            return .failure(SecureError(message: "Could not open the new image: " + attached.output))
        }
        let copy = copyContents(from: folder, to: mount)
        let ejected = detach(mount)
        if copy.status != 0 {
            if ejected { try? fm.removeItem(at: out) }
            return .failure(SecureError(message: "Copy failed: " + copy.output))
        }
        hideExtension(out)
        if !ejected {
            return .failure(SecureError(message: "The image was made, but it could not be ejected. Eject it in Finder before using it."))
        }
        return .success(())
    }

    nonisolated static func runCreate(folder: URL, out: URL, password: String, encryption: EncryptionType, format: ImageFormat, fileSystem: FileSystemType, freeSpace: FreeSpace) -> Result<Void, SecureError> {
        if let missing = toolsMissing() { return .failure(missing) }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &isDir), isDir.boolValue else {
            return .failure(SecureError(message: "The folder no longer exists: \(folder.path). Choose it again."))
        }
        if realPath(folder) == "/" {
            return .failure(SecureError(message: "The whole startup disk cannot be secured. Choose a folder instead."))
        }
        if isInside(out, folder) {
            return .failure(SecureError(message: "The image cannot be saved inside the folder you are securing. Pick another place."))
        }
        if FileManager.default.fileExists(atPath: out.path) {
            if isAttached(out) {
                return .failure(SecureError(message: "The file you chose to replace is open. Eject it in Finder first, then try again."))
            }
            do {
                try FileManager.default.trashItem(at: out, resultingItemURL: nil)
                OpLog.shared.add("Moved the existing file you chose to replace to the Trash: \(out.path)")
            } catch {
                return .failure(SecureError(message: "A file with that name already exists and could not be moved to the Trash: \(error.localizedDescription)"))
            }
        }
        guard FileManager.default.isReadableFile(atPath: folder.path) else {
            return .failure(SecureError(message: "The folder cannot be read. Check its permissions, or give Secure Folder Full Disk Access in System Settings › Privacy & Security."))
        }
        let du = exec("/usr/bin/du", ["-sk", folder.path])
        let kb = Int(du.output.split(whereSeparator: { $0 == "\t" || $0 == " " }).first ?? "") ?? 0
        let folderMB = Double(kb) / 1024.0
        let need = format == .readWrite ? freeSpace.sizeMB(folderMB: folderMB) : Int(folderMB * 1.1) + 64
        if let problem = checkSpace(needMB: need, at: out.deletingLastPathComponent()) {
            return .failure(problem)
        }
        if format == .growing {
            return runCreateGrowing(folder: folder, out: out, password: password, encryption: encryption, fileSystem: fileSystem)
        }
        var args = [
            "create",
            "-encryption", encryption.code,
            "-stdinpass",
            "-srcfolder", folder.path,
            "-volname", volumeName(folder.lastPathComponent),
            "-fs", fileSystem.code,
            "-format", format.code
        ]
        if format == .readWrite {
            args += ["-size", "\(need)m"]
        }
        args += ["-o", out.path]
        let result = exec("/usr/bin/hdiutil", args, input: password)
        if result.status == 0 { return .success(()) }
        try? FileManager.default.removeItem(at: out)
        return .failure(SecureError(message: "Could not make the image: " + (result.output.isEmpty ? "hdiutil exited with code \(result.status)" : result.output)))
    }

    nonisolated static func runShrink(image: URL, password: String) -> Result<String, SecureError> {
        if let missing = toolsMissing() { return .failure(missing) }
        guard FileManager.default.fileExists(atPath: image.path) else {
            return .failure(SecureError(message: "The image no longer exists: \(image.path)"))
        }
        guard image.pathExtension.lowercased() == "sparsebundle" else {
            return .failure(SecureError(message: "Only growing images (.sparsebundle) can be shrunk."))
        }
        if isAttached(image) {
            return .failure(SecureError(message: "This image is open. Eject it in Finder first, then try again."))
        }
        let fm = FileManager.default
        let before = sizeMB(image)
        if let problem = checkSpace(needMB: before + 64, at: image.deletingLastPathComponent()) {
            return .failure(problem)
        }
        let fresh = image.deletingLastPathComponent().appendingPathComponent(".shrinking-" + UUID().uuidString + ".sparsebundle")
        guard let oldMount = tempMount() else {
            return .failure(SecureError(message: "Could not make a temporary folder."))
        }
        guard let newMount = tempMount() else {
            try? fm.removeItem(at: oldMount)
            return .failure(SecureError(message: "Could not make a temporary folder."))
        }
        let oldAttached = attach(image, at: oldMount, password: password, readOnly: true)
        if oldAttached.status != 0 {
            try? fm.removeItem(at: oldMount)
            try? fm.removeItem(at: newMount)
            return .failure(SecureError(message: "Could not open the image. Wrong password? " + oldAttached.output))
        }
        let volumeName = (try? oldMount.resourceValues(forKeys: [.volumeNameKey]).volumeName) ?? image.deletingPathExtension().lastPathComponent
        let made = createBlankGrowing(out: fresh, password: password, encryption: .aes256, fileSystem: .apfs, volumeName: volumeName)
        if made.status != 0 {
            detach(oldMount)
            try? fm.removeItem(at: newMount)
            try? fm.removeItem(at: fresh)
            return .failure(SecureError(message: "Could not make the new image: " + made.output))
        }
        let newAttached = attach(fresh, at: newMount, password: password, readOnly: false)
        if newAttached.status != 0 {
            detach(oldMount)
            try? fm.removeItem(at: newMount)
            try? fm.removeItem(at: fresh)
            return .failure(SecureError(message: "Could not open the new image: " + newAttached.output))
        }
        let copy = copyContents(from: oldMount, to: newMount)
        let newEjected = detach(newMount)
        let oldEjected = detach(oldMount)
        if copy.status != 0 || !newEjected || !oldEjected {
            if newEjected { try? fm.removeItem(at: fresh) }
            let why = copy.status != 0 ? "Copy failed: " + copy.output : "A temporary mount could not be ejected."
            return .failure(SecureError(message: why + " The original is unchanged."))
        }
        do {
            _ = try fm.replaceItemAt(image, withItemAt: fresh)
        } catch {
            try? fm.removeItem(at: fresh)
            return .failure(SecureError(message: "Could not swap in the smaller image, the original is unchanged: \(error.localizedDescription)"))
        }
        hideExtension(image)
        let after = sizeMB(image)
        return .success("Done. Shrunk from \(before) MB to \(after) MB.")
    }

    nonisolated static func runExtract(dmg: URL, password: String, dest: URL) -> Result<Void, SecureError> {
        if let missing = toolsMissing() { return .failure(missing) }
        guard FileManager.default.fileExists(atPath: dmg.path) else {
            return .failure(SecureError(message: "The image no longer exists: \(dmg.path)"))
        }
        if isAttached(dmg) {
            return .failure(SecureError(message: "This image is open. Eject it in Finder first, then try again."))
        }
        guard let mount = tempMount() else {
            return .failure(SecureError(message: "Could not make a temporary folder."))
        }
        let attached = attach(dmg, at: mount, password: password, readOnly: true)
        if attached.status != 0 {
            try? FileManager.default.removeItem(at: mount)
            return .failure(SecureError(message: "Could not open the image. Wrong password? " + attached.output))
        }
        let used = sizeMB(mount)
        if let problem = checkSpace(needMB: used + 64, at: dest.deletingLastPathComponent()) {
            detach(mount)
            return .failure(problem)
        }
        let copy = copyContents(from: mount, to: dest)
        detach(mount)
        if copy.status != 0 {
            return .failure(SecureError(message: "Copy failed: " + copy.output))
        }
        return .success(())
    }

    nonisolated static func runChangePassword(image: URL, old: String, new: String) -> Result<Void, SecureError> {
        if let missing = toolsMissing() { return .failure(missing) }
        guard FileManager.default.fileExists(atPath: image.path) else {
            return .failure(SecureError(message: "The image no longer exists: \(image.path)"))
        }
        if isAttached(image) {
            return .failure(SecureError(message: "This image is open. Eject it in Finder first, then try again."))
        }
        let result = exec("/usr/bin/hdiutil", ["chpass", "-oldstdinpass", "-newstdinpass", image.path], input: old + "\u{0}" + new + "\u{0}")
        if result.status == 0 { return .success(()) }
        return .failure(SecureError(message: "Could not change the password. Is the current password right? " + result.output))
    }
}

final class PasswordFields: ObservableObject {
    @Published var current = ""
    @Published var first = ""
    @Published var second = ""
    @Published var reveal = false
}

enum Strength {
    case weak, okay, strong
    init(_ text: String) {
        var score = 0
        if text.count >= 8 { score += 1 }
        if text.count >= 12 { score += 1 }
        if text.count >= 16 { score += 1 }
        let hasLower = text.rangeOfCharacter(from: .lowercaseLetters) != nil
        let hasUpper = text.rangeOfCharacter(from: .uppercaseLetters) != nil
        if hasLower && hasUpper { score += 1 }
        if text.rangeOfCharacter(from: .decimalDigits) != nil { score += 1 }
        if text.rangeOfCharacter(from: CharacterSet.alphanumerics.inverted) != nil { score += 1 }
        self = score >= 5 ? .strong : (score >= 3 ? .okay : .weak)
    }
    var label: String {
        switch self {
        case .weak: return "Weak"
        case .okay: return "Okay"
        case .strong: return "Strong"
        }
    }
    var color: Color {
        switch self {
        case .weak: return .red
        case .okay: return .orange
        case .strong: return .green
        }
    }
    var level: Int {
        switch self {
        case .weak: return 1
        case .okay: return 2
        case .strong: return 3
        }
    }
}

struct PasswordField: View {
    let placeholder: String
    @Binding var text: String
    let reveal: Bool
    let onSubmit: () -> Void

    var body: some View {
        Group {
            if reveal {
                TextField(placeholder, text: $text)
            } else {
                SecureField(placeholder, text: $text)
            }
        }
        .textFieldStyle(.roundedBorder)
        .onSubmit(onSubmit)
    }
}

struct PasswordSheet: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var fields = PasswordFields()
    let title: String
    let message: String
    let askCurrent: Bool
    let confirmTwice: Bool
    let buttonTitle: String
    let onConfirm: (String, String) -> Void

    var ready: Bool {
        if askCurrent && fields.current.isEmpty { return false }
        if fields.first.isEmpty { return false }
        return confirmTwice ? fields.first == fields.second : true
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .center)
            Text(message)
                .font(.callout)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .multilineTextAlignment(.center)
            if askCurrent {
                PasswordField(placeholder: "Current password", text: $fields.current, reveal: fields.reveal) {}
            }
            PasswordField(placeholder: askCurrent ? "New password" : "Password", text: $fields.first, reveal: fields.reveal) {
                if !confirmTwice { confirm() }
            }
            if confirmTwice {
                PasswordField(placeholder: "Type it again", text: $fields.second, reveal: fields.reveal) { confirm() }
                HStack(spacing: 6) {
                    if !fields.first.isEmpty {
                        let strength = Strength(fields.first)
                        ForEach(1...3, id: \.self) { i in
                            Capsule()
                                .fill(i <= strength.level ? strength.color : Color.gray.opacity(0.25))
                                .frame(width: 28, height: 5)
                        }
                        Text(strength.label)
                            .font(.caption)
                            .foregroundStyle(strength.color)
                    }
                    Spacer()
                    if !fields.second.isEmpty && fields.first != fields.second {
                        Text("The passwords do not match.")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
                .frame(height: 14)
            }
            Toggle("Show password", isOn: $fields.reveal)
                .font(.caption)
            HStack {
                Button("Cancel") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button(buttonTitle) { confirm() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(!ready)
            }
        }
        .padding(22)
        .frame(width: 360)
    }

    func confirm() {
        guard ready else { return }
        let current = fields.current
        let password = fields.first
        fields.current = ""
        fields.first = ""
        fields.second = ""
        dismiss()
        onConfirm(current, password)
    }
}

struct ContentView: View {
    @ObservedObject var model: AppModel
    @AppStorage("theme") private var theme: AppTheme = .black
    @AppStorage("encryption") private var encryption: EncryptionType = .aes256
    @AppStorage("format2") private var format: ImageFormat = .growing
    @AppStorage("fileSystem") private var fileSystem: FileSystemType = .apfs
    @AppStorage("saveLocation") private var saveLocation: SaveLocation = .nextTo
    @AppStorage("freeSpace") private var freeSpace: FreeSpace = .gb1
    @AppStorage("revealWhenDone") private var revealWhenDone = true
    @AppStorage("trashOriginal") private var trashOriginal = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let update = model.update {
                HStack {
                    Spacer()
                    Button {
                        model.installUpdate()
                    } label: {
                        if model.updating {
                            HStack(spacing: 6) {
                                ProgressView().controlSize(.mini)
                                Text("Updating…")
                            }
                        } else {
                            Label("Update to v\(update.version)", systemImage: "arrow.down.circle")
                        }
                    }
                    .controlSize(.small)
                    .buttonStyle(.borderedProminent)
                    .disabled(model.updating || model.working || model.sheet != nil)
                    .help("Download v\(update.version), replace this app and reopen it")
                }
                .padding(.bottom, -8)
            }
            Text("Secure Folder")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .tracking(0.5)
                .frame(maxWidth: .infinity, alignment: .center)
            Divider()
            Text("Choose a folder (or drop one here), press Secure, and type a password twice. The folder is saved as an encrypted image that grows with your files. Double-click it, type the password, and use it like a normal drive. Extract, shrink and change the password from the Extract menu at the top of the screen.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Button("Choose Folder…") { model.chooseFolder() }
                .disabled(model.busy)
                .padding(.top, 6)

            if let folder = model.folder {
                Text(folder.path)
                    .font(.system(.callout, design: .monospaced))
                    .textSelection(.enabled)
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 6).fill(Color.gray.opacity(0.15)))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.gray.opacity(0.3), lineWidth: 1))

                HStack {
                    Button("Secure") { model.sheet = .secure }
                        .disabled(model.busy)
                    Text(format.rawValue + " · " + encryption.code)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if model.working {
                ProgressView().controlSize(.small)
            }

            if !model.status.isEmpty {
                Text(model.status)
                    .font(.callout)
                    .foregroundStyle(model.statusIsError ? .red : .secondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let result = model.resultURL {
                Text(result.path)
                    .font(.system(.caption, design: .monospaced))
                    .textSelection(.enabled)
                Button("Show in Finder") {
                    NSWorkspace.shared.activateFileViewerSelecting([result])
                }
            }
        }
        .padding(20)
        .frame(width: 480, alignment: .topLeading)
        .frame(minHeight: 320, alignment: .topLeading)
        .background(theme.fill, ignoresSafeAreaEdges: .all)
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(Color.accentColor, lineWidth: 3)
                .padding(4)
                .opacity(model.dropTargeted ? 1 : 0)
        )
        .onDrop(of: [UTType.fileURL], isTargeted: $model.dropTargeted) { model.handleDrop($0) }
        .onAppear { theme.apply() }
        .onChange(of: theme) { newValue in newValue.apply() }
        .sheet(item: $model.sheet) { kind in
            switch kind {
            case .secure:
                PasswordSheet(title: "Set a password", message: "Type it twice. If you forget it, the files cannot be recovered.", askCurrent: false, confirmTwice: true, buttonTitle: "Secure") { _, password in
                    model.secure(password: password, encryption: encryption, format: format, fileSystem: fileSystem, location: saveLocation, freeSpace: freeSpace, reveal: revealWhenDone, trashOriginal: trashOriginal)
                }
            case .unlock(let url, let action):
                PasswordSheet(title: "Enter the password", message: url.lastPathComponent, askCurrent: false, confirmTwice: false, buttonTitle: action.title) { _, password in
                    model.runImageAction(action, image: url, password: password, reveal: revealWhenDone)
                }
            case .changePassword(let url):
                PasswordSheet(title: "Change password", message: url.lastPathComponent, askCurrent: true, confirmTwice: true, buttonTitle: "Change") { old, new in
                    model.changePassword(image: url, old: old, new: new)
                }
            }
        }
    }
}

struct SettingsView: View {
    @AppStorage("theme") private var theme: AppTheme = .black
    @AppStorage("encryption") private var encryption: EncryptionType = .aes256
    @AppStorage("format2") private var format: ImageFormat = .growing
    @AppStorage("fileSystem") private var fileSystem: FileSystemType = .apfs
    @AppStorage("saveLocation") private var saveLocation: SaveLocation = .nextTo
    @AppStorage("freeSpace") private var freeSpace: FreeSpace = .gb1
    @AppStorage("revealWhenDone") private var revealWhenDone = true
    @AppStorage("trashOriginal") private var trashOriginal = false

    var body: some View {
        Form {
            Section("Look") {
                Picker("Theme", selection: $theme) {
                    ForEach(AppTheme.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            Section("Image") {
                Picker("Image type", selection: $format) {
                    ForEach(ImageFormat.allCases) { Text($0.rawValue).tag($0) }
                }
                Picker("Encryption", selection: $encryption) {
                    ForEach(EncryptionType.allCases) { Text($0.rawValue).tag($0) }
                }
                Picker("File system", selection: $fileSystem) {
                    ForEach(FileSystemType.allCases) { Text($0.rawValue).tag($0) }
                }
                Picker("Free space (fixed size .dmg only)", selection: $freeSpace) {
                    ForEach(FreeSpace.allCases) { Text($0.rawValue).tag($0) }
                }
                .disabled(format != .readWrite)
            }
            Section("After securing") {
                Picker("Save to", selection: $saveLocation) {
                    ForEach(SaveLocation.allCases) { Text($0.rawValue).tag($0) }
                }
                Toggle("Show in Finder when done", isOn: $revealWhenDone)
                Toggle("Move the original folder to the Trash", isOn: $trashOriginal)
            }
            Section {
                Button("Reset All Settings") {
                    theme = .black
                    encryption = .aes256
                    format = .growing
                    fileSystem = .apfs
                    saveLocation = .nextTo
                    freeSpace = .gb1
                    revealWhenDone = true
                    trashOriginal = false
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 520, height: 520)
        .onAppear { theme.apply() }
        .onChange(of: theme) { newValue in newValue.apply() }
    }
}

struct AppCommands: Commands {
    @ObservedObject var model: AppModel
    @AppStorage("theme") private var theme: AppTheme = .black
    @AppStorage("encryption") private var encryption: EncryptionType = .aes256
    @AppStorage("format2") private var format: ImageFormat = .growing
    @AppStorage("fileSystem") private var fileSystem: FileSystemType = .apfs
    @AppStorage("saveLocation") private var saveLocation: SaveLocation = .nextTo
    @AppStorage("freeSpace") private var freeSpace: FreeSpace = .gb1
    @AppStorage("revealWhenDone") private var revealWhenDone = true
    @AppStorage("trashOriginal") private var trashOriginal = false

    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Choose Folder…") { model.chooseFolder() }
                .keyboardShortcut("o")
                .disabled(model.busy)
            Button("Secure…") { model.sheet = .secure }
                .keyboardShortcut("s")
                .disabled(model.folder == nil || model.busy)
        }
        CommandMenu("Extract") {
            Button("Open Image…") { model.openImage() }
                .keyboardShortcut("o", modifiers: [.command, .shift])
                .disabled(model.busy)
            Divider()
            Button("Extract Image to Folder…") { model.chooseImage(.extract) }
                .keyboardShortcut("e")
                .disabled(model.busy)
            Button("Shrink Growing Image…") { model.chooseImage(.shrink) }
                .keyboardShortcut("r")
                .disabled(model.busy)
            Button("Change Password…") { model.chooseImageForPasswordChange() }
                .keyboardShortcut("p", modifiers: [.command, .shift])
                .disabled(model.busy)
            Divider()
            Button("Open Logs Folder") { model.openLogsFolder() }
        }
        CommandMenu("Options") {
            Menu("Theme") {
                Picker("Theme", selection: $theme) {
                    ForEach(AppTheme.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.inline)
            }
            Menu("Image Type") {
                Picker("Image Type", selection: $format) {
                    ForEach(ImageFormat.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.inline)
            }
            Menu("Encryption") {
                Picker("Encryption", selection: $encryption) {
                    ForEach(EncryptionType.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.inline)
            }
            Menu("File System") {
                Picker("File System", selection: $fileSystem) {
                    ForEach(FileSystemType.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.inline)
            }
            Menu("Free Space (Fixed Size .dmg Only)") {
                Picker("Free Space", selection: $freeSpace) {
                    ForEach(FreeSpace.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.inline)
            }
            Menu("Save To") {
                Picker("Save To", selection: $saveLocation) {
                    ForEach(SaveLocation.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.inline)
            }
            Divider()
            Toggle("Show in Finder When Done", isOn: $revealWhenDone)
            Toggle("Move Original Folder to Trash", isOn: $trashOriginal)
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        signal(SIGPIPE, SIG_IGN)
        let stored = UserDefaults.standard.string(forKey: "theme").flatMap(AppTheme.init(rawValue:)) ?? .black
        stored.apply()
        AppModel.shared.checkForUpdate()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        !AppModel.shared.working
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard AppModel.shared.working && !AppModel.shared.updating else { return .terminateNow }
        let alert = NSAlert()
        alert.messageText = "Secure Folder is still working"
        alert.informativeText = "Quitting now can leave an image half made or still open. Quit anyway?"
        alert.addButton(withTitle: "Keep Working")
        alert.addButton(withTitle: "Quit")
        return alert.runModal() == .alertSecondButtonReturn ? .terminateNow : .terminateCancel
    }
}

@main
struct SecureFolderApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @ObservedObject private var model = AppModel.shared

    var body: some Scene {
        WindowGroup("Secure Folder") {
            ContentView(model: model)
        }
        .windowResizability(.contentSize)
        .commands { AppCommands(model: model) }

        Settings {
            SettingsView()
        }
    }
}
