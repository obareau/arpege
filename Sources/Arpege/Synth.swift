import AVFoundation
import AudioToolbox

/// Synthé interne : l'échantillonneur d'Apple chargé avec la banque General MIDI
/// fournie par macOS (gs_instruments.dls), suivi d'une petite réverbe.
final class Synth {
    private let engine = AVAudioEngine()
    private let sampler = AVAudioUnitSampler()
    private let reverb = AVAudioUnitReverb()
    private static let bank = URL(fileURLWithPath:
        "/System/Library/Components/CoreAudio.component/Contents/Resources/gs_instruments.dls")
    private(set) var running = false

    init() {
        engine.attach(sampler)
        engine.attach(reverb)
        engine.connect(sampler, to: reverb, format: nil)
        engine.connect(reverb, to: engine.mainMixerNode, format: nil)
        reverb.loadFactoryPreset(.mediumHall)
        reverb.wetDryMix = 25
        do {
            try engine.start()
            running = true
        } catch {
            NSLog("Arpège : moteur audio indisponible — \(error)")
        }
    }

    func setProgram(_ p: Int) {
        guard FileManager.default.fileExists(atPath: Synth.bank.path) else { return }
        try? sampler.loadSoundBankInstrument(at: Synth.bank, program: UInt8(p),
                                             bankMSB: UInt8(kAUSampler_DefaultMelodicBankMSB),
                                             bankLSB: UInt8(kAUSampler_DefaultBankLSB))
    }

    func setVolume(_ v: Double) { engine.mainMixerNode.outputVolume = Float(v) }
    func setReverb(_ r: Double) { reverb.wetDryMix = Float(r * 100) }

    func noteOn(_ n: Int, _ v: Int) { sampler.startNote(UInt8(n), withVelocity: UInt8(v), onChannel: 0) }
    func noteOff(_ n: Int) { sampler.stopNote(UInt8(n), onChannel: 0) }
    func allOff() { for n in 0..<128 { sampler.stopNote(UInt8(n), onChannel: 0) } }
}
