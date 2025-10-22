import Foundation
import AsyncHTTPClient
import NIOCore
import NIOFoundationCompat

public struct PushoverClient {

  public enum PushoverError: Error {
    case requestEncodingFailed(Error)
    case apiError(statusCode: Int, responseBody: String, errors: [String]?)
    case badResponse(Error)

    var description: String {
      switch self {
        case .requestEncodingFailed(let error):
          return "Request encoding failed: \(error.localizedDescription)"
        case .apiError(let statusCode, let responseBody, let errors):
          var desc = "API error: \(statusCode)"
          if let errors = errors, !errors.isEmpty {
            desc += " Errors: \(errors.joined(separator: ", "))"
          } else {
            desc += " Response: \(responseBody)"
          }
          return desc
        case .badResponse(let error):
          return "Bad response: \(error.localizedDescription)"
      }
    }
  }

  public struct Request: Encodable {
    let token: String
    let user: String
    let message: String
    let title: String?
    let url: String?
    let urlTitle: String?

    public init(token: String, user: String, message: String, title: String? = nil, url: String? = nil, urlTitle: String? = nil) {
      self.token = token
      self.user = user
      self.message = message
      self.title = title
      self.url = url
      self.urlTitle = urlTitle
    }
  }

  private struct PushoverResponse: Decodable {
    let status: Int 
    let errors: [String]?
    let request: String?
  }

  public init() {}

  public func notify(_ notification: Request) async throws {
    var request = HTTPClientRequest(url: "https://api.pushover.net/1/messages.json")
    request.method = .POST
    request.headers.add(name: "Content-Type", value: "application/json")
    
    do {
      let payload = try JSONEncoder().encode(notification)
      request.body = .bytes(payload)
    } catch {
      throw PushoverError.requestEncodingFailed(error)
    }

    let response = try await HTTPClient.shared.execute(request, timeout: .seconds(10))

    do {
      let responseBody = try await response.body.collect(upTo: 1024 * 1024)
      let pushoverRes = try JSONDecoder().decode(PushoverResponse.self, from: responseBody)
      if pushoverRes.status != 1 {
        throw PushoverError.apiError(statusCode: pushoverRes.status, responseBody: String(buffer: responseBody), errors: pushoverRes.errors)
      }
    } catch let error as PushoverError {
      throw error
    } catch {
      throw PushoverError.badResponse(error)
    }
  }
}