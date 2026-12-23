import Foundation
import Testing

private final class Anchor {}

private struct Result {
  let status: Int32
  let output: String
  let diagnostics: String
}

private func run(_ arguments: String...) throws -> Result {
  let bundle = Bundle(for: Anchor.self).bundleURL
  let products = bundle.pathExtension == "xctest" ? bundle.deletingLastPathComponent() : bundle
  let process = Process()
  let output = Pipe()
  let diagnostics = Pipe()
  process.executableURL = products.appending(path: "template-swift")
  process.arguments = arguments
  process.standardOutput = output
  process.standardError = diagnostics
  try process.run()
  let outputData = try output.fileHandleForReading.readToEnd() ?? Data()
  let diagnosticsData = try diagnostics.fileHandleForReading.readToEnd() ?? Data()
  process.waitUntilExit()
  return Result(
    status: process.terminationStatus,
    output: String(decoding: outputData, as: UTF8.self),
    diagnostics: String(decoding: diagnosticsData, as: UTF8.self)
  )
}

@Test func greetsTheWorldByDefault() throws {
  let result = try run()
  #expect(result.status == 0)
  #expect(result.output == "hello, world\n")
}

@Test func greetsTheGivenName() throws {
  let result = try run("umpty")
  #expect(result.status == 0)
  #expect(result.output == "hello, umpty\n")
}

@Test func printsVersion() throws {
  let result = try run("--version")
  #expect(result.status == 0)
  #expect(result.output == "0.1.0\n")
}

@Test func printsHelp() throws {
  let result = try run("--help")
  #expect(result.status == 0)
  #expect(result.output.contains("USAGE: template-swift"))
}

@Test func rejectsUnknownOption() throws {
  let result = try run("--unknown")
  #expect(result.status == 2)
  #expect(result.output.isEmpty)
  #expect(result.diagnostics.contains("Unknown option '--unknown'"))
}
