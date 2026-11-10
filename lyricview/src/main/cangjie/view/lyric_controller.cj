/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025-2025. All rights reserved.
 */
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
    var mediaPositionT: Int64 = 0

    private var timerInstance: ?Timer = None

    var emptyDuration: Int64 = 60 * 1000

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
     * @returns LyricConfig
     */
    public func setLyric(lyric: ?Lyric): LyricController {
        this.lyric = lyric
        this.onDataChangedListener(lyric)
        return this
    }

    /**
     * Get the lyric datasource.
     * @returns The lyric datasource.
     */
    public func getLyric(): ?Lyric {
        return this.lyric
    }

    /**
     * Set the color of normal lyric text. The default color is 0xff929292.
     * @param color The color of normal lyric text.
     * @returns LyricConfig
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
     * Set the text size(vp) of normal lyric. The default size is 48px.
     * @param textSize The text size of normal lyric.
     * @returns LyricConfig
     */
    public func setTextSize(textSize: Float64): LyricController {
        this.textSize = textSize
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
     * Set the color of focused lyric text. The default color is Black.
     * @param color The color of focused lyric text.
     * @returns LyricConfig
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
     * Set the scale of focused lyric. The default scale is 1.2f.
     * @param scale The scale of focused lyric.
     * @returns LyricConfig
     */
    public func setHighlightScale(scale: Float32): LyricController {
        this.highlightScale = scale
        if(scale < 0.0){
            this.highlightScale = 1.3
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
     * @returns LyricConfig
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
     * Set the line space(vp) between two lyric lines. The default line space is 16px.
     * @param lineSpace The line space between two lyric lines.
     * @returns LyricConfig
     */
    public func setLineSpace(lineSpace: Float64): LyricController {
        this.lineSpace = lineSpace
        if(lineSpace < 0.0){
            this.lineSpace = 16.0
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
     * Set the duration of translate animation. The default duration is 500ms.
     * @param duration The duration of translate animation.
     * @returns LyricConfig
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
     * Set the size of lyric lines to draw out of top and bottom, the result is min of cacheSize and the lyric lines.
     * The default cache size is 2.
     * @param cacheSize The size of lyric lines to draw out of top and bottom.
     * @returns LyricConfig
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
     * @returns LyricConfig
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
     * @param align The value is "left" | "center", default is "left".
     * @returns LyricConfig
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
    public func lyricsScrolling(cbFn: (Int64) -> Unit):?Timer {
        this.mediaPositionT = 0
        this.timerInstance = Timer.repeat(Duration.Zero, 1 * Duration.second,
            {
                =>
                    launch {
                        this.mediaPositionT += 1000
                        updatePosition(this.mediaPositionT)
                        let endDuration = if (this.lyric.isNone()) {
                            this.emptyDuration
                        } else {
                            getLyric().getOrThrow().getLyricList()[getLyric().getOrThrow().getLyricList().size - 1].getBeginTime()
                        }
                        if (this.mediaPositionT >= endDuration + 1000) {
                            this.timerInstance.getOrThrow().cancel()
                        }
                        cbFn(this.mediaPositionT)
                    }
            })
        return this.timerInstance
    }
}