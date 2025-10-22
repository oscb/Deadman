import Foundation

public enum CommandExecutionError: Error, LocalizedError {
  case executionFailed(String)

  public var errorDescription: String? {
    switch self {
    case .executionFailed(let message):
      return "Command execution failed: \(message)"
    }
  }
}

public func executeCommand(command: String) throws -> String? {
  let process = Process()
  let pipe = Pipe()

  let errorPipe = Pipe()

  let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
  process.executableURL = URL(fileURLWithPath: shell)
  process.arguments = ["-c", command]
  process.standardOutput = pipe
  process.standardError = errorPipe

  do {
    try process.run()
    process.waitUntilExit()

    let data = try pipe.fileHandleForReading.readToEnd()
    let errorData = try errorPipe.fileHandleForReading.readToEnd()

    if let errorData,
       let errorString = String(data:errorData, encoding: .utf8),
       !errorString.isEmpty {
        throw CommandExecutionError.executionFailed(errorString)
    }

    guard let data = data else {
      return nil
    }
    return String(data: data, encoding: .utf8)
  } catch {
    throw CommandExecutionError.executionFailed(error.localizedDescription)
  }
}