// ApolloHelper: turns the Apollo panel's Hyper+I/O/K/L into exact mic on/off and
// camera on/off through MuteDeck's local REST API. MuteDeck only has toggle
// hotkeys, so each push reads MuteDeck's state first and toggles only when needed.
//
//   apollo-helper                 run (LaunchAgent), registering the four hotkeys
//   apollo-helper --once micOn    one decision for one key, then exit (testing)
//
// Hotkeys use Carbon RegisterEventHotKey: no Accessibility or Input Monitoring
// permission. Presses are handled one at a time, each with a fresh status.

import AppKit
import Carbon.HIToolbox
import Foundation

let apiBase = URL(string: "http://127.0.0.1:3491")!
let timeout: TimeInterval = 2

func log(_ msg: String) {
    let f = DateFormatter()
    f.dateFormat = "yyyy-MM-dd HH:mm:ss"
    print("\(f.string(from: Date())) \(msg)")
    fflush(stdout)
}

// MARK: - MuteDeck API (synchronous; only ever called on the serial queue)

enum APIError: Error, CustomStringConvertible {
    case transport(String), http(Int), badStatus
    var description: String {
        switch self {
        case .transport(let m): return m
        case .http(let c): return "HTTP \(c)"
        case .badStatus: return "unreadable status"
        }
    }
}

func request(_ method: String, _ path: String) -> Result<Data, APIError> {
    var req = URLRequest(url: apiBase.appendingPathComponent(path), timeoutInterval: timeout)
    req.httpMethod = method
    let done = DispatchSemaphore(value: 0)
    var result: Result<Data, APIError> = .failure(.transport("no response"))
    URLSession.shared.dataTask(with: req) { data, resp, err in
        if let err = err {
            result = .failure(.transport(err.localizedDescription))
        } else if let code = (resp as? HTTPURLResponse)?.statusCode, code != 200 {
            result = .failure(.http(code))
        } else {
            result = .success(data ?? Data())
        }
        done.signal()
    }.resume()
    done.wait()
    return result
}

/// Read status, decide, toggle if needed. Returns the log line.
func handle(_ key: PanelKey) -> String {
    let status: MuteDeckStatus
    switch request("GET", "/v1/status") {
    case .failure(let e):
        return "\(key.rawValue): MuteDeck unreachable: \(e), no change"
    case .success(let data):
        guard let s = parseStatus(data) else { return "\(key.rawValue): \(APIError.badStatus), no change" }
        status = s
    }
    let seen = "mute=\(status.mute) video=\(status.video)"
    guard let toggle = decide(key, status) else { return "\(key.rawValue): \(seen) → no change" }
    switch request("POST", toggle.rawValue) {
    case .failure(let e): return "\(key.rawValue): \(seen) → toggle \(toggle) failed: \(e)"
    case .success: return "\(key.rawValue): \(seen) → toggled \(toggle)"
    }
}

// MARK: - --once

let args = CommandLine.arguments
if args.count == 3, args[1] == "--once" {
    guard let key = PanelKey(rawValue: args[2]) else {
        print("usage: apollo-helper --once micOn|micOff|cameraOn|cameraOff")
        exit(2)
    }
    log(handle(key))
    exit(0)
}

// MARK: - Hotkeys

let queue = DispatchQueue(label: "local.apollo-helper.presses")   // serial: one press at a time
let hotkeys: [(PanelKey, String, Int)] = [
    (.micOn, "Hyper+I", kVK_ANSI_I),
    (.micOff, "Hyper+O", kVK_ANSI_O),
    (.cameraOn, "Hyper+K", kVK_ANSI_K),
    (.cameraOff, "Hyper+L", kVK_ANSI_L),
]
let signature: OSType = 0x4150_4C4F   // 'APLO'

var eventSpec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
InstallEventHandler(GetApplicationEventTarget(), { _, event, _ -> OSStatus in
    var id = EventHotKeyID()
    GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                      nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
    let index = Int(id.id)
    guard id.signature == signature, hotkeys.indices.contains(index) else { return OSStatus(eventNotHandledErr) }
    let key = hotkeys[index].0
    queue.async { log(handle(key)) }
    return noErr
}, 1, &eventSpec, nil, nil)

let hyper = UInt32(cmdKey | controlKey | optionKey | shiftKey)
var refs: [EventHotKeyRef?] = []
for (i, (_, name, code)) in hotkeys.enumerated() {
    var ref: EventHotKeyRef?
    let err = RegisterEventHotKey(UInt32(code), hyper, EventHotKeyID(signature: signature, id: UInt32(i)),
                                  GetApplicationEventTarget(), 0, &ref)
    if err == noErr {
        log("registered \(name)")
        refs.append(ref)
    } else {
        log("could not register \(name) (error \(err)); is another app using it? (MuteDeck's own mute hotkey?)")
    }
}

log("ApolloHelper running; MuteDeck API \(apiBase.absoluteString)")
let app = NSApplication.shared
app.setActivationPolicy(.prohibited)
app.run()
