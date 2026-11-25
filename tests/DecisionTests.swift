// Host tests for Decision.swift. Run: tests/run_tests.sh
import Foundation

func status(_ mute: String, _ video: String) -> MuteDeckStatus { MuteDeckStatus(mute: mute, video: video) }

func micOnWhenMuted() { precondition(decide(.micOn, status("active", "inactive")) == .mute, "micOn when muted") }
func micOnWhenLive() { precondition(decide(.micOn, status("inactive", "inactive")) == nil, "micOn when live") }
func micOffWhenLive() { precondition(decide(.micOff, status("inactive", "inactive")) == .mute, "micOff when live") }
func micOffWhenMuted() { precondition(decide(.micOff, status("active", "inactive")) == nil, "micOff when muted") }
func cameraOnOff() {
    precondition(decide(.cameraOn, status("inactive", "inactive")) == .video, "cameraOn when off")
    precondition(decide(.cameraOn, status("inactive", "active")) == nil, "cameraOn when on")
    precondition(decide(.cameraOff, status("inactive", "active")) == .video, "cameraOff when on")
    precondition(decide(.cameraOff, status("inactive", "inactive")) == nil, "cameraOff when off")
}
func disabledDoesNothing() {
    for k in [PanelKey.micOn, .micOff, .cameraOn, .cameraOff] {
        precondition(decide(k, status("disabled", "disabled")) == nil, "disabled \(k)")
    }
}
func unknownStatusDoesNothing() {
    for k in [PanelKey.micOn, .micOff, .cameraOn, .cameraOff] {
        precondition(decide(k, nil) == nil, "nil status \(k)")
    }
}
func parsesRealStatus() {
    let json = #"{"call":"inactive","control":"system","mute":"inactive","record":"disabled","share":"disabled","status":200,"teams_api":"disabled","version":"4.14","video":"disabled"}"#
    precondition(parseStatus(Data(json.utf8)) == status("inactive", "disabled"), "real status")
}
func rejectsBadJSON() {
    precondition(parseStatus(Data(#"{"mute":"active"}"#.utf8)) == nil, "missing video")
    precondition(parseStatus(Data("<html>".utf8)) == nil, "html")
    precondition(parseStatus(Data()) == nil, "empty")
    precondition(parseStatus(Data(#"{"mute":1,"video":"active"}"#.utf8)) == nil, "non-string mute")
}

micOnWhenMuted(); micOnWhenLive(); micOffWhenLive(); micOffWhenMuted(); cameraOnOff()
disabledDoesNothing(); unknownStatusDoesNothing(); parsesRealStatus(); rejectsBadJSON()
print("all decision tests passed")
