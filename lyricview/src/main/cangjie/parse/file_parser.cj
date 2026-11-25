/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025-2025. All rights reserved.
 */
package lyricview.parse

public class FileParser <: IParser {
    private let parser = LyricParser()

    public func parse(source: String, abilityContext!: ?AbilityContext): Lyric {
        let (lines, ok) = this.parseFileToString(source, abilityContext)
        if (!ok) {
            let result = Lyric()
            result.setParseStatus(LyricParseStatus.Failed)
            return result
        }
        return this.parser.parse(lines)
    }

    public func parse(mainLyrFile: String, secondLyrFile: String, abilityContext!: ?AbilityContext): Lyric {
        let (mainLyr, mainOk) = this.parseFileToString(mainLyrFile, abilityContext)
        let (secondLyr, secondOk) = this.parseFileToString(secondLyrFile, abilityContext)
        if (!mainOk && !secondOk) {
            let result = Lyric()
            result.setParseStatus(LyricParseStatus.Failed)
            return result
        }
        let result = this.parser.parse(mainLyr, secondLyr)
        if (mainOk && !secondOk) {
            // The second file failed to load (missing or non-UTF-8) while the main
            // one is usable: surface the loss instead of reporting plain Success.
            match (result.getParseStatus()) {
                case LyricParseStatus.Success =>
                    result.setParseStatus(LyricParseStatus.PartialFailure)
                case _ => ()
            }
        }
        return result
    }

    private func parseFileToString(file: String, abilityContext: ?AbilityContext): (Array<String>, Bool) {
        var lrcArray = Array<String>()
        if(let Some(context) <- abilityContext) {
            try {
                let resourceManager = ResourceManager.getResourceManager(getStageContext(context))
                let value: Array<UInt8> = resourceManager.getRawFileContent(file)
                // Reject non-UTF-8 files (e.g. GBK) explicitly instead of producing garbled text.
                if (!this.isValidUtf8(value)) {
                    Hilog.error(0x000000, "lyric", "parseFileToString: file is not valid UTF-8")
                    return (lrcArray, false)
                }
                // isValidUtf8 above is the complete spec-level gate (overlong
                // encodings, UTF-16 surrogates, >U+10FFFF, truncation, bad
                // continuations). Its pass guarantees the unchecked decode's
                // precondition, making this unsafe context sound: one
                // authoritative validation, no redundant re-check while decoding.
                var lrc: String = unsafe { String.fromUtf8Unchecked(value) }
                // Strip the UTF-8 BOM if present, otherwise the first timeline tag fails to parse.
                lrc = lrc.replace("\u{FEFF}", "")

                let isCR = lrc.indexOf("\r").isSome() && lrc.indexOf("\n").isNone() // mac
                let isLF = lrc.indexOf("\n").isSome() && lrc.indexOf("\r").isNone()// unix
                let isCRLF = lrc.indexOf("\r\n").isSome() // windows

                if (isCR) {
                    lrcArray = lrc.split("\r")
                } else if (isLF) {
                    lrcArray = lrc.split("\n")
                } else if (isCRLF) {
                    lrcArray = lrc.split("\r\n")
                } else {
                    lrcArray = [lrc]
                }
                return (lrcArray, true)
            } catch (e: Exception) {
                // Do not log the file name to avoid leaking resource path information.
                Hilog.error(0x000000, "lyric", "parseFileToString Exception")
            }
        }
        return (lrcArray, false)
    }

    private func isValidUtf8(bytes: Array<UInt8>): Bool {
        var i = 0
        let n = bytes.size
        while (i < n) {
            let b = bytes[i]
            var follow = 0
            if (b <= 0x7F) {
                follow = 0
            } else if (b >= 0xC2 && b <= 0xDF) {
                follow = 1
            } else if (b >= 0xE0 && b <= 0xEF) {
                follow = 2
                if (i + 1 < n) {
                    let b2 = bytes[i + 1]
                    if ((b == 0xE0 && b2 >= 0x80 && b2 <= 0x9F) ||
                        (b == 0xED && b2 >= 0xA0 && b2 <= 0xBF)) {
                        return false
                    }
                }
            } else if (b >= 0xF0 && b <= 0xF4) {
                follow = 3
                if (i + 1 < n) {
                    let b2 = bytes[i + 1]
                    if (b == 0xF0 && b2 >= 0x80 && b2 <= 0x8F) {
                        return false  // overlong
                    }
                    if (b == 0xF4 && b2 >= 0x90) {
                        return false  // > U+10FFFF
                    }
                }
            } else {
                return false
            }
            if (i + follow >= n) {
                return false
            }
            for (j in 1..(follow + 1)) {
                let c = bytes[i + j]
                if (c < 0x80 || c > 0xBF) {
                    return false
                }
            }
            i += follow + 1
        }
        return true
    }
}
