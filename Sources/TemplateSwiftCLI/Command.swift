import ArgumentParser
import SystemPackage

import func TemplateSwift.greet

@main
struct Command: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "template-swift",
    abstract: "Starting point for umpty Swift projects",
    discussion: """
      Example: template-swift umpty

      Exit codes: 0 success, 1 failure, 2 wrong usage.
      """,
    version: "0.1.0"
  )

  @Argument(help: "Who to greet.")
  var name = "world"

  func run() throws {
    try FileDescriptor.standardOutput.writeAll("\(greet(name))\n".utf8)
  }

  static func main() {
    do {
      var command = try parseAsRoot()
      try command.run()
    } catch Errno.brokenPipe {
      return
    } catch  where exitCode(for: error) == .validationFailure {
      _ = try? FileDescriptor.standardError.writeAll("\(fullMessage(for: error))\n".utf8)
      exit(withError: ExitCode(2))
    } catch {
      exit(withError: error)
    }
  }
}
