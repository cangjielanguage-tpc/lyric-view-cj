package lyricview.view

import ohos.state_macro_manage.*
import ohos.concurrency.launch

let DEFAULT_LINE_SPACE: Float64 = 16.0
let DEFAULT_TEXT_SIZE: Float64 = 18.0
let DEFAULT_HIGHLIGHT_SCALE: Float32 = 1.2
let DEFAULT_TEXT_COLOR: Color = Color(80000000)
let DEFAULT_HIGHLIGHT_COLOR: Color = Color.BLACK
let DEFAULT_ANIM_DURATION: Int32 = 300
let DEFAULT_CACHE_SIZE: Int32 = 4

public class LyricController {
    private var lyric: ?Lyric = Option<Lyric>.None
    private var textColor: Color = DEFAULT_TEXT_COLOR
    private var textSize: Float64 = DEFAULT_TEXT_SIZE
    private var highlightColor: Color = DEFAULT_HIGHLIGHT_COLOR
    private var highlightScale: Float32 = DEFAULT_HIGHLIGHT_SCALE
    private var lineSpace: Float64 = DEFAULT_LINE_SPACE
    private var animDuration: Int32 = DEFAULT_ANIM_DURATION
    private var cacheSize: Int32 = DEFAULT_CACHE_SIZE
    private var isBold: Bool = true
    private var emptyHint: String = "--"
    private var alignMode: AlignMode = AlignMode.Center
    private var mediaPositionT: AtomicInt64 = AtomicInt64(0)

    private var timerInstance: ?Timer = None
    private let timerMutex = Mutex()
    private let lyricMutex = Mutex()
    private let scrollGeneration: AtomicInt64 = AtomicInt64(0)

    private var emptyDuration: Int64 = 60 * 1000

    /**
     *  Listener to observe the lyric data set changed.
     */
    var onDataChangedListener: (lyric: ?Lyric) -> Unit = {lyric => }

    /**
     *  Listener to observe the media position changed.
     */
    var onPositionChangedListener: (position: Int64) -> Unit = { position => }
    /**
     *  Listener to observe the user config changed.
     */
    var onInvalidated: (reLayout: Bool) -> Unit = {reLayout => }

    /**
     * Update the current position of media player to refresh the lyric view.
     * @param mediaPosition The current position of media player.
     */
    public func updatePosition(mediaPosition: Int64): Unit {
        this.onPositionChangedListener(mediaPosition)
    }

    /**
     * Set the lyric datasource.
     * @param lyric The lyric datasource.
     * @returns LyricController
     */
    public func setLyric(lyric: ?Lyric): LyricController {
        this.lyricMutex.lock()
        this.lyric = lyric
        this.lyricMutex.unlock()
        this.onDataChangedListener(lyric)
        return this
    }

    /**
     * Get the lyric datasource.
     * @returns The lyric datasource.
     */
    public func getLyric(): ?Lyric {
        this.lyricMutex.lock()
        let currentLyric = this.lyric
        this.lyricMutex.unlock()
        return currentLyric
    }

    /**
     * @param color The color of normal lyric text.
     * @returns LyricController
     */
    public func setTextColor(color: Color): LyricController {
        this.textColor = color
        this.onInvalidated(false)
        return this
    }

    /**
     * Get the color of normal lyric text.
     * @returns The color of normal lyric text.
     */
    public func getTextColor(): Color {
        return this.textColor
    }

    /**
     * Set the text size(vp) of normal lyric.
     * @param textSize The text size of normal lyric.
     * @returns LyricController
     */
    public func setTextSize(textSize: Float64): LyricController {
        if (textSize <= 0.0) {
            this.textSize = DEFAULT_TEXT_SIZE
        } else {
            this.textSize = textSize
        }
        this.onInvalidated(true)
        return this
    }

    /**
     * Get the text size(vp) of normal lyric.
     * @returns The text size of normal lyric.
     */
    public func getTextSize(): Float64 {
        return this.textSize
    }

    /**
     * Set the color of focused lyric text.
     * @param color The color of focused lyric text.
     * @returns LyricController
     */
    public func setHighlightColor(color: Color): LyricController {
        this.highlightColor = color
        this.onInvalidated(false)
        return this
    }

    /**
     * Get the color of focused lyric text.
     * @returns The color of focused lyric text.
     */
    public func getHighlightColor(): Color {
        return this.highlightColor
    }

    /**
     * Set the scale of focused lyric.
     * @param scale The scale of focused lyric.
     * @returns LyricController
     */
    public func setHighlightScale(scale: Float32): LyricController {
        if (scale <= 0.0) {
            this.highlightScale = DEFAULT_HIGHLIGHT_SCALE
        } else {
            this.highlightScale = scale
        }
        this.onInvalidated(true)
        return this
    }

    /**
     * Get the scale of focused lyric.
     * @returns The scale of focused lyric.
     */
    public func getHighlightScale(): Float32 {
        return this.highlightScale
    }

    /**
     * Set is bold or not for the focused lyric. Default is true.
     * @param bold True to set text bold style, false to set normal style.
     * @returns LyricController
     */
    public func setHighlightBold(isBold: Bool): LyricController {
        this.isBold = isBold
        this.onInvalidated(false)
        return this
    }

