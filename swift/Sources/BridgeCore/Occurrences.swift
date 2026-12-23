import Foundation

// Every occurrence of a repeating event shares one identifier, and
// `EKEventStore.event(withIdentifier:)` returns the first. A write must
// therefore say which occurrence it means.

private func occurrenceError(_ code: Int, _ message: String) -> NSError {
    NSError(domain: "", code: code, userInfo: [NSLocalizedDescriptionKey: message])
}

/// Refuses a write that names a repeating event but no occurrence.
public func requireOccurrence(repeats: Bool, id: String) throws {
    guard repeats else { return }
    throw occurrenceError(400, "Event '\(id)' repeats, and all its occurrences share this ID; nothing was changed. Pass occurrenceDate: the startDate that list_calendar_events shows for the one occurrence you mean.")
}

public func parseOccurrenceDate(_ value: String) throws -> Date {
    guard let date = parseDate(from: value) else {
        throw occurrenceError(400, "Invalid occurrenceDate '\(value)'; nothing was changed. Use the startDate that list_calendar_events shows.")
    }
    return date
}

/// The index of the one occurrence that starts at `wanted` (on that day, for all-day events).
/// None or several is an error, never a guess.
public func occurrenceIndex(in candidates: [(start: Date, isAllDay: Bool)], wanted: Date, id: String, calendar: Calendar = .current) throws -> Int {
    let matches = candidates.indices.filter { index in
        let candidate = candidates[index]
        return candidate.isAllDay
            ? calendar.isDate(candidate.start, inSameDayAs: wanted)
            : abs(candidate.start.timeIntervalSince(wanted)) < 1
    }
    guard matches.count == 1 else {
        throw occurrenceError(matches.isEmpty ? 404 : 409, "\(matches.isEmpty ? "No occurrence" : "More than one occurrence") of event '\(id)' starts at that occurrenceDate; nothing was changed.")
    }
    return matches[0]
}
