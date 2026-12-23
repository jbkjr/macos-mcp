import XCTest
@testable import BridgeCore

final class OccurrencesTests: XCTestCase {
    private let weekly = ["2026-11-11T20:00:00+01:00", "2026-12-23T20:00:00+01:00", "2026-12-30T20:00:00+01:00"]
        .map { (start: parseDate(from: $0)!, isAllDay: false) }

    func testARepeatingEventNeedsAnOccurrence() {
        XCTAssertThrowsError(try requireOccurrence(repeats: true, id: "e")) {
            XCTAssertTrue($0.localizedDescription.contains("occurrenceDate"))
        }
        XCTAssertNoThrow(try requireOccurrence(repeats: false, id: "e"))
    }
    func testPicksTheNamedOccurrenceAndNotTheFirst() throws {
        XCTAssertEqual(try occurrenceIndex(in: weekly, wanted: parseOccurrenceDate("2026-12-23T20:00:00+01:00"), id: "e"), 1)
        XCTAssertEqual(try occurrenceIndex(in: weekly, wanted: parseOccurrenceDate("2026-12-30T14:00:00-05:00"), id: "e"), 2)
    }
    func testNoMatchIsAnError() throws {
        XCTAssertThrowsError(try occurrenceIndex(in: weekly, wanted: parseOccurrenceDate("2026-12-23T21:00:00+01:00"), id: "e"))
        XCTAssertThrowsError(try occurrenceIndex(in: [], wanted: Date(), id: "e"))
    }
    func testTwoMatchesAreAnError() throws {
        XCTAssertThrowsError(try occurrenceIndex(in: [weekly[1], weekly[1]], wanted: weekly[1].start, id: "e"))
    }
    func testAllDayMatchesByDay() throws {
        var denver = Calendar(identifier: .gregorian)
        denver.timeZone = TimeZone(identifier: "America/Denver")!
        let days = ["2026-12-24T00:00:00-07:00", "2026-12-25T00:00:00-07:00"].map { (start: parseDate(from: $0)!, isAllDay: true) }
        XCTAssertEqual(try occurrenceIndex(in: days, wanted: parseOccurrenceDate("2026-12-25-07:00"), id: "e", calendar: denver), 1)
        XCTAssertThrowsError(try occurrenceIndex(in: days, wanted: parseOccurrenceDate("2026-12-26-07:00"), id: "e", calendar: denver))
    }
    func testAnUnreadableDateIsAnError() {
        XCTAssertThrowsError(try parseOccurrenceDate("next Wednesday"))
        XCTAssertThrowsError(try parseOccurrenceDate(""))
    }
}
