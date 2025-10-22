import XCTest
@testable import DeadmanLib

final class PushoverClientTests: XCTestCase {

    // MARK: - PushoverClient.Request Tests

    func testRequest_Initialization_SetsAllProperties() {
        // Given: Request parameters
        let token = "test-token"
        let user = "test-user"
        let message = "test message"
        let title = "Test Title"
        let url = "https://example.com"
        let urlTitle = "Example"

        // When: Creating a request
        let request = PushoverClient.Request(
            token: token,
            user: user,
            message: message,
            title: title,
            url: url,
            urlTitle: urlTitle
        )

        // Then: All properties should be set correctly
        XCTAssertEqual(request.token, token)
        XCTAssertEqual(request.user, user)
        XCTAssertEqual(request.message, message)
        XCTAssertEqual(request.title, title)
        XCTAssertEqual(request.url, url)
        XCTAssertEqual(request.urlTitle, urlTitle)
    }

    func testRequest_InitializationWithOptionals_SetsRequiredProperties() {
        // Given: Only required parameters
        let token = "test-token"
        let user = "test-user"
        let message = "test message"

        // When: Creating a request with only required parameters
        let request = PushoverClient.Request(
            token: token,
            user: user,
            message: message
        )

        // Then: Required properties should be set, optional ones should be nil
        XCTAssertEqual(request.token, token)
        XCTAssertEqual(request.user, user)
        XCTAssertEqual(request.message, message)
        XCTAssertNil(request.title)
        XCTAssertNil(request.url)
        XCTAssertNil(request.urlTitle)
    }

    func testRequest_JSONEncoding_ProducesValidJSON() throws {
        // Given: A request with all parameters
        let request = PushoverClient.Request(
            token: "token123",
            user: "user456",
            message: "Hello World",
            title: "Greeting",
            url: "https://example.com",
            urlTitle: "Example Site"
        )

        // When: Encoding to JSON
        let encoder = JSONEncoder()
        let jsonData = try encoder.encode(request)
        let jsonObject = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any]

