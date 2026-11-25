// What a panel push should do, given MuteDeck's state. Pure, host-tested
// (tests/run_tests.sh): no hotkeys, no networking.
import Foundation

/// The panel's four pushes, sent as Hyper+I, O, K, L.
enum PanelKey: String, CaseIterable {
    case micOn, micOff, cameraOn, cameraOff
}

/// MuteDeck REST endpoints that toggle (POST).
enum Toggle: String {
    case mute = "/v1/mute"
    case video = "/v1/video"
}

/// The two fields of MuteDeck's GET /v1/status we act on:
/// "active", "inactive" or "disabled".
struct MuteDeckStatus: Equatable {
    let mute: String
    let video: String
}

/// nil unless the JSON has string "mute" and "video" fields.
func parseStatus(_ data: Data) -> MuteDeckStatus? {
    guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let mute = obj["mute"] as? String,
          let video = obj["video"] as? String else { return nil }
    return MuteDeckStatus(mute: mute, video: video)
}

/// The toggle that makes the push true, or nil when it already is or the
/// state is unknown or disabled. Mute "active" means muted; video "active"
/// means the camera is on.
func decide(_ key: PanelKey, _ status: MuteDeckStatus?) -> Toggle? {
    guard let s = status else { return nil }
    switch key {
    case .micOn:     return s.mute == "active" ? .mute : nil
    case .micOff:    return s.mute == "inactive" ? .mute : nil
    case .cameraOn:  return s.video == "inactive" ? .video : nil
    case .cameraOff: return s.video == "active" ? .video : nil
    }
}
