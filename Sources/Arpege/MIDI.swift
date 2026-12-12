import CoreMIDI
import Foundation

/// Entrées / sorties CoreMIDI.
/// - entrée : toutes les sources (ou une seule), on n'écoute que les notes
/// - sortie : une source virtuelle « Arpège » toujours publiée (visible dans
///   Ableton, Logic…) + éventuellement une destination choisie (synthé externe)
final class MIDIIO {
    struct Endpoint: Hashable { let name: String; let ref: MIDIEndpointRef }

    private var client = MIDIClientRef()
    private var inPort = MIDIPortRef()
    private var outPort = MIDIPortRef()
    private var virtualSource = MIDIEndpointRef()
    private var connected: [MIDIEndpointRef] = []
    private var dest: MIDIEndpointRef = 0
    private let lock = NSLock()

    /// (statut, note, vélocité) — appelé sur le fil CoreMIDI.
    var onMessage: ((UInt8, UInt8, UInt8) -> Void)?
    /// Messages temps réel (horloge F8, start FA, continue FB, stop FC) — fil CoreMIDI.
    var onRealtime: ((UInt8) -> Void)?
    /// Les ports ont changé (branchement / débranchement).
    var onSetupChanged: (() -> Void)?

    static let virtualName = "Arpège"

    init() {
        MIDIClientCreateWithBlock("Arpège" as CFString, &client) { [weak self] notif in
            if notif.pointee.messageID == .msgSetupChanged {
                DispatchQueue.main.async { self?.onSetupChanged?() }
            }
        }
        MIDISourceCreateWithProtocol(client, MIDIIO.virtualName as CFString, ._1_0, &virtualSource)
        MIDIOutputPortCreate(client, "Arpège sortie" as CFString, &outPort)
        MIDIInputPortCreateWithProtocol(client, "Arpège entrée" as CFString, ._1_0, &inPort) { [weak self] list, _ in
            self?.parse(list)
        }
    }

    // MARK: - Liste des ports

    static func sources() -> [Endpoint] {
        (0..<MIDIGetNumberOfSources()).compactMap { i in
            let e = MIDIGetSource(i)
            let n = name(e)
            return n == virtualName ? nil : Endpoint(name: n, ref: e)
        }
    }

    static func destinations() -> [Endpoint] {
        (0..<MIDIGetNumberOfDestinations()).map { i in
            let e = MIDIGetDestination(i)
            return Endpoint(name: name(e), ref: e)
        }
    }

    static func name(_ e: MIDIEndpointRef) -> String {
        var s: Unmanaged<CFString>?
        MIDIObjectGetStringProperty(e, kMIDIPropertyDisplayName, &s)
        return (s?.takeRetainedValue() as String?) ?? "?"
    }

    /// "" = toutes les sources.
    func listen(to sourceName: String) {
        for e in connected { MIDIPortDisconnectSource(inPort, e) }
        connected = []
        for s in MIDIIO.sources() where sourceName.isEmpty || s.name == sourceName {
            MIDIPortConnectSource(inPort, s.ref, nil)
            connected.append(s.ref)
        }
    }

    func sendTo(_ destName: String) {
        lock.lock(); defer { lock.unlock() }
        dest = MIDIIO.destinations().first { $0.name == destName }?.ref ?? 0
    }

    // MARK: - Réception (UMP MIDI 1.0)

    private func parse(_ list: UnsafePointer<MIDIEventList>) {
        for packet in list.unsafeSequence() {
            let count = Int(packet.pointee.wordCount)
            withUnsafeBytes(of: packet.pointee.words) { raw in
                let words = raw.bindMemory(to: UInt32.self)
                for i in 0..<min(count, words.count) {
                    let w = words[i]
                    if w >> 28 == 0x1 {                       // système (temps réel)
                        let st = UInt8((w >> 16) & 0xFF)
                        if st >= 0xF8 { onRealtime?(st) }
                        continue
                    }
                    guard w >> 28 == 0x2 else { continue }   // voix de canal MIDI 1.0
                    let status = UInt8((w >> 16) & 0xFF)
                    let d1 = UInt8((w >> 8) & 0x7F), d2 = UInt8(w & 0x7F)
                    onMessage?(status, d1, d2)
                }
            }
        }
    }

    // MARK: - Émission

    func send(_ status: UInt8, _ d1: UInt8, _ d2: UInt8) {
        sendWord((0x2 << 28) | (UInt32(status) << 16) | (UInt32(d1) << 8) | UInt32(d2))
    }

    /// Horloge F8, start FA, continue FB, stop FC.
    func sendRealtime(_ status: UInt8) {
        sendWord((0x1 << 28) | (UInt32(status) << 16))
    }

    private func sendWord(_ word: UInt32) {
        var list = MIDIEventList()
        let pkt = MIDIEventListInit(&list, ._1_0)
        var w = word
        _ = MIDIEventListAdd(&list, MemoryLayout<MIDIEventList>.size, pkt, 0, 1, &w)
        MIDIReceivedEventList(virtualSource, &list)
        lock.lock(); let d = dest; lock.unlock()
        if d != 0 { MIDISendEventList(outPort, d, &list) }
    }

    func allNotesOff(channel: Int) {
        let ch = UInt8((channel - 1) & 0x0F)
        send(0xB0 | ch, 123, 0)
    }
}
