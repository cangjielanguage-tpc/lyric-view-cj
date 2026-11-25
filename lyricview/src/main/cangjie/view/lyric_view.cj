/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025-2025. All rights reserved.
 */
package lyricview.view

internal import ohos.base.LengthProp
internal import ohos.component.Row
internal import ohos.component.ViewBuilder
internal import ohos.component.Text
internal import ohos.component.CustomView
internal import ohos.state_manage.SubscriberManager
internal import ohos.state_manage.ObservedProperty
internal import ohos.state_manage.LocalStorage
import ohos.state_macro_manage.Component
import ohos.state_macro_manage.State
import ohos.component.Stack
import lyricview.extensions.LyricLineDataSource
import ohos.state_macro_manage.Builder

let LIST_ITEM_VERTICAL_PADDING: Int64 = 16

@Component
public class LyricView {
    var listAdapter: LyricLineDataSource = LyricLineDataSource(ArrayList<LyricLine>())
    @State
    var controller: LyricController = LyricController()
    @State
    var enableSeek: Bool = true
    @State
    var seekUIColor: Color = Color(0x000000)
    @State
    var seekLineColor: Color = Color(0x000000)
    @State
    var seekUIStyle: String = "listItem"
    @State
    var onSeekAction: (position: Int64) -> Bool = {_ => false}
    private var currentLyric: Option<Lyric> = None
    var scroller: Scroller = Scroller()
    @State
    var w: Float64 = 0.0 // the width of this view.
    @State
    var h: Float64 = 0.0 // the height of this view.
    @State
    var currentIndex: Int64 = 0
    @State var isLyricEmpty: Bool = true
    @State var isSeekLine: Bool = false
    @State
    var textSize: Float64 = 16.0
    @State
    var lineSpace: Float64 = 16.0
    @State
    var textHighlightSize: Float64 = 18.0
    @State
    var textColor: Color = Color(0x000000)
    @State
    var textHighlightColor: Color = Color(0x000000)
    @State
    var isHighlightBold: Bool = false
    @State
    var alignMode: AlignMode = AlignMode.Center
    @State
    var emptyHint: String = ""
    @State
    var cacheSize: Int32 = 0
    @State
    var animDuration: Int32 = 300
    @State
    var isUserTouching: Bool = false

    var centerOffsetSize: Int64 = 0
    @State
    var seekPosition: Int64 = -1
    @State
    var scrollDurationText: String = '00:00'
    @State
    var seekIndex: Int64 = -1
    private var seekUiHideTimeout: ?Timer = None
    private var autoHideSeekUIDuration = 2000
    @State
    var isLoadingData: Bool = false
    private var loadTimeout: ?Timer = None
    var appResource: String = "";
    @State
    var mFromUserTouch = false

    private func getTextAlign(alignMode: AlignMode): TextAlign {
        if (alignMode.toString() == AlignMode.Center.toString()) {
            return TextAlign.Center
        } else {
            return TextAlign.Start
        }
    }

    private func getHighlightScaleXY(index: Int64): Float32 {
        if (index == this.currentIndex) {
            return this.controller.getHighlightScale()
        } else {
            return 1.0
        }
    }
    private func getCenterX(alignMode: AlignMode): Length {
        if (alignMode.toString() == 'Center') {
            return 50.percent
        } else {
            return 0.percent
        }
    }

    public func aboutToAppear(): Unit {
        this.controller.onDataChangedListener = this.onDataChangedListener
        this.controller.onPositionChangedListener = {
            mediaPosition => this.onPositionChanged(mediaPosition)
        }
        this.controller.onInvalidated = this.onInvalidatedListener
        this.getAttrFromController()
    }

    public func aboutToDisappear(): Unit {
        if (!this.loadTimeout.isNone()) {
            this.loadTimeout.getOrThrow().cancel();
        }
        if (!this.seekUiHideTimeout.isNone()) {
            this.seekUiHideTimeout.getOrThrow().cancel();
        }
        this.controller.stopScrolling()
    }

    private func onInvalidatedListener(reLayout: Bool): Unit {
        this.getAttrFromController()
        if (reLayout && this.currentIndex > 0) {
            this.animateToIndex(this.currentIndex)
        }
    }

    private func getAttrFromController() {
        this.currentLyric = this.controller.getLyric()
        this.textSize = this.controller.getTextSize()
        this.lineSpace = this.controller.getLineSpace()
        this.textColor = this.controller.getTextColor()
        this.textHighlightColor = this.controller.getHighlightColor()
        this.textHighlightSize = Float64(this.controller.getHighlightScale()) * this.textSize
        this.isHighlightBold = this.controller.isHighlightBold()
        this.animDuration = this.controller.getAnimationDuration()
        this.cacheSize = this.controller.getCacheSize()
        this.emptyHint = this.controller.getEmptyHint()
        this.alignMode = this.controller.getAlignMode()
    }

