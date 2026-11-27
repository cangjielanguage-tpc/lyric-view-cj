/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025-2025. All rights reserved.
 */
package lyricview.parse

public class LyricParser <: IParser {
    private static let MINUTE_IN_MILLIS = 60000
    private static let SECOND_IN_MILLIS = 1000
    // The absolute value of offset is clamped to this upper bound (1 hour) to avoid abnormal timestamps.
    private static let MAX_OFFSET_MILLIS = 3600000

    // [ti:镜听][ar:刀郎][al:山歌寥哉][by:刀郎音乐工作室][offset:0][00:00.00]作词：刀郎[00:01.50]作曲：刀郎[00:03.20]制作人：刀郎[00:05.80]编曲：刀郎[00:08.30][00:19.00]因为梦没有留下种子镜光嘲笑她的发丝
    public func parse(source: String, abilityContext!: ?AbilityContext = Option<AbilityContext>.None): Lyric {
        if(source.isEmpty()) {
            Hilog.error(0x000000,"lyric","The lyrics are empty!")
            let result = Lyric()
            result.setParseStatus(LyricParseStatus.Empty)
            return result
        }
        let newDatas: Array<String> = source.split('[', removeEmpty: true)
        var firstLyric: ArrayList<String> = ArrayList<String>()
        var secondLyric: ArrayList<String> = ArrayList<String>()
        var tempTime: String = ""
        for (i in 0..newDatas.size) {
            let line = newDatas[i]
            let spr: Array<String> = line.split(']')
            // Keep the mutable previous tag on the left of the comparison.
            if (tempTime != spr[0]) {
                tempTime = spr[0]
                firstLyric.add(line)
            } else {
                secondLyric.add(line)
            }
        }
        return this.parse(firstLyric.toArray(), secondLyric.toArray());
    }

    // Example lyric file:
    // [ti:画心]
    // [ar:张靓颖]
    // [al:432326]
    // [by:]
    // [offset:0]
    // [00:00.10]画心 - 张靓颖
    // [01:05.49]看不穿 是你失落的魂魄

    public func parse(text: Array<String>): Lyric {
        if(text.size == 0) {
            Hilog.error(0x000000,"lyric","The lyrics are empty!")
            let result = Lyric()
            result.setParseStatus(LyricParseStatus.Empty)
            return result
        }
        var lyricLines: ArrayList<LyricLine> = ArrayList<LyricLine>()
        var title = ""
        var artist = ""
        var album = ""
        var by = ""
        var offset = 0
        var failedCount = 0

        for (i in 0..text.size) {
            var line = text[i]
            if (line == "" || line == "\n" || line == "\r" || line == "\r\n") {
                Hilog.error(0x000000, "lyric", "the lyric line is empty, carriage return or line feed, line index= ${i}")
                continue
            }
            try {
                if (let Some(id) <- this.getKnownTagId(line)) {
                    // [ti:画心], [ar:张靓颖], [offset:0] etc. A segment starts right after
                    // '[', so the tag id must be the prefix of the segment. Lyric text
                    // that merely CONTAINS "ti:" is no longer misread as metadata.
                    let value = this.parseIdTag(line)
                    if (id == "ti") {
                        title = value
                    } else if (id == "ar") {
                        artist = value
                    } else if (id == "al") {
                        album = value
                    } else if (id == "by") {
                        by = value
                    } else if (id == "offset") {
                        offset = this.parseOffset(value)
                    }
                } else {
                    // [01:05.49]看不穿 是你失落的魂魄
                    let spr: Array<String> = line.split(']')
                    var parsed = false
                    if (spr.size >= 2) {
                        // parse timeline, stripping the '[' prefix of whole file lines
                        if (let Some(timeStamp) <- this.parseTimeline(spr[0].replace("[", ""))) {
                            // parse text: everything after the FIRST ']', so the text
                            // itself may contain ']'.
                            let text = this.joinStrings(spr, 1, "]").replace("\n", "").replace("\r", "")
                            let lyricLine = LyricLine(text, "", timeStamp - offset, -1)
                            lyricLines.add(lyricLine)
                            parsed = true
                        }
                    }
                    if (!parsed) {
                        failedCount += 1
                    }
                }
            } catch (e: Exception) {
                failedCount += 1
                Hilog.error(0x000000, "lyric", "parse lyric line failed, line index= ${i}")
            }
        }
        // Sort the lines by beginTime (stable) so that out-of-order lyric files are
        // highlighted and scrolled correctly.
        var isSorted = true
        for (i in 1..lyricLines.size) {
            if (lyricLines[i].getBeginTime() < lyricLines[i - 1].getBeginTime()) {
                isSorted = false
                break
            }
        }
        if (!isSorted) {
            lyricLines = this.sortedByBeginTime(lyricLines)
        }
        for (i in 0..lyricLines.size) {
            let lyricLine = lyricLines[i]
            if (i == lyricLines.size - 1) {
                // beginTime has already subtracted offset, do not subtract it again.
                lyricLine.setNextTime(lyricLine.getBeginTime() + 1000)
            } else {
                let next = lyricLines[i+1]
                lyricLine.setNextTime(next.getBeginTime())
            }
        }
        if (failedCount > 0) {
            Hilog.error(0x000000, "lyric", "parse finished, failed line count= ${failedCount}")
        }
        let result = Lyric(artist, title, album, by, offset, lyricLines)
        result.setFailedLineCount(failedCount)
        if (lyricLines.size == 0) {
            result.setParseStatus(LyricParseStatus.Failed)
        } else if (failedCount > 0) {
            result.setParseStatus(LyricParseStatus.PartialFailure)
        } else {
            result.setParseStatus(LyricParseStatus.Success)
        }
        return result
    }

