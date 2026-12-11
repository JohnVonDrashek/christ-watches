let list = WordList("# a note\n\n  Damn \nidiot*\nshut up\nyou're dumb\n")
var failures = 0

/// `<` is backspace, `^` is delete-word, `|` is Return or a click, `~` is Escape.
func hits(_ keys: String) -> Int {
    var buffer = TypingBuffer(list: list)
    var count = 0
    for k in keys {
        switch k {
        case "<": buffer.backspace()
        case "^": buffer.deleteWord()
        case "~": buffer.forget()
        case "|": if buffer.finish() { count += 1 }
        default: if buffer.type(k) { count += 1 }
        }
    }
    return count
}

func expect(_ keys: String, _ wanted: Int) {
    let got = hits(keys)
    if got != wanted { failures += 1; print("FAIL \"\(keys)\": wanted \(wanted), got \(got)") }
}

expect("damn ", 1)
expect("DAMN!", 1)
expect("damn|", 1)
expect("damn", 0)              // not finished yet
expect("damnation ", 0)
expect("goddamn ", 0)
expect("\"damn\" ", 1)
expect("'damn' ", 1)
expect("damn   ", 1)           // extra spaces don't count twice
expect("damn damn ", 2)
expect("damn<<<<hello ", 0)    // erased before finishing
expect("damm<n ", 1)           // fixed a typo
expect("damn^hello ", 0)
expect("damn~|", 0)
expect("idiots ", 1)
expect("idiotic.", 1)
expect("idio ", 0)
expect("shut up ", 1)
expect("shut  up|", 1)
expect("please shut up now ", 1)
expect("shut the door, hurry up ", 0)
expect("shut|up ", 0)
expect("you’re dumb ", 1)      // curly apostrophe
expect("a note ", 0)           // comment line in the list
expect(String(repeating: "hello there ", count: 50) + "damn ", 1)

var buffer = TypingBuffer(list: list)
for c in String(repeating: "hello there ", count: 500) { _ = buffer.type(c) }
if buffer.recent.count > 60 { failures += 1; print("FAIL buffer holds \(buffer.recent.count) characters") }

print(failures == 0 ? "All passed" : "\(failures) failed")
if failures > 0 { fatalError() }
