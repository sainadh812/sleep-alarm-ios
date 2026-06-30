import Foundation
import HealthKit
import UserNotifications

class SleepMonitor: ObservableObject {

    let healthStore = HKHealthStore()

    @Published var targetHours: Double = 8.0
    @Published var isMonitoring: Bool = false
    @Published var detectedSleepStart: Date? = nil
    @Published var scheduledAlarmTime: Date? = nil
    @Published var statusMessage: String = "Tap Start to begin monitoring"

    private var observerQuery: HKObserverQuery?
    private let notificationID = "sleep-alarm-v1"

    // MARK: - Start

    func startMonitoring() {
        guard HKHealthStore.isHealthDataAvailable() else {
            statusMessage = "HealthKit not available on this device"
            return
        }

        let sleepType = HKCategoryType(.sleepAnalysis)

        healthStore.requestAuthorization(toShare: nil, read: [sleepType]) { success, error in
            guard success else {
                DispatchQueue.main.async {
                    self.statusMessage = "HealthKit permission denied. Go to Settings > Privacy > Health."
                }
                return
            }

            UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            ) { granted, _ in
                DispatchQueue.main.async {
                    if !granted {
                        self.statusMessage = "WARNING: Notification permission denied - alarm won't fire!"
                        return
                    }
                }
            }

            self.setupObserverQuery()
            self.querySleepAndSchedule()
        }
    }

    // MARK: - Stop

    func stopMonitoring() {
        if let q = observerQuery {
            healthStore.stop(q)
            observerQuery = nil
        }
        healthStore.disableBackgroundDelivery(for: HKCategoryType(.sleepAnalysis)) { _, _ in }
        cancelAlarm()

        DispatchQueue.main.async {
            self.isMonitoring = false
            self.detectedSleepStart = nil
            self.scheduledAlarmTime = nil
            self.statusMessage = "Monitoring stopped"
        }
    }

    // MARK: - HealthKit Observer + Background Delivery

    private func setupObserverQuery() {
        let sleepType = HKCategoryType(.sleepAnalysis)

        let query = HKObserverQuery(sampleType: sleepType, predicate: nil) { [weak self] _, completionHandler, error in
            defer { completionHandler() }
            guard let self = self, error == nil else { return }
            self.querySleepAndSchedule()
        }

        observerQuery = query
        healthStore.execute(query)

        healthStore.enableBackgroundDelivery(
            for: sleepType,
            frequency: .immediate
        ) { success, error in
            DispatchQueue.main.async {
                if success {
                    self.isMonitoring = true
                    self.statusMessage = "Monitoring active. Wear your Watch and sleep!"
                } else {
                    self.statusMessage = "Background delivery failed: \(error?.localizedDescription ?? \"unknown error\")"
                }
            }
        }
    }

    // MARK: - Read Sleep Data and Schedule Alarm

    func querySleepAndSchedule() {
        let sleepType = HKCategoryType(.sleepAnalysis)
        let lookback = Date().addingTimeInterval(-18 * 3600)
        let predicate = HKQuery.predicateForSamples(
            withStart: lookback,
            end: Date(),
            options: .strictStartDate
        )
        let sort = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)

        let query = HKSampleQuery(
            sampleType: sleepType,
            predicate: predicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [sort]
        ) { [weak self] _, samples, error in
            guard let self = self,
                  let samples = samples as? [HKCategorySample],
                  !samples.isEmpty else {
                DispatchQueue.main.async {
                    self?.statusMessage = "Monitoring... no sleep detected yet"
                }
                return
            }

            let asleepValues: Set<Int> = [
                HKCategoryValueSleepAnalysis.asleepUnspecified.rawValue,
                HKCategoryValueSleepAnalysis.asleepCore.rawValue,
                HKCategoryValueSleepAnalysis.asleepDeep.rawValue,
                HKCategoryValueSleepAnalysis.asleepREM.rawValue
            ]

            let asleepSamples = samples.filter { asleepValues.contains($0.value) }
            guard let firstSample = asleepSamples.first else {
                DispatchQueue.main.async {
                    self.statusMessage = "Monitoring... no sleep detected yet"
                }
                return
            }

            let sleepStart = firstSample.startDate
            let alarmTime = sleepStart.addingTimeInterval(self.targetHours * 3600)

            guard alarmTime > Date() else {
                DispatchQueue.main.async {
                    self.statusMessage = "Sleep already exceeded \(String(format: "%.1f", self.targetHours))h - wake up!"
                    self.detectedSleepStart = sleepStart
                }
                return
            }

            if let existing = self.scheduledAlarmTime,
               abs(existing.timeIntervalSince(alarmTime)) < 60 {
                return
            }

            self.scheduleAlarm(at: alarmTime, sleepStart: sleepStart)
        }

        healthStore.execute(query)
    }

    // MARK: - Notification

    private func scheduleAlarm(at fireDate: Date, sleepStart: Date) {
        cancelAlarm()

        let content = UNMutableNotificationContent()
        content.title = "Wake Up! \u{23F0}"
        content.body = "You've slept \(String(format: "%.1f", targetHours)) hours. Time to rise!"
        content.sound = UNNotificationSound.default
        content.interruptionLevel = .timeSensitive
        content.badge = 1

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        let request = UNNotificationRequest(
            identifier: notificationID,
            content: content,
            trigger: trigger
        )

        UNUserNotificationCenter.current().add(request) { error in
            DispatchQueue.main.async {
                if error == nil {
                    self.detectedSleepStart = sleepStart
                    self.scheduledAlarmTime = fireDate
                    let timeStr = fireDate.formatted(date: .omitted, time: .shortened)
                    self.statusMessage = "Sleep detected. Alarm set for \(timeStr)"
                } else {
                    self.statusMessage = "Failed to schedule alarm: \(error!.localizedDescription)"
                }
            }
        }
    }

    private func cancelAlarm() {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: [notificationID])
        DispatchQueue.main.async {
            self.scheduledAlarmTime = nil
        }
    }
}
