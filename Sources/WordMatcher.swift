import Foundation

/// Letters, digits and apostrophes make up words. Anything else ends one.
func isWordCharacter(_ c: Character) -> Bool {
    c.isLetter || c.isNumber || c == "'" || c == "’"
}

func words(in text: String) -> [String] {
    text.lowercased()
        .replacingOccurrences(of: "’", with: "'")
        .split { !isWordCharacter($0) }
        .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: "'")) }
        .filter { !$0.isEmpty }
}

/// The words to catch: one word or phrase per line, `#` for notes, a trailing `*` for any ending.
struct WordList {
    private struct Entry {
        let words: [String]
        let anyEnding: Bool
    }

    private var entries: [Entry] = []
    private(set) var longestEntry = 0

    init(_ text: String = "") {
        for line in text.components(separatedBy: .newlines) {
            let line = line.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix("#") { continue }
            let entry = Entry(words: words(in: line), anyEnding: line.hasSuffix("*"))
            if entry.words.isEmpty { continue }
            entries.append(entry)
            longestEntry = max(longestEntry, line.count)
        }
    }

    /// True when `typed` ends with something on the list.
    func matchesEnd(of typed: [String]) -> Bool {
        entries.contains { entry in
            guard typed.count >= entry.words.count else { return false }
            let tail = typed.suffix(entry.words.count)
            guard tail.dropLast().elementsEqual(entry.words.dropLast()) else { return false }
            return entry.anyEnding ? tail.last!.hasPrefix(entry.words.last!) : tail.last! == entry.words.last!
        }
    }
}

/// The last few characters typed, held in memory only and never written anywhere.
struct TypingBuffer {
    var list = WordList()
    private(set) var recent = ""
    /// So one long yell only counts once.
    private(set) var caughtYelling = false

    /// How many characters in capitals count as yelling.
    private static let yellLength = 20
    /// With Shift, how many different letters it takes, so holding it to run in a game doesn't count.
    private static let yellLetters = 9

    /// Adds a character. True when it finishes a word or phrase on the list, or turns into yelling.
    mutating func type(_ c: Character, capsLock: Bool = false) -> Bool {
        let hit = !isWordCharacter(c) && check()
        if !hit { recent.append(c) }
        let limit = list.longestEntry + Self.yellLength * 2
        if recent.count > limit { recent.removeFirst(recent.count - limit) }
        if c.isLowercase { caughtYelling = false }
        if caughtYelling || yell.count < Self.yellLength { return hit }
        if !capsLock && Set(yell.filter(\.isLetter)).count < Self.yellLetters { return hit }
        caughtYelling = true
        return true
    }

    /// Call when typing stops without a space, like pressing Return or clicking Send.
    mutating func finish() -> Bool {
        defer { forget() }
        return check()
    }

    mutating func backspace() {
        if !recent.isEmpty { recent.removeLast() }
        if yell.isEmpty { caughtYelling = false }
    }

    mutating func deleteWord() {
        while let c = recent.last, !isWordCharacter(c) { recent.removeLast() }
        while let c = recent.last, isWordCharacter(c) { recent.removeLast() }
        if yell.isEmpty { caughtYelling = false }
    }

    mutating func forget() {
        recent = ""
        caughtYelling = false
    }

    private mutating func check() -> Bool {
        guard let last = recent.last, isWordCharacter(last),
              list.matchesEnd(of: words(in: recent)) else { return false }
        recent = ""
        return true
    }

    /// What's been typed since the last lowercase letter, starting from a capital and leaving out numbers.
    private var yell: String {
        let start = recent.lastIndex(where: \.isLowercase).map(recent.index(after:)) ?? recent.startIndex
        return recent[start...].drop { !$0.isUppercase }.filter { !$0.isNumber }
    }
}
