import Foundation

/// Ce que montre une aiguille : elle monte d'un coup et retombe à vitesse
/// constante. Écrit depuis le fil audio ou MIDI, lu par l'interface.
final class Meter: ObservableObject {
    /// Vrai tant que l'aiguille a quelque chose à montrer : au repos, plus rien ne se redessine.
    @Published private(set) var awake = false

    let floor: Double
    private let fall: Double                   // par seconde
    private var marks: [(t: Double, v: Double)] = []
    private var stirring = false
    private let lock = NSLock()

    init(floor: Double, fall: Double) { self.floor = floor; self.fall = fall }

    static var now: Double { ProcessInfo.processInfo.systemUptime }

    func hit(_ v: Double, at t: Double = Meter.now) {
        guard v > floor else { return }
        lock.lock()
        marks.removeAll { t - $0.t > 4 }
        marks.append((t, v))
        let wake = !stirring
        stirring = true
        lock.unlock()
        if wake { DispatchQueue.main.async { [weak self] in self?.awake = true; self?.settle() } }
    }

    func level(at t: Double = Meter.now) -> Double {
        lock.lock(); defer { lock.unlock() }
        return marks.reduce(floor) { $1.t <= t ? max($0, $1.v - (t - $1.t) * fall) : $0 }
    }

    private func settle() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            guard let self else { return }
            let t = Meter.now
            self.lock.lock()
            let quiet = self.marks.allSatisfy { $0.t <= t && $0.v - (t - $0.t) * self.fall <= self.floor }
            if quiet { self.marks = []; self.stirring = false }
            self.lock.unlock()
            if quiet { self.awake = false } else { self.settle() }
        }
    }

    /// Place de l'aiguille (0…1) : −60 dB à gauche, 0 à droite, le haut de l'échelle étalé.
    static func dbPlace(_ db: Double) -> Double { pow(max(0, min(1, (db + 60) / 60)), 1.8) }
    static func velPlace(_ v: Double) -> Double { max(0, min(1, v / 127)) }

    /// Crêtes d'un bloc audio en tranches : l'aiguille avance à chaque image, pas une fois par bloc.
    static func slices(_ count: Int, _ slice: Int) -> [Range<Int>] {
        stride(from: 0, to: count, by: max(1, slice)).map { $0..<min(count, $0 + max(1, slice)) }
    }
}