    /**
     * The bold style of focused lyric.
     * @returns True to set text bold style, false to set normal style.
     */
    public func isHighlightBold(): Bool {
        return this.isBold
    }

    /**
     * Set the line space(vp) between two lyric lines.
     * @param lineSpace The line space between two lyric lines.
     * @returns LyricController
     */
    public func setLineSpace(lineSpace: Float64): LyricController {
        if (lineSpace < 0.0) {
            this.lineSpace = DEFAULT_LINE_SPACE
        } else {
            this.lineSpace = lineSpace
        }
        this.onInvalidated(true)
        return this
    }

    /**
     * Get the line space between two lyric lines.
     * @returns The line space between two lyric lines.
     */
    public func getLineSpace(): Float64 {
        return this.lineSpace
    }

    /**
     * Set the duration of translate animation.
     * @param duration The duration of translate animation.
     * @returns LyricController
     */
    public func setAnimationDuration(duration: Int32): LyricController {
        this.animDuration = duration
        return this
    }

    /**
     * Get the duration of translate animation.
     * @returns The duration of translate animation.
     */
    public func getAnimationDuration(): Int32 {
        return this.animDuration
    }

    /**
     * Set the size of lyric lines to draw out of top and bottom.
     * @param cacheSize The size of lyric lines to draw out of top and bottom.
     * @returns LyricController
     */
    public func setCacheSize(cacheSize: Int32): LyricController {
        this.cacheSize = cacheSize
        this.onInvalidated(false)
        return this
    }

    /**
     * Get the size of lyric lines to draw out of top and bottom.
     * @returns The size of lyric lines to draw out of top and bottom.
     */
    public func getCacheSize(): Int32 {
        return this.cacheSize
    }

    /**
     * Set the hint text when is no lyric to display.
     * @param hint The hint text when is no lyric to display.
     * @returns LyricController
     */
    public func setEmptyHint(hint: String): LyricController {
        this.emptyHint = hint
        this.onInvalidated(false)
        return this
    }

    /**
     * Get the hint text when is no lyric to display.
     * @returns The hint text when is no lyric to display.
     */
    public func getEmptyHint(): String {
        return this.emptyHint
    }

    /**
     * Set the alignment of the lyric text to display from.
     * @param align The alignment mode.
     * @returns LyricController
     */
    public func setAlignMode(align: AlignMode): LyricController {
        this.alignMode = align
        this.onInvalidated(true)
        return this
    }

    /**
     * Get the alignment of the lyric text to display from.
     * @returns The value is "left" | "center".
     */
    public func getAlignMode(): AlignMode {
        return this.alignMode
    }

    /**
     * Timer processing lyrics scrolling.
     */
    public func lyricsScrolling(cbFn: (Int64) -> Unit): ?Timer {
        // Cancel the previous timer first to avoid multiple timers running concurrently.
        this.cancelScrollingTimer()
        this.mediaPositionT.store(0)
        // Bump the generation counter so callbacks from a previous scroll session
        // become stale and get ignored. AtomicInt64.fetchAdd returns the value
        // BEFORE incrementing, so '+ 1' yields the exact new generation in one
        let generation = this.scrollGeneration.fetchAdd(1) + 1
        let timer: ?Timer = Timer.repeat(Duration.Zero, 1 * Duration.second,
            {
                =>
                    launch {
                        if (this.scrollGeneration.load() == generation) {
                            try {
                                let position = this.mediaPositionT.fetchAdd(1000) + 1000
                                updatePosition(position)
                                let endDuration = this.getEndDuration()
                                if (position >= endDuration + 1000) {
                                    // End this scroll session only if no newer one has started,
                                    // so a stale callback can never cancel a newer instance.
                                    if (this.scrollGeneration.load() == generation) {
                                        this.cancelScrollingTimer()
                                    }
                                }
                                cbFn(position)
                            } catch (e: Exception) {
                                Hilog.error(0x000000, "lyric", "lyricsScrolling callback failed")
                            }
                        }
                    }
            })
        this.timerMutex.lock()
        this.timerInstance = timer
        this.timerMutex.unlock()
        return timer
    }

    /**
     * Stop lyrics scrolling and release the timer. Called internally when the view
     * disappears. Internal to the lyricview.view package; external consumers should stop
     * scrolling via the Timer returned by lyricsScrolling (Timer.cancel).
     */
    internal func stopScrolling(): Unit {
        this.cancelScrollingTimer()
    }

    private func cancelScrollingTimer(): Unit {
        this.timerMutex.lock()
        let timerSnapshot = this.timerInstance
        this.timerInstance = None
        this.timerMutex.unlock()
        if (let Some(t) <- timerSnapshot) {
            t.cancel()
        }
    }

    private func getEndDuration(): Int64 {
        this.lyricMutex.lock()
        let lyricSnapshot = this.lyric
        this.lyricMutex.unlock()
        match (lyricSnapshot) {
            case Some(l) =>
                let list = l.getLyricList()
                if (list.size == 0) {
                    return this.emptyDuration
                }
                return list[list.size - 1].getBeginTime()
            case None =>
                return this.emptyDuration
        }
    }
}