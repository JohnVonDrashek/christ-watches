import Foundation

enum Files {
    static let home = URL.applicationSupportDirectory.appending(path: "Christ Watches")
    static let screenshots = home.appending(path: "Screenshots")
    static let wordList = home.appending(path: "words.txt")

    private static let starterList = """
        # One word or phrase per line. Capitals don't matter.
        # End a line with * to catch any ending, so idiot* also catches idiots and idiotic.
        # Save this file and Christ Watches picks up the changes.

        fuck*
        motherfuck*
        shit*
        bullshit*
        bitch*
        asshole*
        dumbass*
        idiot*
        moron*
        stupid*
        shut up

        """

    /// Makes the folders, readable only by you, and the starter list. True when it had to make the list.
    @discardableResult
    static func prepare() throws -> Bool {
        try FileManager.default.createDirectory(
            at: screenshots, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: home.path)
        if FileManager.default.fileExists(atPath: wordList.path) { return false }
        try starterList.write(to: wordList, atomically: true, encoding: .utf8)
        return true
    }

    static func wordListDate() -> Date? {
        try? FileManager.default.attributesOfItem(atPath: wordList.path)[.modificationDate] as? Date
    }
}
