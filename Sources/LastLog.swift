import Foundation

public enum LastLogError: Error, LocalizedError {
  case failedToCalculateCutoffDate
  case failedToRetrieveLastLoginDate(String)

  public var errorDescription: String? {
    switch self {
    case .failedToCalculateCutoffDate:
      return "Failed to calculate cutoff date."
    case .failedToRetrieveLastLoginDate(let error):
      return "Failed to retrieve last login date: \(error)"
    }
  }
}

public func getLastLog(forUser username: String) throws -> Date {
  let process = Process()
  let pipe = Pipe()
  let errorPipe = Pipe()

  process.executableURL = URL(fileURLWithPath: "/usr/bin/last")
  process.arguments = [
    "-n", "1", // Get the last login entry
    "-y", // Show year
    username
  ]

  process.standardOutput = pipe
  process.standardError = errorPipe

  do {
    try process.run()
    process.waitUntilExit()

    let data = try pipe.fileHandleForReading.readToEnd()
    let errorData = try errorPipe.fileHandleForReading.readToEnd()

    if let errorData, 
      let errorString = String(data: errorData, encoding: .utf8),
      !errorString.isEmpty {
      throw LastLogError.failedToRetrieveLastLoginDate("\(errorString)")
    }

    guard let outputData = data,
          let outputString = String(data: outputData, encoding: .utf8) else {
      throw LastLogError.failedToRetrieveLastLoginDate("No output data received.")
    }

    let lines = outputString.split(separator: "\n")
    guard let lastLine = lines.first else {
      throw LastLogError.failedToRetrieveLastLoginDate("No login entries found for user \(username)")
    }

    let components = lastLine.split(separator: " ")
    // Output is like: 
    // oscb       ttys009                         Thu Jul 10 2025 15:05 - 15:05  (00:00)
    let dateString = components[3...6].joined(separator: " ")

    let dateFormatter = DateFormatter()
    dateFormatter.dateFormat = "MMM dd yyyy HH:mm"
    dateFormatter.locale = Locale(identifier: "en_US_POSIX")
    guard let date = dateFormatter.date(from: dateString) else {
      throw LastLogError.failedToRetrieveLastLoginDate("Failed to parse date from last login entry. Received: \(dateString)")
    }
    return date
  } catch {
    throw LastLogError.failedToRetrieveLastLoginDate(error.localizedDescription)
  }
}

public func hasLoggedInWithin(loginDate: Date, component: Calendar.Component, value: Int) throws -> Bool {
  guard let cutoffDate = Calendar.current.date(byAdding: component, value: -value, to: Date()) else {
    throw LastLogError.failedToCalculateCutoffDate
  }

  return loginDate > cutoffDate
}
