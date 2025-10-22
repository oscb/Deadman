# Testing Guide for Swift CLI Projects

This guide explains how testing works in Swift CLI projects, why tests are structured the way they are, and best practices for writing maintainable tests.

## Table of Contents
1. [Why Testing Matters](#why-testing-matters)
2. [Project Structure for Testing](#project-structure-for-testing)
3. [Understanding XCTest](#understanding-xctest)
4. [Test Anatomy](#test-anatomy)
5. [Testing Strategies](#testing-strategies)
6. [Running Tests](#running-tests)
7. [Common Patterns](#common-patterns)
8. [Challenges and Solutions](#challenges-and-solutions)

---

## Why Testing Matters

Testing provides several critical benefits:

1. **Confidence**: Tests verify your code works as expected
2. **Regression Prevention**: Catch bugs when making changes
3. **Documentation**: Tests show how your code should be used
4. **Design Feedback**: Hard-to-test code often indicates design issues
5. **Refactoring Safety**: Change implementation without fear

---

## Project Structure for Testing

### The Library/Executable Split

For Swift CLI projects, you need to separate your logic from the executable:

```
Deadman/
├── Package.swift              # Package configuration
├── Sources/
│   ├── Deadman.swift         # Core logic (in DeadmanLib)
│   ├── LastLog.swift         # More logic (in DeadmanLib)
│   ├── Executor.swift        # More logic (in DeadmanLib)
│   ├── PushoverClient.swift  # More logic (in DeadmanLib)
│   └── Main/
│       └── main.swift        # Executable entry point
└── Tests/
    └── DeadmanTests/
        ├── LastLogTests.swift
        ├── ExecutorTests.swift
        └── PushoverClientTests.swift
```

### Why This Structure?

**Problem**: Swift Package Manager doesn't allow test targets to import executable targets.

**Solution**: Create two targets:
1. **Library Target** (`DeadmanLib`): Contains all the logic
2. **Executable Target** (`Deadman`): Thin wrapper that calls the library

In `Package.swift`:

```swift
targets: [
    // Library with all the logic
    .target(
        name: "DeadmanLib",
        dependencies: [...],
        path: "Sources"
    ),
    // Thin executable wrapper
    .executableTarget(
        name: "Deadman",
        dependencies: ["DeadmanLib"],
        path: "Sources/Main"
    ),
    // Tests can import the library
    .testTarget(
        name: "DeadmanTests",
        dependencies: ["DeadmanLib"]
    )
]
```

The executable's `main.swift` is just:

```swift
import DeadmanLib

Deadman.main()  // Call into the library
```

### Making Code Testable

To test code from a library, it must be `public`:

```swift
// Before (internal by default)
func hasLoggedInWithin(...) -> Bool { }

// After (testable)
public func hasLoggedInWithin(...) -> Bool { }
```

**What needs to be public:**
- Functions you want to test
- Types (structs, enums, classes)
- Properties and methods on those types
- Error types and their properties
- Initializers

---

## Understanding XCTest

XCTest is Swift's built-in testing framework.

### Basic Structure

```swift
import XCTest
@testable import DeadmanLib  // Imports the module to test

final class MyTests: XCTestCase {

    func testSomething() {
        // Your test code here
    }
}
```

### Key Components

1. **`import XCTest`**: Brings in the testing framework
2. **`@testable import DeadmanLib`**: Imports your code with access to `internal` members
3. **`XCTestCase`**: Base class for all test classes
4. **`final`**: Optimization hint (test classes aren't subclassed)
5. **`func test...`**: Test methods must start with "test"

### Assertions

XCTest provides assertions to verify behavior:

```swift
// Check equality
XCTAssertEqual(actual, expected)
XCTAssertNotEqual(actual, notExpected)

// Check boolean conditions
XCTAssertTrue(condition)
XCTAssertFalse(condition)

// Check nil/non-nil
XCTAssertNil(value)
XCTAssertNotNil(value)

// Check errors
XCTAssertThrowsError(try functionThatThrows())
XCTAssertNoThrow(try functionThatShouldNotThrow())
```

---

## Test Anatomy

### The Given-When-Then Pattern

Tests follow a clear structure:

```swift
func testHasLoggedInWithin_RecentLogin_ReturnsTrue() throws {
    // GIVEN: Set up the test conditions
    let loginDate = Calendar.current.date(byAdding: .hour, value: -1, to: Date())!

    // WHEN: Execute the code being tested
    let result = try hasLoggedInWithin(loginDate: loginDate, component: .day, value: 1)

    // THEN: Verify the results
    XCTAssertTrue(result, "Login 1 hour ago should be within 1 day")
}
```

**Why this pattern?**
- **Given**: Makes test preconditions clear
- **When**: Shows exactly what's being tested
- **Then**: Explicit about expected outcomes
- **Readable**: Anyone can understand what the test does

### Test Naming

Test names should be descriptive: `test<Function>_<Scenario>_<ExpectedBehavior>`

Examples:
```swift
testHasLoggedInWithin_RecentLogin_ReturnsTrue()
testHasLoggedInWithin_OldLogin_ReturnsFalse()
testExecuteCommand_InvalidCommand_ThrowsError()
```

Benefits:
- Understand what's tested without reading the code
- Failed test names tell you what broke
- Acts as documentation

---

## Testing Strategies

### 1. Unit Tests

Test individual functions in isolation:

```swift
func testHasLoggedInWithin_RecentLogin_ReturnsTrue() throws {
    let loginDate = Calendar.current.date(byAdding: .hour, value: -1, to: Date())!
    let result = try hasLoggedInWithin(loginDate: loginDate, component: .day, value: 1)
    XCTAssertTrue(result)
}
```

**When to use**: Testing pure logic, calculations, data transformations

### 2. Integration Tests

Test multiple components working together:

```swift
func testGetLastLog_WithInvalidUser_ThrowsError() {
    let invalidUsername = "nonexistent_user_\(UUID().uuidString)"
    XCTAssertThrowsError(try getLastLog(forUser: invalidUsername))
}
```

**When to use**: Testing system interactions, command execution, file I/O

### 3. Error Testing

Verify error conditions are handled correctly:

```swift
func testExecuteCommand_WithInvalidCommand_ThrowsError() {
    let command = "nonexistent_command_12345"

    XCTAssertThrowsError(try executeCommand(command: command)) { error in
        XCTAssertTrue(error is CommandExecutionError)
        if case CommandExecutionError.executionFailed(let message) = error {
            XCTAssertTrue(message.lowercased().contains("not found"))
        }
    }
}
```

**When to use**: Testing error cases, validation, edge conditions

### 4. Boundary Testing

Test edge cases and boundaries:

```swift
func testHasLoggedInWithin_ExactBoundary_ReturnsFalse() throws {
    // Test the exact boundary (7 days + 1 minute)
    let loginDate = Calendar.current.date(byAdding: .day, value: -7, to: Date())!
    let slightlyOlder = Calendar.current.date(byAdding: .minute, value: -1, to: loginDate)!

    let result = try hasLoggedInWithin(loginDate: slightlyOlder, component: .day, value: 7)
    XCTAssertFalse(result)
}
```

**When to use**: Testing boundaries (min/max values, exact thresholds)

### 5. Property Testing

Test properties of data structures:

```swift
func testRequest_JSONEncoding_ProducesValidJSON() throws {
    let request = PushoverClient.Request(token: "token", user: "user", message: "msg")
    let jsonData = try JSONEncoder().encode(request)
    let jsonObject = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any]

    XCTAssertNotNil(jsonObject)
    XCTAssertEqual(jsonObject?["token"] as? String, "token")
}
```

**When to use**: Testing serialization, encoding/decoding, data structures

---

## Running Tests

### Command Line

```bash
# Run all tests
swift test

# Run tests with verbose output
swift test --verbose

# Run specific test
swift test --filter LastLogTests

# Run in parallel
swift test --parallel
```

### Xcode

1. Open the project: `open Package.swift`
2. Press `Cmd+U` to run all tests
3. Click the diamond next to a test to run it individually
4. View results in the Test Navigator (Cmd+6)

### Continuous Integration

Tests should run automatically on:
- Every commit
- Every pull request
- Before deployment

Example GitHub Actions:

```yaml
name: Tests
on: [push, pull_request]
jobs:
  test:
    runs-on: macos-latest
    steps:
      - uses: actions/checkout@v2
      - name: Run tests
        run: swift test
```

---

## Common Patterns

### Setup and Teardown

Run code before/after each test:

```swift
class MyTests: XCTestCase {
    var testClient: PushoverClient!

    override func setUp() {
        super.setUp()
        testClient = PushoverClient()
    }

    override func tearDown() {
        testClient = nil
        super.tearDown()
    }
}
```

### Async Testing

For async/await code:

```swift
func testAsyncFunction() async throws {
    let result = await someAsyncFunction()
    XCTAssertEqual(result, expectedValue)
}
```

### Custom Assertions

Create reusable assertions:

```swift
func assertDateIsRecent(_ date: Date, file: StaticString = #file, line: UInt = #line) {
    let hourAgo = Calendar.current.date(byAdding: .hour, value: -1, to: Date())!
    XCTAssertTrue(date > hourAgo, "Date should be recent", file: file, line: line)
}
```

### Test Helpers

Extract common test setup:

```swift
extension LastLogTests {
    func makeDate(daysAgo: Int) -> Date {
        Calendar.current.date(byAdding: .day, value: -daysAgo, to: Date())!
    }
}

func testExample() {
    let date = makeDate(daysAgo: 7)
    // Use date in test...
}
```

---

## Challenges and Solutions

### Challenge 1: Testing System Commands

**Problem**: Functions like `getLastLog()` execute system commands, making them hard to test.

**Solutions**:

1. **Test with invalid inputs** (what we did):
```swift
func testGetLastLog_WithInvalidUser_ThrowsError() {
    XCTAssertThrowsError(try getLastLog(forUser: "nonexistent"))
}
```

2. **Dependency Injection** (better for production):
```swift
protocol CommandExecutor {
    func execute(_ command: String) throws -> String
}

func getLastLog(forUser username: String, executor: CommandExecutor) throws -> Date {
    // Use executor instead of Process directly
}
```

3. **Integration Tests**: Run on real systems with known test data

### Challenge 2: Testing Network Calls

**Problem**: `PushoverClient.notify()` makes HTTP calls to external services.

**Solutions**:

1. **Test the data structures** (what we did):
```swift
func testRequest_JSONEncoding_ProducesValidJSON() throws {
    // Test encoding without making network calls
}
```

2. **Dependency Injection** (best practice):
```swift
protocol HTTPClient {
    func execute(_ request: HTTPRequest) async throws -> HTTPResponse
}

struct PushoverClient {
    let httpClient: HTTPClient

    func notify(_ notification: Request) async throws {
        // Use injected client
    }
}
```

3. **Mock Server**: Use a local HTTP server for integration tests

### Challenge 3: Testing with External Dependencies

**Problem**: Code depends on environment, files, or services.

**Solutions**:

1. **Environment variables**: Test environment setup
2. **Temporary files**: Create and clean up test files
3. **Mocks/Stubs**: Replace dependencies with test doubles

---

## Best Practices

### DO:

✅ Write tests for all public APIs
✅ Test error conditions, not just happy paths
✅ Use descriptive test names
✅ Keep tests simple and focused
✅ Test behavior, not implementation
✅ Run tests frequently
✅ Make tests fast (< 1 second each)
✅ Test edge cases and boundaries

### DON'T:

❌ Test private implementation details
❌ Write tests that depend on each other
❌ Use real network calls in unit tests
❌ Test framework code (trust Swift/Foundation)
❌ Write flaky tests (pass sometimes, fail sometimes)
❌ Ignore failing tests
❌ Copy-paste test code (use helpers)

---

## What We Tested

### LastLogTests
- ✅ Date comparison logic (`hasLoggedInWithin`)
- ✅ Boundary conditions (exact thresholds)
- ✅ Different time components (days, hours, months)
- ✅ Error handling and error messages
- ✅ Edge cases (future dates, invalid users)

### ExecutorTests
- ✅ Command execution with output
- ✅ Multi-line output handling
- ✅ Environment variables
- ✅ Pipes and shell features
- ✅ Error cases (invalid commands, non-zero exits)
- ✅ Special characters and edge cases

### PushoverClientTests
- ✅ Data structure initialization
- ✅ JSON encoding/decoding
- ✅ Error type descriptions
- ✅ Optional vs required fields
- ✅ Special character handling

### What's Not Tested (Yet)

- 🔄 Actual system command execution (requires mocking or integration tests)
- 🔄 Network calls to Pushover API (requires HTTP mocking)
- 🔄 Complete end-to-end workflows (requires integration test setup)

---

## Next Steps

1. **Run the tests**: `swift test`
2. **Add more tests**: As you add features, add tests
3. **Refactor for testability**: Consider dependency injection for better testing
4. **Set up CI**: Automate test runs on every commit
5. **Measure coverage**: Use `swift test --enable-code-coverage`

---

## Additional Resources

- [Swift Testing Documentation](https://developer.apple.com/documentation/xctest)
- [XCTest Assertions](https://developer.apple.com/documentation/xctest/assertions)
- [Swift Package Manager Testing](https://github.com/apple/swift-package-manager/blob/main/Documentation/Usage.md#testing)
- [Testing Best Practices](https://martinfowler.com/articles/practical-test-pyramid.html)

---

## Summary

Testing Swift CLI projects requires:

1. **Proper structure**: Library/executable split for testability
2. **Public APIs**: Make code `public` to test it
3. **Good patterns**: Given-When-Then, descriptive names
4. **Multiple strategies**: Unit, integration, error, boundary tests
5. **Practical tradeoffs**: Mock external dependencies, test what matters

The tests we've written provide a solid foundation. They verify core logic, handle errors gracefully, and document expected behavior. As the project grows, continue adding tests to maintain confidence in your code.

Happy testing! 🧪
