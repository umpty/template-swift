import Testing

@testable import TemplateSwift

@Test func greetsByName() {
  #expect(greet("world") == "hello, world")
}
