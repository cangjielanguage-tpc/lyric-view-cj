package lyricview.parse

// Pure-text lyric parser contract. FileParser needs an AbilityContext to read
// rawfile resources, so it does not implement this interface.
internal interface IParser {
    func parse(source: String): Lyric
}
