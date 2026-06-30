import SwiftUI

struct ContentView: View {
    @EnvironmentObject var monitor: SleepMonitor

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "0a0010"), Color(hex: "0d0028")],
                startPoint: .top, endPoint: .bottom
            ).ignoresSafeArea()

            ScrollView {
                VStack(spacing: 36) {

                    // Header
                    VStack(spacing: 6) {
                        Text("SLEEP ALARM")
                            .font(.system(size: 30, weight: .black, design: .monospaced))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.purple, Color(hex: "a855f7")],
                                    startPoint: .leading, endPoint: .trailing
                                )
                            )
                        Text("Apple Watch Monitor")
                            .font(.system(size: 13, design: .monospaced))
                            .foregroundColor(Color(hex: "7c3aed").opacity(0.7))
                        Text("Reads HealthKit · Fires alarm when goal is reached")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.gray.opacity(0.5))
                    }
                    .padding(.top, 16)

                    // Sleep goal stepper
                    VStack(spacing: 10) {
                        Text("SLEEP GOAL")
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.gray)
                            .tracking(2)

                        HStack(spacing: 28) {
                            Button {
                                if monitor.targetHours > 1 { monitor.targetHours -= 0.5 }
                            } label: {
                                Image(systemName: "minus.circle.fill")
                                    .font(.system(size: 34))
                                    .foregroundColor(Color(hex: "7c3aed"))
                            }
                            .disabled(monitor.isMonitoring)

                            (
                                Text("\(String(format: "%.1f", monitor.targetHours))")
                                    .font(.system(size: 64, weight: .black, design: .monospaced))
                                    .foregroundColor(.white)
                                +
                                Text(" hrs")
                                    .font(.system(size: 20, weight: .medium, design: .monospaced))
                                    .foregroundColor(Color(hex: "7c3aed"))
                            )

                            Button {
                                if monitor.targetHours < 12 { monitor.targetHours += 0.5 }
                            } label: {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 34))
                                    .foregroundColor(Color(hex: "7c3aed"))
                            }
                            .disabled(monitor.isMonitoring)
                        }
                    }
                    .padding(20)
                    .background(Color.white.opacity(0.04))
                    .cornerRadius(20)
                    .overlay(RoundedRectangle(cornerRadius: 20)
                        .stroke(Color(hex: "7c3aed").opacity(0.3), lineWidth: 1))

                    // Status panel
                    VStack(spacing: 14) {
                        statusRow(icon: "antenna.radiowaves.left.and.right",
                                  label: "Monitoring",
                                  value: monitor.isMonitoring ? "ACTIVE" : "OFF",
                                  valueColor: monitor.isMonitoring ? .green : .gray)

                        Divider().background(Color.white.opacity(0.08))

                        if let start = monitor.detectedSleepStart {
                            statusRow(icon: "moon.zzz.fill",
                                      label: "Sleep Start",
                                      value: start.formatted(date: .omitted, time: .shortened),
                                      valueColor: Color(hex: "60a5fa"))
                            Divider().background(Color.white.opacity(0.08))
                        }

                        if let alarm = monitor.scheduledAlarmTime {
                            statusRow(icon: "alarm.fill",
                                      label: "Alarm At",
                                      value: alarm.formatted(date: .omitted, time: .shortened),
                                      valueColor: .orange)
                            Divider().background(Color.white.opacity(0.08))
                        }

                        statusRow(icon: "heart.fill",
                                  label: "Data Source",
                                  value: "Apple Watch",
                                  valueColor: Color(hex: "f472b6"))
                    }
                    .padding(20)
                    .background(Color.white.opacity(0.04))
                    .cornerRadius(20)
                    .overlay(RoundedRectangle(cornerRadius: 20)
                        .stroke(Color(hex: "7c3aed").opacity(0.3), lineWidth: 1))

                    // Start / Stop button
                    Button {
                        monitor.isMonitoring
                            ? monitor.stopMonitoring()
                            : monitor.startMonitoring()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: monitor.isMonitoring ? "stop.fill" : "moon.fill")
                                .font(.system(size: 18))
                            Text(monitor.isMonitoring ? "Stop Monitoring" : "Start Monitoring")
                                .font(.system(size: 17, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(
                            monitor.isMonitoring
                                ? Color.red.opacity(0.7)
                                : LinearGradient(
                                    colors: [Color(hex: "7c3aed"), Color(hex: "a855f7")],
                                    startPoint: .leading, endPoint: .trailing
                                )
                        )
                        .cornerRadius(16)
                    }

                    // Status message
                    Text(monitor.statusMessage)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                        .animation(.easeInOut, value: monitor.statusMessage)

                    // How it works info box
                    VStack(alignment: .leading, spacing: 8) {
                        Text("HOW IT WORKS")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(Color(hex: "7c3aed").opacity(0.7))
                            .tracking(2)
                        infoLine("1. Set your sleep goal above")
                        infoLine("2. Tap Start — app monitors HealthKit in background")
                        infoLine("3. Apple Watch detects your sleep start time")
                        infoLine("4. Alarm fires at sleep start + goal hours")
                        infoLine("5. Keep ringer ON for the alarm sound to play")
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.03))
                    .cornerRadius(16)
                    .overlay(RoundedRectangle(cornerRadius: 16)
                        .stroke(Color(hex: "7c3aed").opacity(0.15), lineWidth: 1))

                    Spacer(minLength: 20)
                }
                .padding(24)
            }
        }
    }

    func statusRow(icon: String, label: String, value: String, valueColor: Color) -> some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(Color(hex: "7c3aed"))
                .frame(width: 24)
            Text(label)
                .font(.system(size: 14, design: .monospaced))
                .foregroundColor(.gray)
            Spacer()
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(valueColor)
        }
    }

    func infoLine(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, design: .monospaced))
            .foregroundColor(.gray.opacity(0.6))
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let r = Double((int >> 16) & 0xFF) / 255
        let g = Double((int >> 8) & 0xFF) / 255
        let b = Double(int & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

#Preview {
    ContentView()
        .environmentObject(SleepMonitor())
}
