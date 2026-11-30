import SwiftUI

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        s = s.replacingOccurrences(of: "#", with: "")
        var value: UInt64 = 0
        Scanner(string: s).scanHexInt64(&value)
        let r = Double((value >> 16) & 0xff) / 255
        let g = Double((value >> 8) & 0xff) / 255
        let b = Double(value & 0xff) / 255
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1)
    }
}

@main
struct HantelsteckerApp: App {
    var body: some Scene {
        WindowGroup("Hantelstecker") {
            ContentView()
                .tint(Color(hex: "#2489bf"))
                .frame(minWidth: 760, minHeight: 620)
        }
    }
}

private func sideSummaryText(res: PlateResult, collar: Double) -> String {
    if res.perSide.isEmpty && collar == 0 { return "Keine Scheiben pro Seite nötig." }
    var s = "Pro Seite: " + res.perSide.reversed().map { "\($0.count) × \(formatKg($0.w)) kg" }.joined(separator: " + ")
    s += "  ·  Scheiben \(formatKg(res.achievedPerSide)) kg"
    if collar > 0 {
        s += " + Klemme \(formatKg(collar)) kg = \(formatKg(res.achievedPerSide + collar)) kg"
    }
    return s
}

struct ContentView: View {
    @State private var totalText = "100"
    @State private var barID = "men"
    @State private var customBarText = "20"
    @State private var collarText = "2,5"
    @State private var inventory: [Double: Int] = ContentView.loadInventory()

    static func loadInventory() -> [Double: Int] {
        var inv = defaultInventory()
        if let data = UserDefaults.standard.data(forKey: "hs_inventory"),
           let decoded = try? JSONDecoder().decode([String: Int].self, from: data) {
            for (key, value) in decoded {
                if let w = Double(key) { inv[w] = value }
            }
        }
        return inv
    }

    private func persistInventory() {
        let mapped = Dictionary(uniqueKeysWithValues: inventory.map { (String($0.key), $0.value) })
        if let data = try? JSONEncoder().encode(mapped) {
            UserDefaults.standard.set(data, forKey: "hs_inventory")
        }
    }

    private func setInventory(_ w: Double, _ delta: Int) {
        let current = inventory[w] ?? 0
        inventory[w] = max(0, min(20, current + delta))
        persistInventory()
    }

    private func parseKg(_ text: String) -> Double {
        Double(text.replacingOccurrences(of: ",", with: ".")) ?? 0
    }

    private func barWeight() -> Double {
        if barID == "custom" { return parseKg(customBarText) }
        return bars.first { $0.id == barID }?.weight ?? 0
    }

    private func stepTotal(_ delta: Double) {
        totalText = formatKg(max(0, round2(parseKg(totalText) + delta)))
    }

    private func colorHex(for w: Double) -> String {
        plates.first { $0.w == w }?.colorHex ?? "#888888"
    }

    var body: some View {
        let total = parseKg(totalText)
        let collar = max(0, parseKg(collarText))
        let res = calculatePlates(total: total, barWeight: barWeight(), collarWeight: collar, inventory: inventory)

        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(spacing: 2) {
                    Text("SG Duisburg-Süd 98/20 e.V. · Abteilung Kraftsport")
                        .font(.headline)
                    Text("Hantelstecker – Scheibenrechner für das olympische Gewichtheben")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.bottom, 4)

                GroupBox(label: Text("Ziel")) {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Zielgewicht (kg)").font(.caption).foregroundColor(.secondary)
                                TextField("Zielgewicht", text: $totalText)
                                    .textFieldStyle(.roundedBorder)
                                    .font(.system(size: 20, weight: .bold))
                                    .frame(width: 150)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Hantelstange").font(.caption).foregroundColor(.secondary)
                                Picker("Hantelstange", selection: $barID) {
                                    ForEach(bars) { bar in
                                        Text(bar.label).tag(bar.id)
                                    }
                                    Text("Eigene Stange …").tag("custom")
                                }
                                .pickerStyle(.menu)
                                .frame(width: 240)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Eigene Stange (kg)").font(.caption).foregroundColor(.secondary)
                                TextField("Gewicht", text: $customBarText)
                                    .textFieldStyle(.roundedBorder)
                                    .disabled(barID != "custom")
                                    .frame(width: 90)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Klemme pro Stück (kg)").font(.caption).foregroundColor(.secondary)
                                TextField("Klemme", text: $collarText)
                                    .textFieldStyle(.roundedBorder)
                                    .frame(width: 90)
                            }
                        }
                        HStack(spacing: 8) {
                            Button("− 2,5 kg") { stepTotal(-2.5) }
                            Button("+ 2,5 kg") { stepTotal(2.5) }
                            Spacer()
                            ForEach([60, 80, 100, 120, 140, 160, 180], id: \.self) { w in
                                Button("\(w)") { totalText = String(w) }
                            }
                        }
                    }
                    .padding(4)
                }

                GroupBox(label: Text("Verfügbarer Scheibensatz (Anzahl pro Seite)")) {
                    VStack(spacing: 8) {
                        ForEach(plates) { p in
                            HStack(spacing: 10) {
                                RoundedRectangle(cornerRadius: 4)
                                    .fill(Color(hex: p.colorHex))
                                    .frame(width: 24, height: 34)
                                Text("\(formatKg(p.w)) kg")
                                    .frame(width: 80, alignment: .leading)
                                Spacer()
                                Stepper("\(inventory[p.w] ?? 0)",
                                        onIncrement: { setInventory(p.w, 1) },
                                        onDecrement: { setInventory(p.w, -1) })
                                    .frame(width: 130)
                            }
                        }
                    }
                    .padding(4)
                }

                GroupBox(label: Text("Ergebnis")) {
                    VStack(spacing: 10) {
                        if res.ok {
                            Text("✓ Aufteilung exakt möglich")
                                .foregroundColor(.green)
                                .font(.headline)
                        } else if res.load < 0 {
                            Text("✗ Zielgewicht nicht erreichbar")
                                .foregroundColor(.red)
                                .font(.headline)
                        } else {
                            Text("△ Aufteilung nicht exakt möglich")
                                .foregroundColor(.orange)
                                .font(.headline)
                        }

                        Text(res.ok
                             ? "\(formatKg(res.achievedTotal)) kg"
                             : "\(formatKg(res.achievedTotal)) kg erreicht")
                            .font(.system(size: 34, weight: .heavy))

                        Text(sideSummaryText(res: res, collar: collar))
                            .foregroundColor(.secondary)

                        BarView(plateWeights: res.perSide.flatMap { Array(repeating: $0.w, count: $0.count) },
                                totalLabel: formatKg(res.achievedTotal),
                                collarWeight: collar,
                                perSideLabel: (res.perSide.isEmpty && collar == 0) ? "" : formatKg(res.achievedPerSide + collar))
                            .frame(maxWidth: .infinity)

                        HStack(spacing: 10) {
                            if collar > 0 {
                                HStack(spacing: 6) {
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(Color(white: 0.3))
                                        .frame(width: 12, height: 16)
                                    Text("Klemme: 1 × \(formatKg(collar)) kg pro Seite")
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.secondary.opacity(0.15)))
                            }
                            ForEach(res.perSide) { s in
                                HStack(spacing: 6) {
                                    Circle()
                                        .fill(Color(hex: colorHex(for: s.w)))
                                        .frame(width: 14, height: 14)
                                    Text("\(s.count) × \(formatKg(s.w)) kg")
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.secondary.opacity(0.15)))
                            }
                        }

                        ForEach(Array(res.messages.enumerated()), id: \.offset) { _, message in
                            Text(message).foregroundColor(.red).font(.callout)
                        }

                        if !res.ok && res.load >= 0,
                           let alt = nearestAchievable(total: total, barWeight: barWeight(), collarWeight: collar, inventory: inventory),
                           alt != res.achievedTotal {
                            Text("Vorschlag: nächstbestes erreichbares Gewicht ist \(formatKg(alt)) kg.")
                                .foregroundColor(.orange)
                                .font(.callout)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(4)
                }
            }
            .padding(20)
        }
    }
}

