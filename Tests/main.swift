let list = WordList("# a note\n\n  Damn \nidiot*\nshut up\nyou're dumb\n")
var failures = 0

/// `<` is backspace, `^` is delete-word, `|` is Return or a click, `~` is Escape.
func hits(_ keys: String, capsLock: Bool) -> Int {
    var buffer = TypingBuffer(list: list)
    var count = 0
    for k in keys {
        switch k {
        case "<": buffer.backspace()
        case "^": buffer.deleteWord()
        case "~": buffer.forget()
        case "|": if buffer.finish() { count += 1 }
        default: if buffer.type(k, capsLock: capsLock) { count += 1 }
        }
    }
    return count
}

func expect(_ keys: String, _ wanted: Int, capsLock: Bool = false) {
    let got = hits(keys, capsLock: capsLock)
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

expect("WHY ARE YOU LIKE THI", 1)   // 20 characters
expect("WHY ARE YOU LIKE TH", 0)    // 19
expect("AAAAAAAAAAAAAAAAAAAA", 1, capsLock: true)
expect("WHY!!!!!!!!!!!!!!!!!!", 1, capsLock: true)
expect("WHY ARE YOU LIKE THI", 1, capsLock: true)
expect("WHY ARE YOU LIKE TH", 0, capsLock: true)
expect(String(repeating: "W", count: 200), 0)               // holding Shift to run in a game
expect(String(repeating: "WWWWAAD WDE SSQ RF", count: 20), 0)
expect(String(repeating: "WWWW AAD ", count: 20) + "|WHY ARE YOU LIKE THIS", 1)
expect("LEAVE ME ALONE PLEASE", 1)
expect("ПОЧЕМУ ТЫ ТАКОЙ ВСЕГДА", 1)
expect("why are you like this all the time", 0)
expect("Why Are You Like This All The Time", 0)
expect("WHY ARE YOU LIKe THIS ALL THE", 0)
expect("ok then WHY ARE YOU LIKE THIS", 1)
expect("WHY ARE|YOU LIKE THIS", 0)  // sent in two pieces
expect("I 555 555 5555 555 555 5555", 0)
expect("--------------------------", 0)
expect("WHY ARE YOU LIKE THIS ALL THE TIME FOR NO REASON", 1) // one yell, one catch
expect(String(repeating: "WHY ARE YOU LIKE THIS ", count: 20), 1)
expect("WHY ARE YOU LIKE THIS|WHY ARE YOU LIKE THIS", 2)
expect("WHY ARE YOU LIKE THIS ok WHY ARE YOU LIKE THIS", 2)
expect("WHY ARE YOU LIKE TH<<<<IS", 0)  // erased before it got there
expect("WHY ARE YOU LIKE THI<I", 1)     // fixing a typo doesn't count twice
expect("WHY ARE YOU LIKE THIS" + String(repeating: "<", count: 21) + "WHY ARE YOU LIKE THIS", 2)
expect("WHY ARE YOU LIKE ~THIS", 0)
expect("WHY ARE YOU LIKE THIS DAMN IT", 2) // the yell, then the word
expect("WHY ARE YOU LIKE THIS DAMN PERSON WHO NEVER LISTENS ", 2)

var buffer = TypingBuffer(list: list)
for c in String(repeating: "hello there ", count: 500) { _ = buffer.type(c) }
if buffer.recent.count > 60 { failures += 1; print("FAIL buffer holds \(buffer.recent.count) characters") }

print(failures == 0 ? "All passed" : "\(failures) failed")
if failures > 0 { fatalError() }