    public func parse(mainLyric: Array<String>, secondLyric: Array<String>): Lyric {
        if(mainLyric.size == 0 && secondLyric.size == 0) {
            Hilog.error(0x000000, "lyric","There is no lyrics information!")
            let result = Lyric()
            result.setParseStatus(LyricParseStatus.Empty)
            return result
        }
        try {
            let firstLy: Lyric = this.parse(mainLyric)
            let secondLy: Lyric = this.parse(secondLyric)
            let firstLrcText: ArrayList<LyricLine> = firstLy.getLyricList()
            let secondLrcText: ArrayList<LyricLine> = secondLy.getLyricList()

            if(firstLrcText.size != 0 && secondLrcText.size != 0) {
                // Index the second language lines by timestamp instead of reordering the main lyric lines.
                let secondMap = HashMap<Int64, String>()
                for(secondLrcEntry in secondLrcText) {
                    secondMap[secondLrcEntry.getBeginTime()] = secondLrcEntry.getText()
                }
                for(firstLrcEntry in firstLrcText) {
                    if (let Some(secondText) <- secondMap.get(firstLrcEntry.getBeginTime())) {
                        firstLrcEntry.setSecondText(secondText)
                    }
                }
            }
            if(firstLrcText.size == 0 && secondLrcText.size != 0) {
                // The main lyric has no usable lines (missing file or all lines failed)
                // while the second lyric does: fall back to the second lyric so that its
                // content is not silently dropped.
                let result: Lyric = Lyric(secondLy.getArtist(), secondLy.getTitle(), secondLy.getAlbum(), secondLy.getBy(), secondLy.getOffset(), secondLrcText)
                result.setFailedLineCount(firstLy.getFailedLineCount() + secondLy.getFailedLineCount())
                result.setParseStatus(LyricParseStatus.PartialFailure)
                return result
            }
            let result: Lyric = Lyric(firstLy.getArtist(), firstLy.getTitle(), firstLy.getAlbum(), firstLy.getBy(), firstLy.getOffset(), firstLrcText)
            result.setFailedLineCount(firstLy.getFailedLineCount() + secondLy.getFailedLineCount())
            result.setParseStatus(this.mergeStatus(firstLy.getParseStatus(), secondLy.getParseStatus()))
            return result
        } catch (e: Exception) {
            Hilog.error(0x000000, "lyric", "parse dual lyric failed")
        }
        let result = Lyric()
        result.setParseStatus(LyricParseStatus.Failed)
        return result
    }

    // Stable insertion sort by beginTime, used when the lyric file is out of order.
    private func sortedByBeginTime(lines: ArrayList<LyricLine>): ArrayList<LyricLine> {
        let sortedLines: ArrayList<LyricLine> = ArrayList<LyricLine>()
        for (line in lines) {
            sortedLines.add(line, at: this.insertIndex(sortedLines, line))
        }
        return sortedLines
    }

    // First position whose beginTime is greater than the line's, so equal
    // timestamps keep their original order (stable).
    private func insertIndex(sortedLines: ArrayList<LyricLine>, line: LyricLine): Int64 {
        for (j in 0..sortedLines.size) {
            if (line.getBeginTime() < sortedLines[j].getBeginTime()) {
                return j
            }
        }
        return sortedLines.size
    }

