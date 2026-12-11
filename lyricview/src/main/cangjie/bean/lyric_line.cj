package lyricview.bean

public open class LyricLine {
    var text: String = ""
    var secondText: String = ""
    var beginTime: Int64 = 0
    var nextTime : Int64 = 0

    protected LyricLine(){}

    /**
     * @param text The text of lyric line.
     * @param beginTime The begin timestamp of this lyric line.
     * @param nextTime The begin timestamp of the next lyric line.
     */
    protected init(text: String, secondText: String, beginTime: Int64, nextTime: Int64) {
        this.text = text
        this.secondText = secondText
        this.beginTime = beginTime
        this.nextTime = nextTime
    }

    public func setNextTime(nextTime: Int64): LyricLine {
        this.nextTime = nextTime
        return this
    }

    public func setBeginTime(beginTime: Int64): LyricLine {
        this.beginTime = beginTime
        return this
    }

    public func getNextTime(): Int64 {
        return this.nextTime
    }

    public func getBeginTime(): Int64 {
        return this.beginTime
    }

    public func getText(): String {
        return this.text
    }

    public func getSecondText(): String {
        return this.secondText
    }

    public func setText(text: String): LyricLine {
        this.text = text
        return this
    }

    public func setSecondText(secondText:String): LyricLine {
        this.secondText = secondText
        return this
    }

    public func toString(): String {
        return "text:${this.text} secondText:${secondText} beginTime:${beginTime} nextTime:${nextTime}"
    }

}