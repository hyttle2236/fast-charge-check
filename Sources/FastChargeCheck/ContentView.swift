import SwiftUI

struct ContentView: View {
    @StateObject private var monitor = BatteryMonitor()
    @State private var wavePhase: CGFloat = 0

    private var verdictColor: Color {
        switch monitor.verdict.colorName {
        case "green": return .green
        case "yellow": return .yellow
        case "red": return .red
        case "blue": return .blue
        default: return .gray
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            Text("快充检测").font(.title2.bold())

            // 充电圆环 + 波浪动画
            ZStack {
                Circle().stroke(Color.gray.opacity(0.2), lineWidth: 14)
                Circle()
                    .trim(from: 0, to: max(0, monitor.level))
                    .stroke(verdictColor, style: StrokeStyle(lineWidth: 14, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut, value: monitor.level)
                VStack(spacing: 4) {
                    Text(monitor.level >= 0 ? "\(Int(monitor.level * 100))%" : "--%")
                        .font(.system(size: 48, weight: .bold, design: .rounded))
                    if monitor.isCharging {
                        Image(systemName: "bolt.fill")
                            .foregroundStyle(verdictColor)
                            .scaleEffect(1 + 0.15 * sin(wavePhase))
                    }
                }
            }
            .frame(width: 220, height: 220)
            .onAppear {
                withAnimation(.linear(duration: 1.2).repeatForever(autoreverses: false)) {
                    wavePhase = .pi * 2
                }
            }

            Text(monitor.verdict.text)
                .font(.title3.bold())
                .foregroundStyle(verdictColor)

            VStack(spacing: 8) {
                row("估算入电池功率",
                    monitor.estimatedWatts.map { String(format: "≈ %.1f W", $0) } ?? "测算中…")
                row("置信度", monitor.confidence)
                row("已观察", "\(monitor.observeSeconds / 60) 分 \(monitor.observeSeconds % 60) 秒")
                row("预计充满", monitor.etaMinutes.map { "约 \($0) 分钟" } ?? "--")
            }
            .font(.subheadline)

            Picker("机型容量", selection: $monitor.capacityWh) {
                ForEach(knownCapacities, id: \.1) { name, wh in
                    Text(name).tag(wh)
                }
            }
            .pickerStyle(.menu)
            .onChange(of: monitor.capacityWh) { _, _ in monitor.reset() }

            Button("重新测算") { monitor.reset() }
                .buttonStyle(.bordered)

            Text("iOS 无充电功率接口，此为电量涨幅估算值，比充电头标称低 10–25% 属正常。")
                .font(.caption).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding()
        .onAppear { monitor.start() }
        .onDisappear { monitor.stop() }
    }

    private func row(_ title: String, _ value: String) -> some View {
        HStack { Text(title).foregroundStyle(.secondary); Spacer(); Text(value).bold() }
            .frame(maxWidth: 300)
    }
}