struct BarView: View {
    let plateWeights: [Double]
    let totalLabel: String
    let collarWeight: Double
    let perSideLabel: String

    private func specColor(_ w: Double) -> String {
        plates.first { $0.w == w }?.colorHex ?? "#888888"
    }

    private func sideGroup(_ weights: [Double], collarFirst: Bool) -> some View {
        VStack(spacing: 4) {
            Text(perSideLabel)
                .font(.system(size: 11, weight: .bold))
                .foregroundColor(.primary.opacity(0.85))
            HStack(alignment: .center, spacing: 3) {
                if collarWeight > 0 && collarFirst {
                    CollarView(weightLabel: formatKg(collarWeight))
                }
                ForEach(Array(weights.enumerated()), id: \.offset) { _, w in
                    PlateView(w: w, colorHex: specColor(w))
                }
                if collarWeight > 0 && !collarFirst {
                    CollarView(weightLabel: formatKg(collarWeight))
                }
            }
        }
    }

    var body: some View {
        let ordered = plateWeights.sorted { $0 > $1 }
        HStack(alignment: .center, spacing: 3) {
            sideGroup(Array(ordered.reversed()), collarFirst: true)
            RoundedRectangle(cornerRadius: 6)
                .fill(LinearGradient(colors: [Color(white: 0.72), Color(white: 0.5), Color(white: 0.62)],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: 200, height: 22)
                .overlay(Text("\(totalLabel) kg")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white))
            sideGroup(Array(ordered), collarFirst: false)
        }
    }
}

struct CollarView: View {
    let weightLabel: String

    var body: some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(LinearGradient(colors: [Color(white: 0.38), Color(white: 0.24)],
                                 startPoint: .top, endPoint: .bottom))
            .frame(width: 16, height: 44)
            .overlay(
                Text(weightLabel)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundColor(.white)
                    .rotationEffect(.degrees(-90))
                    .fixedSize()
            )
            .overlay(
                RoundedRectangle(cornerRadius: 3)
                    .stroke(Color(white: 0.5), lineWidth: 1)
            )
    }
}

struct PlateView: View {
    let w: Double
    let colorHex: String

    private var pw: CGFloat { CGFloat(min(64, max(14, 16 + w * 1.9))) }
    private var ph: CGFloat { CGFloat(64 + (Double(pw) - 14) * 1.15) }

    var body: some View {
        let spec = plates.first { $0.w == w }
        return RoundedRectangle(cornerRadius: 5)
            .fill(LinearGradient(colors: [Color(hex: colorHex).opacity(0.92), Color(hex: colorHex)],
                                 startPoint: .top, endPoint: .bottom))
            .frame(width: pw, height: ph)
            .overlay(
                Text(formatKg(w))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(spec.map { Color(hex: $0.labelColorHex) } ?? .primary)
                    .rotationEffect(.degrees(-90))
                    .fixedSize()
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .stroke(Color.black.opacity(0.3), lineWidth: 1)
            )
    }
}
