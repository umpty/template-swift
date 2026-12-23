import TemplateSwift
import Testing

@Test func greetsByName() {
  #expect(greet("world") == "hello, world")
}
