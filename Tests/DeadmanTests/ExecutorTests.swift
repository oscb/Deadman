import XCTest
@testable import DeadmanLib

final class ExecutorTests: XCTestCase {

    // MARK: - Successful Command Execution Tests

    func testExecuteCommand_SimpleEcho_ReturnsOutput() throws {
        // Given: A simple echo command
        let command = "echo 'Hello, World!'"

        // When: Executing the command
        let output = try executeCommand(command: command)

        // Then: Should return the echoed text
        XCTAssertNotNil(output)
        XCTAssertTrue(output!.contains("Hello, World!"))
    }

    func testExecuteCommand_WithOutput_ReturnsOutput() throws {
        // Given: A command that produces output
        let command = "echo 'test output'"

        // When: Executing the command
        let output = try executeCommand(command: command)

        // Then: Should return the output
        XCTAssertNotNil(output)
        XCTAssertTrue(output!.trimmingCharacters(in: .whitespacesAndNewlines) == "test output")
    }

    func testExecuteCommand_MultiLineOutput_ReturnsAllLines() throws {
        // Given: A command that produces multiple lines
        let command = "printf 'line1\\nline2\\nline3'"

        // When: Executing the command
        let output = try executeCommand(command: command)

        // Then: Should return all lines
        XCTAssertNotNil(output)
        XCTAssertTrue(output!.contains("line1"))
        XCTAssertTrue(output!.contains("line2"))
        XCTAssertTrue(output!.contains("line3"))
    }

    func testExecuteCommand_WithPwd_ReturnsCurrentDirectory() throws {
        // Given: The pwd command
        let command = "pwd"

        // When: Executing the command
        let output = try executeCommand(command: command)

        // Then: Should return a valid directory path
        XCTAssertNotNil(output)
        XCTAssertTrue(output!.starts(with: "/"))
        XCTAssertFalse(output!.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    func testExecuteCommand_WithEnvironmentVariable_Works() throws {
        // Given: A command that uses an environment variable
        let command = "echo $HOME"

        // When: Executing the command
        let output = try executeCommand(command: command)

        // Then: Should return the home directory
        XCTAssertNotNil(output)
        XCTAssertFalse(output!.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    func testExecuteCommand_WithPipe_Works() throws {
        // Given: A command with a pipe
        let command = "echo 'hello world' | tr a-z A-Z"

        // When: Executing the command
        let output = try executeCommand(command: command)

        // Then: Should return the uppercase version
        XCTAssertNotNil(output)
        XCTAssertTrue(output!.contains("HELLO WORLD"))
    }

    // MARK: - Error Handling Tests

    func testExecuteCommand_WithInvalidCommand_ThrowsError() {
        // Given: An invalid command that doesn't exist
        let command = "nonexistent_command_12345"

        // When/Then: Should throw an error
        XCTAssertThrowsError(try executeCommand(command: command)) { error in
            // Verify it's the correct error type
            XCTAssertTrue(error is CommandExecutionError)
            if case CommandExecutionError.executionFailed(let message) = error {
                // The error message should indicate the command wasn't found
                XCTAssertTrue(message.lowercased().contains("not found") ||
                            message.lowercased().contains("command") ||
                            !message.isEmpty,
                            "Error message should indicate command failure: \(message)")
            } else {
                XCTFail("Expected executionFailed error")
            }
        }
    }

    func testExecuteCommand_WithCommandThatExitsNonZero_ThrowsError() {
        // Given: A command that exits with non-zero status
        let command = "exit 1"

        // When/Then: Should throw an error
        XCTAssertThrowsError(try executeCommand(command: command)) { error in
            // Verify it's the correct error type
            XCTAssertTrue(error is CommandExecutionError)
        }
    }

    func testExecuteCommand_WithSyntaxError_ThrowsError() {
        // Given: A command with syntax errors
        let command = "if [ then ]"  // Invalid bash syntax

        // When/Then: Should throw an error
        XCTAssertThrowsError(try executeCommand(command: command)) { error in
            // Verify it's the correct error type
            XCTAssertTrue(error is CommandExecutionError)
        }
    }

    // MARK: - CommandExecutionError Tests

    func testCommandExecutionError_HasCorrectDescription() {
        // Given: A CommandExecutionError with a message
        let errorMessage = "File not found"
        let error = CommandExecutionError.executionFailed(errorMessage)

        // When: Getting the error description
        let description = error.errorDescription

        // Then: Should include the error message
        XCTAssertNotNil(description)
        XCTAssertTrue(description!.contains(errorMessage))
        XCTAssertTrue(description!.contains("Command execution failed"))
    }

    // MARK: - Edge Cases

    func testExecuteCommand_WithEmptyCommand_HandlesGracefully() {
        // Given: An empty command
        let command = ""

        // When: Executing the command
        // Note: Empty commands might be handled differently by different shells
        // Some shells return immediately with success, others might error
        do {
            let output = try executeCommand(command: command)
            // If it succeeds, output should be nil or empty
            if let output = output {
                XCTAssertTrue(output.isEmpty || output.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        } catch {
            // If it errors, that's also acceptable behavior
            XCTAssertTrue(error is CommandExecutionError)
        }
    }

    func testExecuteCommand_WithSpecialCharacters_Works() throws {
        // Given: A command with special characters
        let command = "echo 'test@#$%^&*()'"

        // When: Executing the command
        let output = try executeCommand(command: command)

        // Then: Should handle special characters correctly
        XCTAssertNotNil(output)
        XCTAssertTrue(output!.contains("test@#$%^&*()"))
    }

    func testExecuteCommand_WithLongOutput_ReturnsAllOutput() throws {
        // Given: A command that produces a lot of output
        let command = "seq 1 100"

        // When: Executing the command
        let output = try executeCommand(command: command)

        // Then: Should return all output
        XCTAssertNotNil(output)
        XCTAssertTrue(output!.contains("1"))
        XCTAssertTrue(output!.contains("50"))
        XCTAssertTrue(output!.contains("100"))
    }
}
