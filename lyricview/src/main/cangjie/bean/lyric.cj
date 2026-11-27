/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025-2025. All rights reserved.
 */
package lyricview.bean

/**
 * Parse status of the lyric, callers can check this instead of catching exceptions.
 */
public enum LyricParseStatus {
    | Success
    | Empty
    | PartialFailure
    | Failed
}

public class Lyric {
    private var artist: String = ""
    private var title: String = ""
    private var album: String = ""
    private var by: String = ""
    private var offset: Int64 = 0
    private var lyricList: ArrayList<LyricLine> = ArrayList<LyricLine>()
    private var parseStatus: LyricParseStatus = LyricParseStatus.Success
    private var failedLineCount: Int64 = 0

    protected init(){}

    protected init(artist: String, title: String, album: String, by: String, offset: Int64, lyricList: ArrayList<LyricLine>) {
        this.artist = artist
        this.title = title
        this.album = album
        this.by = by
        this.offset = offset
        this.lyricList = lyricList
    }

    public func getArtist(): String {
        return this.artist
    }
    public func getTitle(): String {
        return this.title
    }
    public func getAlbum(): String {
        return this.album
    }
    public func setTitle(title:String): Unit {
        this.title = title
    }
    public func getBy(): String {
        return this.by
    }
    public func getOffset(): Int64 {
        return this.offset
    }
    public func getLyricList(): ArrayList<LyricLine> {
        return this.lyricList
    }
    public func setLyricList(lyricLines: ArrayList<LyricLine>): Unit {
        // Copy into our list so later mutations to the caller's list don't affect
        // internal state. This method is public; callers may pass a temporary list
        // they continue to hold a reference to afterward.
        this.lyricList.clear()
        this.lyricList.add(all: lyricLines);
    }
    public func getParseStatus(): LyricParseStatus {
        return this.parseStatus
    }
    public func setParseStatus(status: LyricParseStatus): Unit {
        this.parseStatus = status
    }
    public func getFailedLineCount(): Int64 {
        return this.failedLineCount
    }
    public func setFailedLineCount(count: Int64): Unit {
        this.failedLineCount = count
    }
}