    private func mergeStatus(first: LyricParseStatus, second: LyricParseStatus): LyricParseStatus {
        if (this.isFailed(first) && this.isFailed(second)) {
            return LyricParseStatus.Failed
        }
        if (this.isPartialFailure(first) || this.isPartialFailure(second) ||
            this.isFailed(first) || this.isFailed(second)) {
            return LyricParseStatus.PartialFailure
        }
        if (this.isEmptyStatus(first) && this.isEmptyStatus(second)) {
            return LyricParseStatus.Empty
        }
        return first
    }

    private func isFailed(status: LyricParseStatus): Bool {
        match (status) {
            case LyricParseStatus.Failed =>
                return true
            case _ =>
                return false
        }
    }

    private func isPartialFailure(status: LyricParseStatus): Bool {
        match (status) {
            case LyricParseStatus.PartialFailure =>
                return true
            case _ =>
                return false
        }
    }

    private func isEmptyStatus(status: LyricParseStatus): Bool {
        match (status) {
            case LyricParseStatus.Empty =>
                return true
            case _ =>
                return false
        }
    }

    // Extracts the tag id before the first ':' and returns it only if it is a known
    // metadata tag. Segments start right after '[', so the id must be the prefix of
    // the segment.
    private func getKnownTagId(line: String): ?String {
        let spr = line.split(':')
        if (spr.size < 2) {
            return None
        }
        // FileParser feeds whole file lines that still carry the '[' prefix
        // (e.g. "[ti:画心]" -> "[ti"), while parse(String) feeds stripped
        // segments ("ti:画心]" -> "ti"). Strip the prefix so both match.
        let id = spr[0].replace("[", "")
        if (this.isKnownTagId(id)) {
            return Some(id)
        }
        return None
    }

    private func isKnownTagId(id: String): Bool {
        return id == "ti" || id == "ar" || id == "al" || id == "by" || id == "offset"
    }

    private func parseIdTag(line: String): String {
        // Everything after the FIRST ':' up to the FIRST ']', e.g. "[al:Vol.1: Best]"
        // keeps "Vol.1: Best" instead of being truncated at the second ':'.
        let spr = line.split(':')
        if (spr.size < 2) {
            return ""
        }
        let value = this.joinStrings(spr, 1, ":")
        return value.split(']')[0].trimAscii()
    }

    // Joins parts[from..] with the given separator, e.g. the text after the first ']'.
    private func joinStrings(parts: Array<String>, from: Int64, separator: String): String {
        var result = ""
        for (i in from..parts.size) {
            if (i > from) {
                result = result + separator
            }
            result = result + parts[i]
        }
        return result
    }

    private func parseOffset(offsetString: String): Int64 {
        match (Int64.tryParse(offsetString.trimAscii())) {
            case Some(value) =>
                if (value > MAX_OFFSET_MILLIS) {
                    return MAX_OFFSET_MILLIS
                }
                if (value < -MAX_OFFSET_MILLIS) {
                    return -MAX_OFFSET_MILLIS
                }
                return value
            case None =>
                Hilog.error(0x000000, "lyric", "invalid offset value, fallback to 0")
                return 0
        }
    }

    private func parseTimeline(timeString: String): Option<Int64> {
        // Format: "minute:second.millisecond", e.g. 00:00.50
        let parts: Array<String> = timeString.split(':')
        if (parts.size != 2) {
            return None
        }
        let secondParts: Array<String> = parts[1].split(".")
        if (secondParts.size != 2) {
            return None
        }
        // The millisecond part allows 1 to 3 digits: 1 digit means x100ms, 2 digits mean x10ms, 3 digits mean x1ms.
        if (secondParts[1].size < 1 || secondParts[1].size > 3) {
            return None
        }
        if (let Some(minute) <- Int64.tryParse(parts[0])) {
            if (minute < 0 || minute > 100000) {
                return None
            }
            if (let Some(seconds) <- Int64.tryParse(secondParts[0])) {
                if (seconds < 0 || seconds > 59) {
                    return None
                }
                if (let Some(millionSecond) <- Int64.tryParse(secondParts[1])) {
                    if (millionSecond < 0) {
                        return None
                    }
                    var millis = millionSecond
                    if (secondParts[1].size == 1) {
                        millis *= 100
                    } else if (secondParts[1].size == 2) {
                        millis *= 10
                    }
                    return Some(minute * MINUTE_IN_MILLIS + seconds * SECOND_IN_MILLIS + millis)
                }
            }
        }
        return None
    }
}
