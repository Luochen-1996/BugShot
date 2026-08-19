import AppKit
import Foundation

enum DevicePhase: Equatable {
    case noDevice
    case deviceLocked
    case cataloging(percent: Int)
    case ready
}

enum TimeRange: String, CaseIterable, Identifiable {
    case today
    case threeDays
    case all

    var id: String { rawValue }

    var label: String {
        switch self {
        case .today: return "今天"
        case .threeDays: return "3天"
        case .all: return "全部"
        }
    }

    func contains(_ date: Date?, now: Date = Date()) -> Bool {
        switch self {
        case .all:
            return true
        case .today:
            guard let date else { return false }
            return Calendar.current.isDate(date, inSameDayAs: now)
        case .threeDays:
            guard let date else { return false }
            guard let start = Calendar.current.date(byAdding: .day, value: -2, to: Calendar.current.startOfDay(for: now)) else {
                return false
            }
            return date >= start
        }
    }
}

struct ShotID: Hashable, Codable {
    let folder: String
    let filename: String
    let timestamp: TimeInterval

    var cacheKey: String {
        "\(folder)/\(filename)@\(Int(timestamp))"
    }
}

enum ShotKind: Equatable {
    case screenshot
    case photo
}

struct ShotItem: Identifiable, Equatable {
    var id: ShotID { shotID }
    let shotID: ShotID
    let displayName: String
    let capturedAt: Date?
    let kind: ShotKind
    var thumbnail: NSImage?
    var isPrefetching: Bool
    var copiedPulse: Int
}