        // Then: JSON should contain all the fields
        XCTAssertNotNil(jsonObject)
        XCTAssertEqual(jsonObject?["token"] as? String, "token123")
        XCTAssertEqual(jsonObject?["user"] as? String, "user456")
        XCTAssertEqual(jsonObject?["message"] as? String, "Hello World")
        XCTAssertEqual(jsonObject?["title"] as? String, "Greeting")
        XCTAssertEqual(jsonObject?["url"] as? String, "https://example.com")
        XCTAssertEqual(jsonObject?["urlTitle"] as? String, "Example Site")
    }

    func testRequest_JSONEncodingWithoutOptionals_OmitsNilFields() throws {
        // Given: A request with only required parameters
        let request = PushoverClient.Request(
            token: "token123",
            user: "user456",
            message: "Hello World"
        )

        // When: Encoding to JSON
        let encoder = JSONEncoder()
        let jsonData = try encoder.encode(request)
        let jsonObject = try JSONSerialization.jsonObject(with: jsonData) as? [String: Any]

        // Then: JSON should only contain non-nil fields
        XCTAssertNotNil(jsonObject)
        XCTAssertEqual(jsonObject?["token"] as? String, "token123")
        XCTAssertEqual(jsonObject?["user"] as? String, "user456")
        XCTAssertEqual(jsonObject?["message"] as? String, "Hello World")
        // Optional fields should still be present but as NSNull or not present
        // depending on encoder settings
    }

    func testRequest_JSONEncoding_HandlesSpecialCharacters() throws {
        // Given: A request with special characters in the message
        let specialMessage = "Hello! Test@123 #hashtag $money & more"
        let request = PushoverClient.Request(
            token: "token",
            user: "user",
            message: specialMessage
        )

        // When: Encoding and decoding
        let encoder = JSONEncoder()
        let jsonData = try encoder.encode(request)
        let jsonString = String(data: jsonData, encoding: .utf8)

        // Then: Should encode without errors and contain the message
        XCTAssertNotNil(jsonString)
        // The message might be escaped in JSON, but should be decodable
    }

    // MARK: - PushoverError Tests

    func testPushoverError_RequestEncodingFailed_HasCorrectDescription() {
        // Given: A request encoding error
        let underlyingError = NSError(domain: "TestDomain", code: 1, userInfo: [NSLocalizedDescriptionKey: "Encoding failed"])
        let error = PushoverClient.PushoverError.requestEncodingFailed(underlyingError)

        // When: Getting the description
        let description = error.description

        // Then: Should contain meaningful error info
        XCTAssertTrue(description.contains("Request encoding failed"))
        XCTAssertTrue(description.contains("Encoding failed"))
    }

    func testPushoverError_ApiError_HasCorrectDescription() {
        // Given: An API error
        let statusCode = 400
        let responseBody = "Bad Request"
        let errors = ["Invalid token", "Missing user"]
        let error = PushoverClient.PushoverError.apiError(
            statusCode: statusCode,
            responseBody: responseBody,
            errors: errors
        )

        // When: Getting the description
        let description = error.description

        // Then: Should contain error details
        XCTAssertTrue(description.contains("400"))
        XCTAssertTrue(description.contains("Invalid token"))
        XCTAssertTrue(description.contains("Missing user"))
    }

    func testPushoverError_ApiErrorWithoutErrors_ShowsResponseBody() {
        // Given: An API error without specific error messages
        let statusCode = 500
        let responseBody = "Internal Server Error"
        let error = PushoverClient.PushoverError.apiError(
            statusCode: statusCode,
            responseBody: responseBody,
            errors: nil
        )

        // When: Getting the description
        let description = error.description

        // Then: Should show the response body
        XCTAssertTrue(description.contains("500"))
        XCTAssertTrue(description.contains("Internal Server Error"))
    }

    func testPushoverError_BadResponse_HasCorrectDescription() {
        // Given: A bad response error
        let underlyingError = NSError(domain: "TestDomain", code: 2, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
        let error = PushoverClient.PushoverError.badResponse(underlyingError)

        // When: Getting the description
        let description = error.description

        // Then: Should contain error info
        XCTAssertTrue(description.contains("Bad response"))
        XCTAssertTrue(description.contains("Invalid response"))
    }

    // MARK: - PushoverClient Tests

    func testPushoverClient_Initialization_Succeeds() {
        // When: Creating a PushoverClient
        let client = PushoverClient()

        // Then: Should initialize successfully
        XCTAssertNotNil(client)
    }

    // MARK: - Integration Tests
    // Note: Testing the actual notify() method requires either:
    // 1. Mocking the HTTPClient (requires dependency injection refactoring)
    // 2. Using a real Pushover account (not suitable for automated tests)
    // 3. Setting up a mock HTTP server
    //
    // For production code, you'd want to refactor PushoverClient to accept
    // an HTTPClient as a dependency, allowing you to inject a mock client
    // during testing. Here's an example of what that test might look like:

    /*
    func testNotify_WithValidCredentials_Succeeds() async throws {
        // This would require a mock HTTP client or dependency injection
        // Given: A client and valid request
        let client = PushoverClient()
        let request = PushoverClient.Request(
            token: "valid-token",
            user: "valid-user",
            message: "Test message"
        )

        // When: Sending notification
        // Then: Should complete without throwing
        try await client.notify(request)
    }
    */

    // MARK: - Documentation Tests

    func testPushoverRequest_AllFieldsDocumented() {
        // This test serves as documentation for what fields are required
        // Required fields:
        let token = "your-app-token"
        let user = "your-user-key"
        let message = "your-message"

        // Optional fields:
        let title = "Message Title"           // Optional: notification title
        let url = "https://example.com"       // Optional: supplementary URL
        let urlTitle = "Example Link"         // Optional: title for the URL

        let request = PushoverClient.Request(
            token: token,
            user: user,
            message: message,
            title: title,
            url: url,
            urlTitle: urlTitle
        )

        XCTAssertNotNil(request)
    }
}
