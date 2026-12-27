import Foundation
import UIKit
import Combine

/// iOS 无充电功率 API，只能用 电量涨幅/时间 × 容量(Wh) 估算入电池功率。
/// iOS 17+ batteryLevel 按 5% 取整，必须等跳档才能算。
final class BatteryMonitor: ObservableObject {
    @Published var level: Double = -1          // 0...1, -1 未知
    @Published var state: UIDevice.BatteryState = .unknown
    @Published var estimatedWatts: Double? = nil
    @Published var confidence: String = "测算中"
    @Published var observeSeconds: Int = 0
    @Published var capacityWh: Double = 19.77  // 默认 17 Pro Max eSIM 版，可在界面切换

    private var samples: [(Date, Double)] = []  // 每次跳档的 (时刻, 电量)
    private var timer: Timer?
    private var startDate: Date?

    var isCharging: Bool { state == .charging || state == .full }

    /// 快充判定：按电量区间给阈值，高电量必然降速不误判
    var verdict: (text: String, colorName: String) {
        guard isCharging else { return ("未充电", "gray") }
        if level >= 0.80 { return ("涓流阶段（>80% 自然降速）", "blue") }
        guard let w = estimatedWatts else { return ("测算中，等电量跳档…", "gray") }
        let fastLine = level < 0.50 ? 15.0 : 10.0
        if w >= fastLine { return ("⚡ 快充", "green") }
        if w >= 5 { return ("普通充电", "yellow") }
        return ("慢充（疑似 5W 头/USB 口）", "red")
    }

    var etaMinutes: Int? {
        guard let w = estimatedWatts, w > 0.5, level >= 0, level < 1 else { return nil }
        return Int(capacityWh * (1 - level) / w * 60)
    }

    func start() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        startDate = Date()
        loadSamples()
        refresh()
        NotificationCenter.default.addObserver(forName: UIDevice.batteryLevelDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        NotificationCenter.default.addObserver(forName: UIDevice.batteryStateDidChangeNotification, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            self?.refresh()
        }
    }
    private func saveSamples() {
        UserDefaults.standard.set(samples.map { [$0.0.timeIntervalSince1970, $0.1] }, forKey: "samples")
    }
    private func loadSamples() {
        if let raw = UserDefaults.standard.array(forKey: "samples") as? [[Double]] {
            samples = raw.compactMap { $0.count == 2 ? (Date(timeIntervalSince1970: $0[0]), $0[1]) : nil }
            if samples.count >= 2 { recompute() }
        }
    }

    func stop() { timer?.invalidate(); timer = nil }

    func reset() {
        samples.removeAll()
        estimatedWatts = nil
        startDate = Date()
        if level >= 0 { samples.append((Date(), level)) }
    }

    private func refresh() {
        level = Double(UIDevice.current.batteryLevel)
        state = UIDevice.current.batteryState
        if let s = startDate { observeSeconds = Int(Date().timeIntervalSince(s)) }
        guard isCharging, level >= 0 else { return }
        if let last = samples.last {
            if level > last.1 { samples.append((Date(), level)); saveSamples(); recompute() }
        } else {
            samples.append((Date(), level)); saveSamples()
        }
    }

    private func recompute() {
        guard samples.count >= 2,
              let first = samples.first, let last = samples.last else { return }
        let hours = last.0.timeIntervalSince(first.0) / 3600
        guard hours > 0 else { return }
        estimatedWatts = capacityWh * (last.1 - first.1) / hours
        switch samples.count - 1 {
        case 1: confidence = "低（跳 1 档，±40%）"
        case 2: confidence = "中（跳 2 档）"
        default: confidence = "高（跳 \(samples.count - 1) 档，±15% 内）"
        }
    }
}

/// 常见机型电池容量 Wh（公开拆机/监管数据），界面可切换
let knownCapacities: [(String, Double)] = [
    ("17 Pro Max eSIM 19.77Wh", 19.77),
    ("17 Pro Max SIM 18.75Wh", 18.75),
    ("17 Pro eSIM 16.56Wh", 16.56),
    ("16 Pro Max 18.17Wh", 18.17),
    ("15 Pro Max 17.11Wh", 17.11),
    ("14 Pro Max 16.68Wh", 16.68),
    ("13 Pro Max 16.75Wh", 16.75),
    ("通用估算 15Wh", 15.0),
]
