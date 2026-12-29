#if TESTER_LOG
import Foundation

/// TestFlight builds only: App Store builds don't define TESTER_LOG, so none of this is in them.
/// Who's testing which build: on each open the app notes a first name, the app's version and
/// build, the phone model and the iOS version, so Abs can match TestFlight's anonymous testers
/// to friends. `DebugLog` (below) adds what happened in the app: games opened, scores read,
/// errors, and the share text of a score the app couldn't read. No contacts, location or chat
/// messages, and nothing at all is sent until someone taps Save on the card. Skip sends nothing,
/// then or later.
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
    /// Which version of the card was answered. 2 added the debug log, so anyone who said yes
    /// to version 1 sees the card once more (a skip stays a skip).
    static let consentKey = "kc.testerConsent"
    static let consentVersion = 2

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
    var needsName: Bool {
        guard defaults.bool(forKey: Self.askedKey) else { return true }
        return name != nil && defaults.integer(forKey: Self.consentKey) < Self.consentVersion
    }

    /// Answered the card with Save (the current version of it): the debug log may send.
    var saidYes: Bool { !needsName && name != nil }

    var name: String? { Self.clean(defaults.string(forKey: Self.nameKey)) }

    /// Saves the answer to the name question. Skipping (nil or blank) counts as answered, and as a no.
    func answer(_ raw: String?) {
        defaults.set(Self.clean(raw), forKey: Self.nameKey)
        defaults.set(true, forKey: Self.askedKey)
        defaults.set(Self.consentVersion, forKey: Self.consentKey)
    }

    /// One name for both: once someone has said yes, renaming themselves updates the log too.
    /// Having a name on scores is not a yes: they still see the card, and a skip stays a skip.
    func follow(chatName: String) {
        // A yes to the current card, not just an old name: a name alone mustn't stand in for consent.
        guard saidYes, let n = Self.clean(chatName) else { return }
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

// MARK: - Debug log

/// What happened in the app, for finding bugs (above all, scores the app couldn't read) and for
/// seeing which games get played. Same rules as the tester log: TestFlight builds only, nothing
/// leaves the phone before Save on the card, and Skip throws away anything noted before it.
final class DebugLog: @unchecked Sendable {
    enum Kind: String, Codable { case event, error }

    /// One row in doodle_debug_log. Every key is always written (null when empty), as the
    /// database takes a batch of rows only when they all have the same keys.
    struct Event: Encodable, Equatable {
        var install_id: String
        var session_id: String
        var at: String
        var app_version: String
        var build: String
        var kind: Kind
        var event: String
        var game: String?
        var detail: String?
        var is_debug: Bool

        func encode(to encoder: Encoder) throws {
            var c = encoder.container(keyedBy: CodingKeys.self)
            try c.encode(install_id, forKey: .install_id)
            try c.encode(session_id, forKey: .session_id)
            try c.encode(at, forKey: .at)
            try c.encode(app_version, forKey: .app_version)
            try c.encode(build, forKey: .build)
            try c.encode(kind, forKey: .kind)
            try c.encode(event, forKey: .event)
            try c.encode(game, forKey: .game)
            try c.encode(detail, forKey: .detail)
            try c.encode(is_debug, forKey: .is_debug)
        }
        enum CodingKeys: String, CodingKey {
            case install_id, session_id, at, app_version, build, kind, event, game, detail, is_debug
        }
    }

    static let dayKey = "kc.debugDay"
    static let countKey = "kc.debugCount"
    /// Keeps a runaway loop from filling the free database: rows per phone per day.
    static let maxPerDay = 300
    /// Rows kept while the card hasn't been answered yet.
    static let maxWaiting = 50
    static let maxDetail = 1000

    let tester: TesterLog
    var now: () -> Date
    let version: String
    let build: String
    let debug: Bool
    let sessionID = UUID().uuidString
    private(set) var pending: [Event] = []
    private let lock = NSLock()

    init(tester: TesterLog, version: String, build: String, debug: Bool, now: @escaping () -> Date = Date.init) {
        self.tester = tester
        self.version = String(version.prefix(20))
        self.build = String(build.prefix(20))
        self.debug = debug
        self.now = now
    }

    /// Notes one thing that happened. Returns false when it was dropped (a skip, or today's cap).
    @discardableResult
    func record(_ kind: Kind, _ event: String, game: String? = nil, detail: String? = nil) -> Bool {
        lock.lock(); defer { lock.unlock() }
        let d = tester.defaults
        let waiting = tester.needsName
        if !waiting && !tester.saidYes { pending.removeAll(); return false }
        if waiting && pending.count >= Self.maxWaiting { return false }
        let day = Self.dayString(now())
        if d.string(forKey: Self.dayKey) != day { d.set(day, forKey: Self.dayKey); d.set(0, forKey: Self.countKey) }
        let count = d.integer(forKey: Self.countKey)
        guard count < Self.maxPerDay else { return false }
        d.set(count + 1, forKey: Self.countKey)
        pending.append(Event(install_id: tester.installID, session_id: sessionID,
                             at: ISO8601DateFormatter().string(from: now()),
                             app_version: version, build: build, kind: kind,
                             event: String(event.prefix(40)),
                             game: game.map { String($0.prefix(80)) },
                             detail: detail.map { String($0.prefix(Self.maxDetail)) },
                             is_debug: debug))
        return true
    }

    /// The rows ready to send, taken off the queue. Empty until the card is answered with Save;
    /// a skip empties the queue for good.
    func takeBatch() -> [Event] {
        lock.lock(); defer { lock.unlock() }
        if tester.needsName { return [] }
        let batch = tester.saidYes ? pending : []
        pending.removeAll()
        return batch
    }

    var waitingCount: Int { lock.lock(); defer { lock.unlock() }; return pending.count }

    static func dayString(_ date: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = TimeZone(identifier: "UTC")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: date)
    }

    // MARK: Sending

    /// The daily-doodle Supabase project's doodle_debug_log table (insert-only, like the tester log).
    static let endpoint = "https://osucbdoaguhvdlsgmpau.supabase.co/rest/v1/doodle_debug_log"

    static func request(for batch: [Event]) -> URLRequest? {
        guard !batch.isEmpty, !endpoint.isEmpty, let url = URL(string: endpoint),
              let body = try? JSONEncoder().encode(batch) else { return nil }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.httpBody = body
        req.timeoutInterval = 15
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue(TesterLogSink.apiKey, forHTTPHeaderField: "apikey")
        req.setValue("return=minimal", forHTTPHeaderField: "Prefer")
        return req
    }

    // MARK: The app's one log

    static let shared = DebugLog(tester: TesterLog(defaults: .standard), version: TesterLog.appVersion,
                                 build: TesterLog.appBuild, debug: isDebugBuild)
    private static var isDebugBuild: Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
    private var flushScheduled = false

    /// Sends what's waiting a few seconds from now, so a burst of events goes as one request.
    func scheduleFlush(after seconds: Double = 5) {
        lock.lock()
        let already = flushScheduled
        flushScheduled = true
        lock.unlock()
        guard !already else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [self] in
            lock.lock(); flushScheduled = false; lock.unlock()
            flush()
        }
    }

    /// Fire and forget: a failed send is dropped, and never gets in the way of playing.
    func flush() {
        let batch = takeBatch()
        guard let req = Self.request(for: batch) else { return }
        URLSession.shared.dataTask(with: req).resume()
    }
}

/// Call sites use this everywhere; in App Store builds it does nothing and builds no text.
enum Debug {
    static func event(_ name: String, game: String? = nil, _ detail: @autoclosure () -> String? = nil) {
        if DebugLog.shared.record(.event, name, game: game, detail: detail()) { DebugLog.shared.scheduleFlush() }
    }
    static func error(_ name: String, game: String? = nil, _ detail: @autoclosure () -> String? = nil) {
        if DebugLog.shared.record(.error, name, game: game, detail: detail()) { DebugLog.shared.scheduleFlush(after: 1) }
    }
    /// Sends now (the app is going away).
    static func flush() { DebugLog.shared.flush() }
}
#else
/// App Store builds: no debug log. These do nothing, and the text passed in is never built.
enum Debug {
    @inline(__always) static func event(_ name: String, game: String? = nil, _ detail: @autoclosure () -> String? = nil) {}
    @inline(__always) static func error(_ name: String, game: String? = nil, _ detail: @autoclosure () -> String? = nil) {}
    @inline(__always) static func flush() {}
}
#endif