    private func onPositionChanged(mediaPosition: Int64): Unit {
        if (this.isLyricEmpty) {
            return
        }
        if (this.listAdapter.isEmpty()) {
            return
        }
        let index = this.getIndex(mediaPosition)
        if (index != this.currentIndex) {
            this.animateToIndex(index)
        }
    }

    private func getIndex(position: Int64): Int64 {
        let size = this.listAdapter.totalCount()
        let first: Int64 = this.listAdapter.getData(0).getBeginTime()
        if (position < first) {
            return 0
        }
        let last: Int64 = this.listAdapter.getData(size - 1).getBeginTime()
        if (position > last) {
            return size - 1
        }
        for (i in 0..size - 1) {
            let line = this.listAdapter.getData(i)
            if (position >= line.getBeginTime() && position < line.getNextTime()) {
                return i
            }
        }
        return this.currentIndex
    }

    private func onDataChangedListener(lyric: ?Lyric): Unit {
        this.loadTimeout?.cancel()
        this.loadData(lyric)
    }

    private func getLyricsContent(lyricLine: LyricLine): String {
        if(!this.listAdapter.isEmpty()){
            if (!lyricLine.getSecondText().isEmpty()) {
                return lyricLine.getText() + "\n" + lyricLine.getSecondText()
            } else {
                return lyricLine.getText()
            }
        } else {
            return this.emptyHint
        }
    }

    @Builder
    private func emptyView() {
        Text(this.emptyHint).fontSize(this.textSize - 2.0).fontColor(this.textColor)
    }

    @Builder
    private func lyricLineItem(item: LyricLine, index: Int64) {
        ListItem() {
            Stack() {
                Row() {
                    if (this.seekUIStyle == 'listItem' && index == this.seekIndex && item.getText() != ""
                        && this.enableSeek && this.isUserTouching) {
                        Text(this.scrollDurationText).fontSize(this.textSize).fontColor(this.seekUIColor)
                    }
                    Text(getLyricsContent(item))
                        .width(100.percent)
                        .fontSize(this.textSize - 2.0)
                        .textAlign(this.getTextAlign(this.alignMode))
                        .scale(x: getHighlightScaleXY(index), y: getHighlightScaleXY(index),
                            centerX: getCenterX(this.alignMode))
                        .fontColor(
                            if (index == this.currentIndex) {
                                this.textHighlightColor
                            } else {
                                this.textColor
                            })
                        .fontWeight(
                            if (index == this.currentIndex && this.isHighlightBold) {
                                FontWeight.Bold
                            } else {
                                FontWeight.Normal
                            })
                        .animationStart(
                            AnimateParam(
                                duration: this.animDuration,
                                curve: Curve.FastOutSlowIn,
                                iterations: 1,
                                playMode: PlayMode.Normal
                            )
                        )
                        .animationEnd()
                }
            }.align(Alignment.End)
        }
            .padding(8)
            .borderRadius(4)
            .backgroundColor(
                if (this.seekUIStyle == 'listItem' && index == this.seekIndex && item.getText() != ""
                    && this.enableSeek && this.isUserTouching) {
                    Color(0x80a9a9a9)
                } else {
                    Color.TRANSPARENT
                })
            .onClick(
                {
                    event => if (this.seekUIStyle == 'listItem' && index == this.seekIndex &&
                        item.getText() != "") {
                        if (this.seekIndex != -1 && this.seekIndex != this.currentIndex) {
                            this.handleSeekAction();
                        }
                    }
                }).id("onClick_listItem")
    }

    @Builder
    private func lyricListView() {
        List(space: Int64(this.lineSpace) - LIST_ITEM_VERTICAL_PADDING, scroller: this.scroller) {
            LazyForEach(
                this.listAdapter,
                itemGeneratorFunc: {
                    item: LyricLine, index: Int64 => this.lyricLineItem(item, index)
                },
                keyGeneratorFunc: {
                    item: LyricLine, index: Int64 =>
                    item.getText() + '_' + index.toString() + '_' + item.getBeginTime().toString()
                }
            );
        }
            .alignListItem(ListItemAlign.Center)
            .width(100.percent)
            .height(100.percent)
            .scrollBar(BarState.Off)
            .cachedCount(this.cacheSize)
            .visibility(if (this.isLoadingData) {
                Visibility.Hidden
            } else {
                Visibility.Visible
            })
            .onScrollIndex(
                {
                    firstIndex: Int32, lastIndex: Int32 => if (this.isUserTouching) {
                        var middle = (lastIndex + firstIndex) / 2;
                        this.seekIndex = Int64(middle)
                        let targetPosition = this.listAdapter.getData(Int64(middle)).getBeginTime()
                        this.scrollDurationText = duration2text(targetPosition)
                    }
                })
            .onTouch(
                {
                    event => match (event.eventType) {
                        case TouchType.Down =>
                            if (!this.seekUiHideTimeout.isNone()) {
                                this.seekUiHideTimeout.getOrThrow().cancel();
                            }
                        case TouchType.Move => this.isUserTouching = true
                        case TouchType.Up | TouchType.Cancel =>
                            // Cancel the old timer first, then hide the seek UI exactly once.
                            if (let Some(oldTimer) <- this.seekUiHideTimeout) {
                                oldTimer.cancel()
                            }
                            this.seekUiHideTimeout = Timer.once(
                                2000 * Duration.millisecond,
                                {
                                    =>
                                    this.seekUiHideTimeout = None
                                    this.seekIndex = -1
                                    this.isUserTouching = false
                                    this.animateToIndex(this.currentIndex)
                                }
                            )
                        case _ => Hilog.info(0x000001, "-----TouchType.Unknown", "-----TouchType.Unknown")
                    }
                }).id("onTouch_event")
    }

