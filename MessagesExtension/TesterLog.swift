#if TESTER_LOG
import Foundation

/// TestFlight builds only: App Store builds don't define TESTER_LOG, so none of this is in them.
/// Who's testing which build: on each open the app notes a first name, the app's version and
/// build, the phone model and the iOS version, so Abs can match TestFlight's anonymous testers
/// to friends. Nothing else is recorded (no contacts, location, chats or scores), and nothing at
/// all is sent until someone taps Save on the card. Skip sends nothing, then or later.
struct TesterLog {
    /// One row in the log.
    struct Entry: Codable, Equatable {
        var install_id: String
        var session_id: String
        var name: String?
        var app_version: String
        var build: String
        var device_model: String
        var ios_version: String
        var is_debug: Bool
    }

    static let askedKey = "kc.testerAsked"
    static let nameKey = "kc.testerName"
    static let installKey = "kc.testerInstall"
    static let lastKey = "kc.testerLast"

    let defaults: UserDefaults
    var now: () -> Date = Date.init
    /// Opens closer together than this count as one session.
    var sessionGap: TimeInterval = 10 * 60

    /// A random id for this install, so one phone's rows group together even if the name changes.
    var installID: String {
        if let id = defaults.string(forKey: Self.installKey) { return id }
        let id = UUID().uuidString
        defaults.set(id, forKey: Self.installKey)
        return id
    }

    /// True until the name question has been answered or skipped, on new and existing installs alike.
    var needsName: Bool { !defaults.bool(forKey: Self.askedKey) }

    var name: String? { Self.clean(defaults.string(forKey: Self.nameKey)) }

    /// Saves the answer to the name question. Skipping (nil or blank) counts as answered, and as a no.
    func answer(_ raw: String?) {
        defaults.set(Self.clean(raw), forKey: Self.nameKey)
        defaults.set(true, forKey: Self.askedKey)
    }

    /// One name for both: once someone has said yes, renaming themselves updates the log too.
    /// Having a name on scores is not a yes: they still see the card, and a skip stays a skip.
    func follow(chatName: String) {
        guard name != nil, let n = Self.clean(chatName) else { return }
        answer(n)
    }

    static func clean(_ raw: String?) -> String? {
        let t = (raw ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : String(t.prefix(40))
    }

    /// The row to send for an app open, or nil when the name question is waiting or was skipped, or the
    /// last row was sent less than `sessionGap` ago from this same build (same session).
    /// `force` sends right after the name question is answered.
    func entryForOpen(version: String, build: String, device: String, os: String, debug: Bool, force: Bool = false) -> Entry? {
        guard !needsName, let name else { return nil }
        let t = now()
        if !force, let last = defaults.dictionary(forKey: Self.lastKey),
           last["build"] as? String == build, let at = last["at"] as? Double,
           t.timeIntervalSince1970 - at < sessionGap {
            return nil
        }
        defaults.set(["build": build, "at": t.timeIntervalSince1970], forKey: Self.lastKey)
        return Entry(install_id: installID, session_id: UUID().uuidString, name: name,
                     app_version: String(version.prefix(20)), build: String(build.prefix(20)),
                     device_model: String(device.prefix(40)), ios_version: String(os.prefix(20)), is_debug: debug)
    }

    // MARK: - This phone

    static var appVersion: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?" }
    static var appBuild: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?" }

    /// The hardware model id, e.g. "iPhone17,1" (the simulator reports the phone it imitates).
    static var deviceModel: String {
        if let sim = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return sim + " (Simulator)" }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    static var osVersion: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return v.patchVersion == 0 ? "\(v.majorVersion).\(v.minorVersion)" : "\(v.majorVersion).\(v.minorVersion).\(v.patchVersion)"
    }
}

/// Where the log goes: an insert-only table (the app can add rows but can't read any back).
enum TesterLogSink {
    /// The daily-doodle Supabase project's doodle_tester_log table. Empty turns sending off.
    static let endpoint = "https://osucbdoaguhvdlsgmpau.supabase.co/rest/v1/doodle_tester_log"
    /// A publishable (client-side) key, safe to ship in the app.
    static let apiKey = "sb_publishable_UunUByr579DOGO7K_0jZNw_uu-aaz7Z" // gitleaks:allow (publishable client key, public by design)

    static func request(for entry: TesterLog.Entry) -> URLRequest? {
        guard !endpoint.isEmpty, !apiKey.isEmpty, let url = URL(string: endpoint),
              let body = try? JSONEncoder().encode(entry) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.httpBody = body
        req.timeoutInterval = 15
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(apiKey, forHTTPHeaderField: "apikey")
        req.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        return req
    }

    /// Fire and forget: a failed send never gets in the way of playing.
    static func send(_ entry: TesterLog.Entry, done: @escaping @Sendable (Int?) -> Void = { _ in }) {
        guard let req = request(for: entry) else { done(nil); return }
        URLSession.shared.dataTask(with: req) { _, response, _ in
            done((response as? HTTPURLResponse)?.statusCode)
        }.resume()
    }
}
#endif
