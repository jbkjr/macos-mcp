import Foundation

// `EKEventStore.event(withIdentifier:)` returns the first occurrence of a
// repeating event, so a write must say which occurrence it means.

private func occurrenceError(_ code: Int, _ message: String) -> NSError {
    NSError(domain: "", code: code, userInfo: [NSLocalizedDescriptionKey: message])
}

private let howToName = "Pass the id and startDate from the same list_calendar_events row, with startDate copied exactly as occurrenceDate."

/// Refuses a write that names a repeating event but no occurrence.
public func requireOccurrence(repeats: Bool, id: String) throws {
    guard repeats else { return }
    throw occurrenceError(400, "Event '\(id)' belongs to a repeating series; nothing was changed. \(howToName)")
}

/// An occurrence as list_calendar_events prints it: a civil date for all-day events, an instant for the rest.
/// The civil date is never turned into an instant, which could land on the day before in another time zone.
public enum OccurrenceDate: Equatable {
    case day(year: Int, month: Int, day: Int)
    case instant(Date)

    public init(_ value: String) throws {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard hasRealCalendarDate(trimmed), let components = parseDateComponents(from: trimmed) else {
            throw occurrenceError(400, "Invalid occurrenceDate '\(value)'; nothing was changed. \(howToName)")
        }
        let isDateOnly = trimmed.range(of: #"^\d{4}-\d{1,2}-\d{1,2}[T ]"#, options: .regularExpression) == nil
        if isDateOnly, let year = components.year, let month = components.month, let day = components.day {
            self = .day(year: year, month: month, day: day)
        } else if let date = parseDate(from: trimmed) {
            self = .instant(date)
        } else {
            throw occurrenceError(400, "Invalid occurrenceDate '\(value)'; nothing was changed. \(howToName)")
        }
    }

    /// A range that contains every occurrence starting at this date.
    public func searchRange(calendar: Calendar = Calendar(identifier: .gregorian)) -> (start: Date, end: Date)? {
        let day: TimeInterval = 24 * 60 * 60
        let start: Date?
        switch self {
        case .instant(let date): start = date
        case .day(let year, let month, let day): start = calendar.date(from: DateComponents(year: year, month: month, day: day))
        }
        return start.map { ($0.addingTimeInterval(-day), $0.addingTimeInterval(2 * day)) }
    }

    func matches(start: Date, isAllDay: Bool, calendar: Calendar) -> Bool {
        switch self {
        case .instant(let date):
            return !isAllDay && abs(start.timeIntervalSince(date)) < 1
        case .day(let year, let month, let day):
            let local = calendar.dateComponents([.year, .month, .day], from: start)
            return isAllDay && local.year == year && local.month == month && local.day == day
        }
    }
}

/// The index of the one occurrence that starts at `wanted`. None or several is an error, never a guess.
public func occurrenceIndex(in candidates: [(start: Date, isAllDay: Bool)], wanted: OccurrenceDate, id: String, calendar: Calendar = Calendar(identifier: .gregorian)) throws -> Int {
    let matches = candidates.indices.filter { wanted.matches(start: candidates[$0].start, isAllDay: candidates[$0].isAllDay, calendar: calendar) }
    guard matches.count == 1 else {
        throw occurrenceError(matches.isEmpty ? 404 : 409, "\(matches.isEmpty ? "No event" : "More than one event") with ID '\(id)' starts at that occurrenceDate; nothing was changed. \(howToName)")
    }
    return matches[0]
}
