import XCTest
@testable import DeadmanLib

final class LastLogTests: XCTestCase {

    // MARK: - hasLoggedInWithin Tests

    func testHasLoggedInWithin_RecentLogin_ReturnsTrue() throws {
        // Given: A login date from 1 hour ago
        let loginDate = Calendar.current.date(byAdding: .hour, value: -1, to: Date())!

        // When: Checking if logged in within 1 day
        let result = try hasLoggedInWithin(loginDate: loginDate, component: .day, value: 1)

        // Then: Should return true (1 hour ago is within 1 day)
        XCTAssertTrue(result, "Login 1 hour ago should be within 1 day")
    }

    func testHasLoggedInWithin_OldLogin_ReturnsFalse() throws {
        // Given: A login date from 8 days ago
        let loginDate = Calendar.current.date(byAdding: .day, value: -8, to: Date())!

        // When: Checking if logged in within 7 days
        let result = try hasLoggedInWithin(loginDate: loginDate, component: .day, value: 7)

        // Then: Should return false (8 days ago is not within 7 days)
        XCTAssertFalse(result, "Login 8 days ago should not be within 7 days")
    }

    func testHasLoggedInWithin_ExactBoundary_ReturnsFalse() throws {
        // Given: A login date from exactly 7 days ago (plus a little bit)
        let loginDate = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
        let slightlyOlder = Calendar.current.date(byAdding: .minute, value: -1, to: loginDate)!

        // When: Checking if logged in within 7 days
        let result = try hasLoggedInWithin(loginDate: slightlyOlder, component: .day, value: 7)

        // Then: Should return false (just over 7 days)
        XCTAssertFalse(result, "Login just over 7 days ago should not be within 7 days")
    }

    func testHasLoggedInWithin_WithHours_Works() throws {
        // Given: A login date from 2 hours ago
        let loginDate = Calendar.current.date(byAdding: .hour, value: -2, to: Date())!

        // When: Checking if logged in within 3 hours
        let result = try hasLoggedInWithin(loginDate: loginDate, component: .hour, value: 3)

        // Then: Should return true
        XCTAssertTrue(result, "Login 2 hours ago should be within 3 hours")
    }

    func testHasLoggedInWithin_WithMonths_Works() throws {
        // Given: A login date from 1 month ago
        let loginDate = Calendar.current.date(byAdding: .month, value: -1, to: Date())!

        // When: Checking if logged in within 2 months
        let result = try hasLoggedInWithin(loginDate: loginDate, component: .month, value: 2)

        // Then: Should return true
        XCTAssertTrue(result, "Login 1 month ago should be within 2 months")
    }

    func testHasLoggedInWithin_FutureDate_ReturnsTrue() throws {
        // Given: A login date in the future (edge case)
        let loginDate = Calendar.current.date(byAdding: .day, value: 1, to: Date())!

        // When: Checking if logged in within 1 day
        let result = try hasLoggedInWithin(loginDate: loginDate, component: .day, value: 1)

        // Then: Should return true (future dates are "recent")
        XCTAssertTrue(result, "Future login date should be considered within threshold")
    }

    // MARK: - LastLogError Tests

    func testLastLogError_FailedToCalculateCutoffDate_HasCorrectDescription() {
        // Given: A failedToCalculateCutoffDate error
        let error = LastLogError.failedToCalculateCutoffDate

        // When: Getting the error description
        let description = error.errorDescription

        // Then: Should have a meaningful description
        XCTAssertNotNil(description)
        XCTAssertEqual(description, "Failed to calculate cutoff date.")
    }

    func testLastLogError_FailedToRetrieveLastLoginDate_HasCorrectDescription() {
        // Given: A failedToRetrieveLastLoginDate error with a message
        let errorMessage = "Command not found"
        let error = LastLogError.failedToRetrieveLastLoginDate(errorMessage)

        // When: Getting the error description
        let description = error.errorDescription

        // Then: Should include the error message
        XCTAssertNotNil(description)
        XCTAssertTrue(description!.contains(errorMessage))
        XCTAssertEqual(description, "Failed to retrieve last login date: \(errorMessage)")
    }

    // MARK: - Integration Tests
    // Note: getLastLog() is harder to test because it executes system commands
    // In a real-world scenario, you'd want to refactor it to accept a
    // dependency injection for the Process execution, or use integration tests
    // that run on actual macOS systems with known test users.

    func testGetLastLog_WithInvalidUser_ThrowsError() {
        // Given: A username that doesn't exist
        let invalidUsername = "nonexistent_user_\(UUID().uuidString)"

        // When/Then: Getting last log should throw an error
        XCTAssertThrowsError(try getLastLog(forUser: invalidUsername)) { error in
            // Verify it's the correct error type
            XCTAssertTrue(error is LastLogError)
            if case LastLogError.failedToRetrieveLastLoginDate(let message) = error {
                // The error message should indicate no login entries were found
                XCTAssertTrue(message.contains("No login entries found") ||
                            message.contains("failed") ||
                            message.lowercased().contains("error"),
                            "Error message should indicate failure: \(message)")
            } else {
                XCTFail("Expected failedToRetrieveLastLoginDate error")
            }
        }
    }
}
