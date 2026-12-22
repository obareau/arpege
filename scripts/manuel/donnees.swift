// Données et captures du manuel : compilé avec les sources de l'app par faire_manuel.sh.
import AppKit
import SwiftUI
let app = NSApplication.shared; app.setActivationPolicy(.prohibited)
let out = CommandLine.arguments[1]
// Données
var root: [String: Any] = [:]
root["styles"] = Library.styles.map { st in
  ["name": st.name, "about": st.about, "motifs": Library.everything.filter { $0.style == st.name }.map { l -> [String: Any] in
    let p = Library.pattern(l)
    return ["name": l.name, "about": l.about, "pas": p.length, "rate": l.rate.rawValue, "bpm": Int(l.bpm),
            "timbre": Presets.programs.first { $0.0 == l.program }?.1 ?? "?", "oct": l.octaves, "dir": l.direction.rawValue,
            "lanes": [p.lanes.vel, p.lanes.gate, p.lanes.prob, p.lanes.ratchet],
            "notes": (0..<p.length).map { p.steps[$0].on ? p.steps[$0].note as Any : NSNull() }] as [String: Any]
  }] as [String: Any]
}
root["scales"] = Scales.families.map { f in ["name": f.0, "list": f.1.map { ["name": $0.1, "steps": $0.2] as [String: Any] }] as [String: Any] }
root["orders"] = ChordOrder.families.map { f in ["name": f.0, "list": f.1.map { ["name": $0.label, "ex": $0.example, "help": $0.help] }] as [String: Any] }
root["timbres"] = Presets.programs.map(\.1)
root["mesures"] = Settings.signaturePresets.map { $0.map { "\($0.0)/\($0.1)" } }
try! JSONSerialization.data(withJSONObject: root, options: [.sortedKeys, .prettyPrinted]).write(to: URL(fileURLWithPath: out + "/data.json"))
// Captures
let store = Store()
func shot<V: View>(_ view: V, _ w: CGFloat, _ h: CGFloat, _ name: String) {
  let v = NSHostingView(rootView: view.frame(width: w, height: h))
  v.appearance = NSAppearance(named: .darkAqua); v.frame = NSRect(x: 0, y: 0, width: w, height: h)
  let win = NSWindow(contentRect: v.frame, styleMask: [.borderless], backing: .buffered, defer: false); win.contentView = v
  v.layoutSubtreeIfNeeded(); RunLoop.main.run(until: Date().addingTimeInterval(0.6))
  let r = v.bitmapImageRepForCachingDisplay(in: v.bounds)!; v.cacheDisplay(in: v.bounds, to: r)
  try! r.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out + "/" + name + ".png"))
}
let l = store.live
store.patterns = Presets.patterns; store.settings = Settings()   // pas l'état laissé par la génération précédente
// Les aiguilles vivent : une capture les prend en plein jeu.
let beat = Timer(timeInterval: 0.05, repeats: true) { _ in if l.playing { store.synth.meter.hit(-9); store.seq.meter.hit(96) } }
RunLoop.main.add(beat, forMode: .common)
store.settings.chain = [0, 0, 1, 4]
var p = Pattern(name: "Dérive", notes: [0,7,12,3,0,7,10,12,0,7,12,3,0,5,7,10])
for (i,v) in [122,60,85,50,100].enumerated() { p.steps[i].vel = v }
for (i,g) in [0.3,0.9,0.4,0.6,0.25,0.8,0.5].enumerated() { p.steps[i].gate = g }
p.lanes.vel = 5; p.lanes.gate = 7
p.steps[3].cond = .c22; p.steps[7].cond = .c34; p.steps[11].cond = .fill; p.steps[13].cond = .c44; p.steps[14].ratchet = 3
p.steps[5].prob = 0.5; p.steps[8].link = .glide; p.steps[2].link = .tie; p.steps[3].note = 12; p.steps[3].cond = .always; p.steps[4].cond = .c22
store.patterns[0] = p
l.playing = true; l.pattern = 0; l.step = 6; l.loop = 2; l.played = 38; l.root = 57; l.held = [57]; l.sounding = 67
shot(ContentView(store: store), 1280, 1080, "ecran")
l.playing = false; l.step = -1; l.held = [60,64,67]; l.root = 60; l.chord = [60,64,67]; l.sounding = nil
store.settings.chain = []; store.settings.playMode = .chord; store.settings.chordGrid = .degrees
var q = Pattern(name: "Degrés", notes: [0,1,2,3,2,1,4,nil,0,2,1,3,5,nil,3,2]); q.steps[6].prob = 0.5
store.patterns[0] = q
shot(ContentView(store: store), 1280, 840, "accord")
store.load(Library.everything.first { $0.name == "Boule à facettes" }!)
shot(LibraryPicker(store: store).panel.preferredColorScheme(.dark), 800, 600, "biblio")
