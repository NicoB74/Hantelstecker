import Foundation

public struct PlateSpec: Identifiable, Equatable {
    public let w: Double
    public let colorHex: String
    public let labelColorHex: String
    public var id: Double { w }
}

public let plates: [PlateSpec] = [
    PlateSpec(w: 25,   colorHex: "#d32f2f", labelColorHex: "#ffffff"),
    PlateSpec(w: 20,   colorHex: "#1976d2", labelColorHex: "#ffffff"),
    PlateSpec(w: 15,   colorHex: "#fbc02d", labelColorHex: "#1a1a1a"),
    PlateSpec(w: 10,   colorHex: "#388e3c", labelColorHex: "#ffffff"),
    PlateSpec(w: 5,    colorHex: "#f5f5f5", labelColorHex: "#1a1a1a"),
    PlateSpec(w: 2.5,  colorHex: "#d32f2f", labelColorHex: "#ffffff"),
    PlateSpec(w: 1.25, colorHex: "#1976d2", labelColorHex: "#ffffff"),
    PlateSpec(w: 0.5,  colorHex: "#fbc02d", labelColorHex: "#1a1a1a"),
]

public struct BarSpec: Identifiable, Equatable {
    public let id: String
    public let label: String
    public let weight: Double
}

public let bars: [BarSpec] = [
    BarSpec(id: "men",       label: "Herren-Stange (20 kg)",   weight: 20),
    BarSpec(id: "women",     label: "Damen-Stange (15 kg)",    weight: 15),
    BarSpec(id: "youth",     label: "Jugend-Stange (10 kg)",   weight: 10),
    BarSpec(id: "technique", label: "Technik-Stange (5 kg)",   weight: 5),
]

public func defaultInventory() -> [Double: Int] {
    Dictionary(uniqueKeysWithValues: plates.map { ($0.w, 2) })
}

func round2(_ x: Double) -> Double { (x * 100).rounded() / 100 }

public func formatKg(_ x: Double) -> String {
    let formatter = NumberFormatter()
    formatter.locale = Locale(identifier: "de_DE")
    formatter.numberStyle = .decimal
    formatter.maximumFractionDigits = 2
    return formatter.string(from: NSNumber(value: round2(x))) ?? String(round2(x))
}

public struct SidePlate: Identifiable, Equatable {
    public let w: Double
    public let count: Int
    public var id: Double { w }
}

public struct PlateResult {
    public var ok = false
    public var fixed = 0.0
    public var load = 0.0
    public var perSideTarget = 0.0
    public var perSide: [SidePlate] = []
    public var achievedPerSide = 0.0
    public var achievedTotal = 0.0
    public var remainder = 0.0
    public var messages: [String] = []
}

public func hasSubKilogramPlates(_ inventory: [Double: Int]) -> Bool {
    plates.contains { $0.w < 1 && (inventory[$0.w] ?? 0) > 0 }
}

public func calculatePlates(total: Double,
                            barWeight: Double,
                            collarWeight: Double = 0,
                            inventory: [Double: Int] = defaultInventory()) -> PlateResult {
    var r = PlateResult()
    let fixed = round2(barWeight + 2 * collarWeight)
    let load = round2(total - fixed)
    let perSideTarget = round2(load / 2)
    r.fixed = fixed
    r.load = load
    r.perSideTarget = perSideTarget

    guard total.isFinite, total > 0 else {
        r.messages.append("Bitte ein gültiges Zielgewicht eingeben.")
        return r
    }
    guard load >= 0 else {
        let suffix = collarWeight > 0 ? " + Klemmen" : ""
        r.messages.append("Zielgewicht liegt unter dem Grundgewicht (\(formatKg(fixed)) kg Stange\(suffix)).")
        return r
    }
    if load.truncatingRemainder(dividingBy: 1) > 1e-9 && !hasSubKilogramPlates(inventory) {
        r.messages.append("Rest unter 1 kg kann nur mit Scheiben unter 1 kg gelöst werden.")
    }

    var remaining = perSideTarget
    for p in plates {
        let perSideCount = inventory[p.w] ?? 0
        let n = min(perSideCount, Int((remaining / p.w + 1e-9).rounded(.down)))
        if n > 0 {
            r.perSide.append(SidePlate(w: p.w, count: n))
            remaining = round2(remaining - Double(n) * p.w)
            r.achievedPerSide = round2(r.achievedPerSide + Double(n) * p.w)
        }
    }
    r.achievedTotal = round2(fixed + 2 * r.achievedPerSide)
    r.remainder = round2(perSideTarget - r.achievedPerSide)
    r.ok = r.remainder == 0
    if !r.ok {
        r.messages.append("Mit dem vorhandenen Satz nicht exakt erreichbar. Es fehlen \(formatKg(r.remainder)) kg pro Seite (erreicht: \(formatKg(r.achievedTotal)) kg).")
    }
    return r
}

public func achievablePerSideSums(inventory: [Double: Int], maxUnits: Int) -> [Double] {
    let unit = 0.25
    var dp = [Bool](repeating: false, count: maxUnits + 1)
    dp[0] = true
    for p in plates {
        let wU = Int((p.w / unit).rounded())
        let cnt = min(inventory[p.w] ?? 0, maxUnits / wU)
        guard cnt > 0 else { continue }
        for _ in 0..<cnt {
            for u in stride(from: maxUnits, through: wU, by: -1) where dp[u - wU] {
                dp[u] = true
            }
        }
    }
    return (0...maxUnits).filter { dp[$0] }.map { Double($0) * unit }
}

public func nearestAchievable(total: Double,
                              barWeight: Double,
                              collarWeight: Double = 0,
                              inventory: [Double: Int] = defaultInventory()) -> Double? {
    let fixed = round2(barWeight + 2 * collarWeight)
    let load = round2(total - fixed)
    guard total.isFinite, load >= 0 else { return nil }
    let invMax = plates.reduce(0.0) { $0 + Double(inventory[$1.w] ?? 0) * $1.w }
    let maxSide = min(invMax, load + 6)
    let sums = achievablePerSideSums(inventory: inventory, maxUnits: Int(ceil(maxSide / 0.25)))
    var best: Double?
    for s in sums {
        let t = round2(fixed + 2 * s)
        if best == nil || abs(t - total) < abs(best! - total) - 1e-9 {
            best = t
        }
    }
    return best
}