    @Builder
    private func seekLine() {
        Row() {
            Stack().height(1).layoutWeight(1).backgroundColor(this.seekLineColor).margin(left: 8, right: 8)
        }.visibility(
            if (this.enableSeek && this.isUserTouching) {
                Visibility.Visible
            } else {
                Visibility.Hidden
            })
            .width(100.percent)
            .height(100.percent)
            .transition(TransitionEffect.OPACITY.animation(AnimateParam(duration: this.animDuration)))
    }

    func build() {
        Stack() {
            if (this.isLyricEmpty) {
                this.emptyView()
            } else {
                this.lyricListView()
            }
            if(this.isSeekLine) {
                this.seekLine()
            }
        }
            .width(100.percent)
            .height(100.percent)
            .onAreaChange(
                {
                    old, new =>
                    this.h = (px2vp(new.height.px)??new.height.px).value
                    this.w = (px2vp(new.width.px)??new.width.px).value
                    let lineH = this.textSize + this.lineSpace
                    if (lineH > 0.0 && this.h > 0.0) {
                        var offsetSize = Int64(floor((this.h - lineH) / 2.0 / lineH))
                        if (offsetSize < 0) {
                            offsetSize = 0
                        } else if (offsetSize > 200) {
                            offsetSize = 200
                        }
                        this.centerOffsetSize = offsetSize
                    }
                    if (let Some(currentLyric) <- this.currentLyric) {
                        this.loadData(currentLyric)
                    } else {
                        this.loadData(Lyric())
                    }
                }
            )
    }

    private func handleSeekAction() {
        if (!this.seekUiHideTimeout.isNone()) {
            this.seekUiHideTimeout?.cancel();
        }
        let targetPosition: Int64 = this.listAdapter.getData(this.seekIndex).getBeginTime();
        let isPlayerHandled: Bool = this.onSeekAction(targetPosition);
        if (!isPlayerHandled) {
            this.animateToIndex(this.currentIndex);
        }
        this.isUserTouching = false
    }

    private func loadData(lyric: ?Lyric) {
        if (this.isLoadingData) {
            return
        }
        this.isLoadingData = true
        try {
            this.currentLyric = lyric
            if (this.w > 0.0 && this.h > 0.0) {
                if (let Some(currentLyric) <- this.currentLyric) {
                    this.listAdapter.clear(autoFlush: false)
                    let lyricLines = currentLyric.getLyricList()
                    if(lyricLines.size > 0){
                        let newLines = ArrayList<LyricLine>()
                        let first = lyricLines[0].getBeginTime()
                        for (i in 0..this.centerOffsetSize) {
                            newLines.add(LyricLine(" ", "", 0, first))
                        }
                        for (line in lyricLines) {
                            newLines.add(line)
                        }
                        let last = lyricLines[lyricLines.size - 1].getNextTime()
                        for (i in 0..this.centerOffsetSize) {
                            newLines.add(LyricLine(" ", "", last + i, last + i))
                        }
                        this.listAdapter.addDataList(newLines.toArray(), autoFlush: false)
                    }
                    // Flush once per load instead of notifying for every line.
                    this.listAdapter.notifyDataReload()
                } else {
                    this.listAdapter.clear()
                }
            }
            this.isLyricEmpty = this.listAdapter.isEmpty()
            this.currentIndex = 0
            this.animateToIndex(0)
        } finally {
            // Always release the guard, otherwise a mid-load exception would make
            // loadData a no-op forever.
            this.isLoadingData = false
        }
    }

    private func animateToIndex(index: Int64) {
        this.currentIndex = index
        if (this.isUserTouching) {
            return
        }
        this.scroller.scrollToIndex(Int32(this.currentIndex), smooth: true, align: ScrollAlign.CENTER)
    }

    private func duration2text(duration: Int64): String {
        let seconds = round(Float64(duration) / 1000.0)
        let minute = Int64(floor(seconds / 60.0))
        let second = Int64(seconds) - minute * 60
        let s1 = minute.toString()
        let s2 = if (second >= 10) {
            second.toString()
        } else {
            "0" + second.toString()
        }
        return s1 + ":" + s2
    }
}
