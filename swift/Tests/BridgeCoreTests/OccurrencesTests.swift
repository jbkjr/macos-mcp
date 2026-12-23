import XCTest
@testable import BridgeCore

final class OccurrencesTests: XCTestCase {
    private let weekly = ["2026-11-11T20:00:00+01:00", "2026-12-23T20:00:00+01:00", "2026-12-30T20:00:00+01:00"]
        .map { (start: parseDate(from: $0)!, isAllDay: false) }
    private let denver: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Denver")!
        return calendar
    }()
    private let allDay = ["2026-12-24T00:00:00-07:00", "2026-12-25T00:00:00-07:00", "2026-12-26T00:00:00-07:00"]
        .map { (start: parseDate(from: $0)!, isAllDay: true) }

    func testARepeatingEventNeedsAnOccurrence() {
        XCTAssertThrowsError(try requireOccurrence(repeats: true, id: "e"))
        XCTAssertNoThrow(try requireOccurrence(repeats: false, id: "e"))
    }
    func testPicksTheNamedOccurrenceAndNotTheFirst() throws {
        XCTAssertEqual(try occurrenceIndex(in: weekly, wanted: OccurrenceDate("2026-12-23T20:00:00+01:00"), id: "e"), 1)
        XCTAssertEqual(try occurrenceIndex(in: weekly, wanted: OccurrenceDate("2026-12-30T14:00:00-05:00"), id: "e"), 2)
    }
    func testNoneOrSeveralIsAnError() throws {
        let wanted = try OccurrenceDate("2026-12-23T20:00:00+01:00")
        XCTAssertThrowsError(try occurrenceIndex(in: weekly, wanted: OccurrenceDate("2026-12-23T21:00:00+01:00"), id: "e"))
        XCTAssertThrowsError(try occurrenceIndex(in: [], wanted: wanted, id: "e"))
        XCTAssertThrowsError(try occurrenceIndex(in: [weekly[1], weekly[1]], wanted: wanted, id: "e"))
    }
    func testAllDayMatchesTheWrittenDateWhateverTheOffset() throws {
        for value in ["2026-12-25", "2026-12-25-07:00", "2026-12-25-05:00", "2026-12-25+01:00", "2026-12-25+13:00", "2026-12-25-10:00", "2026-12-25Z"] {
            let wanted = try OccurrenceDate(value)
            XCTAssertEqual(try occurrenceIndex(in: allDay, wanted: wanted, id: "e", calendar: denver), 1, value)
            let range = try XCTUnwrap(wanted.searchRange(calendar: denver))
            XCTAssertTrue(range.start < allDay[1].start && allDay[1].start < range.end, value)
        }
    }
    func testATimeNeverMatchesAnAllDayEventNorADateATimedOne() throws {
        for value in ["2026-12-25T00:00:00Z", "2026-12-25T00:00:00-07:00", "2026-12-25 00:00:00"] {
            XCTAssertThrowsError(try occurrenceIndex(in: allDay, wanted: OccurrenceDate(value), id: "e", calendar: denver), value)
        }
        let midnight = [(start: allDay[1].start, isAllDay: false)]
        XCTAssertThrowsError(try occurrenceIndex(in: midnight, wanted: OccurrenceDate("2026-12-25-07:00"), id: "e", calendar: denver))
    }
    func testUnreadableOrImpossibleDatesAreErrors() {
        for value in ["next Wednesday", "", "2026-02-30", "2026-02-30-07:00", "2026-11-31 09:00:00", "2026-03-20T24:30:00-06:00"] {
            XCTAssertThrowsError(try OccurrenceDate(value), value)
        }
    }
}
