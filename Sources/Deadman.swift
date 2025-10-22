import ArgumentParser
import Foundation

@main
public struct Deadman: AsyncParsableCommand {

    @Option(name: .shortAndLong, help: "The user to check last login for")
    public var user: String

    @Flag(name: .shortAndLong, help: "Enable dry run mode")
    public var dryRun: Bool = false

    @Option(name: .shortAndLong, help: "Number of days to trigger the action after last login")
    public var triggerThreshold: Int = 7

    @Option(name: .shortAndLong, help: "Number of days to trigger the a warning after last login")
    public var warningThreshold: Int = 1

    @Option(name: .shortAndLong, help: "Command to trigger")
    public var command: String

    @Option(name: .long, help: "Pushover Token")
    public var pushoverToken: String?

    @Option(name: .long, help: "Pushover User")
    public var pushoverUser: String?


    private enum CodingKeys: String, CodingKey {
        case user, dryRun, triggerThreshold, warningThreshold, command, pushoverToken, pushoverUser
    }

    public init() {}

    public func run() async throws {
      print("Dry run: \(dryRun)")

      var shouldTrigger = false
      var shouldWarn = false

      // Check if the user has logged in within the bounds
      do {
        let lastLoginDate = try getLastLog(forUser: user)
        shouldTrigger = try !hasLoggedInWithin(loginDate: lastLoginDate, component: .day, value: triggerThreshold)

        if !shouldTrigger {
          shouldWarn = try !hasLoggedInWithin(loginDate: lastLoginDate, component: .day, value: warningThreshold)
        }

        print("\(user) last login: \(lastLoginDate)")
      } catch {
        print("Error checking last login: \(error)")
        return
      }

      if shouldWarn {
        // Notify the user if there's a warning
        let warningMessage = "\(user) has not logged in for over \(warningThreshold) days."
        await notify(warningMessage, title: "⚠️ Warning!")
        print("Warning: \(warningMessage)")
        return
      }
      
      if shouldTrigger {
        print("Triggering command: \(command)")
        if !dryRun {
          let result = try executeCommand(
            command: command
          ) ?? "None"
          print("Command output: \(result)")
          await notify("Command:\(command)\n\n# Output:\n\(result)", title: "☠️ Deadman Executed")
        }
      }
    }

    private func notify(_ message: String, title: String? = nil) async {
      guard let pushoverToken, let pushoverUser else {
        print("Pushover token or user is not set. Skipping notification.")
        return
      }

      let pushoverClient: PushoverClient = PushoverClient()
      do {
        try await pushoverClient.notify(PushoverClient.Request(
          token: pushoverToken,
          user: pushoverUser,
          message: message,
          title: title
        ))
      } catch {
        print("Failed to send notification: \(error)")
      }
    }
}