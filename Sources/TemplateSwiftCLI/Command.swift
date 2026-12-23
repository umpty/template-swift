import ArgumentParser
import Foundation

import func TemplateSwift.greet

@main
struct Command: ParsableCommand {
  static let configuration = CommandConfiguration(
    commandName: "template-swift",
    abstract: "Starting point for umpty Swift projects",
    discussion: "Example: template-swift umpty",
    version: "0.1.0"
  )

  @Argument(help: "Who to greet.")
  var name = "world"

  func run() {
    print(greet(name))
  }

  static func main() {
    do {
      var command = try parseAsRoot()
      try command.run()
    } catch {
      guard exitCode(for: error) == .validationFailure else {
        exit(withError: error)
      }
      FileHandle.standardError.write(Data("\(fullMessage(for: error))\n".utf8))
      Foundation.exit(2)
    }
  }
}
