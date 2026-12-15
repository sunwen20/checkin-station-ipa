import UIKit

struct InstalledApp: Identifiable {
    let id: String
    let name: String
}

final class AppLauncher {
    private static var idCache: Set<String>? = nil
    private static var listCache: [InstalledApp]? = nil

    static func workspace() -> NSObject? {
        guard let cls = NSClassFromString("LSApplicationWorkspace") as? NSObject.Type else { return nil }
        let sel = NSSelectorFromString("defaultWorkspace")
        guard cls.responds(to: sel) else { return nil }
        return cls.perform(sel)?.takeUnretainedValue() as? NSObject
    }

    static func launch(bundleId: String) -> Bool {
        guard let ws = workspace() else { return false }
        let sel = NSSelectorFromString("openApplicationWithBundleID:")
        guard ws.responds(to: sel) else { return false }
        _ = ws.perform(sel, with: bundleId)
        return true
    }

    static func installed() -> [InstalledApp] {
        if let c = listCache { return c }
        var out: [InstalledApp] = []
        if let ws = workspace() {
            let sel = NSSelectorFromString("allInstalledApplications")
            if ws.responds(to: sel),
               let arr = ws.perform(sel)?.takeUnretainedValue() as? [NSObject] {
                for p in arr {
                    let bid = (p.value(forKey: "bundleIdentifier") as? String) ?? ""
                    if bid.isEmpty || bid.hasPrefix("com.apple.") { continue }
                    if bid.hasPrefix("com.local.checkinstation") { continue }
                    let name = (p.value(forKey: "localizedName") as? String) ?? bid
                    out.append(InstalledApp(id: bid, name: name))
                }
            }
        }
        out.sort { $0.name < $1.name }
        listCache = out
        idCache = Set(out.map { $0.id })
        return out
    }

    static func installedIds() -> Set<String> {
        if let c = idCache { return c }
        _ = installed()
        return idCache ?? []
    }
}
