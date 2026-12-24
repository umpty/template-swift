import Foundation
import Testing

private final class Anchor {}

private struct Result {
  let status: Int32
  let output: String
  let diagnostics: String
}

private func run(_ arguments: String..., into output: FileHandle? = nil) throws -> Result {
  let bundle = Bundle(for: Anchor.self).bundleURL
  let products = bundle.pathExtension == "xctest" ? bundle.deletingLastPathComponent() : bundle
  let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
  try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
  defer { try? FileManager.default.removeItem(at: directory) }
  let outputFile = directory.appending(path: "output")
  let diagnosticsFile = directory.appending(path: "diagnostics")
  try Data().write(to: outputFile)
  try Data().write(to: diagnosticsFile)
  let process = Process()
  process.executableURL = products.appending(path: "template-swift")
  process.arguments = arguments
  process.standardOutput = try output ?? FileHandle(forWritingTo: outputFile)
  process.standardError = try FileHandle(forWritingTo: diagnosticsFile)
  try process.run()
  process.waitUntilExit()
  return Result(
    status: process.terminationStatus,
    output: try String(contentsOf: outputFile, encoding: .utf8),
    diagnostics: try String(contentsOf: diagnosticsFile, encoding: .utf8)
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
  #expect(result.output.wholeMatch(of: /[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?\n/) != nil)
}

@Test func printsHelp() throws {
  let result = try run("--help")
  #expect(result.status == 0)
  #expect(result.output.contains("USAGE: template-swift"))
  #expect(result.output.contains("Exit codes: 0 success, 1 failure, 2 wrong usage."))
}

@Test func rejectsUnknownOption() throws {
  let result = try run("--unknown")
  #expect(result.status == 2)
  #expect(result.output.isEmpty)
  #expect(result.diagnostics.contains("Unknown option '--unknown'"))
  #expect(result.diagnostics.contains("Usage: template-swift"))
}

@Test func failsWhenOutputCannotBeWritten() throws {
  let result = try run(into: FileHandle(forReadingFrom: URL(filePath: "/dev/null")))
  #expect(result.status == 1)
  #expect(result.diagnostics.contains("Error: Bad file descriptor"))
}

@Test func stopsQuietlyWhenTheReaderIsGone() throws {
  let pipe = Pipe()
  try pipe.fileHandleForReading.close()
  let result = try run(into: pipe.fileHandleForWriting)
  #expect(result.status == 0 || result.status == SIGPIPE)
  #expect(result.diagnostics.isEmpty)
}
