package ohos_app_cangjie_entry

import ohos.state_macro_manage.*
import ohos.base.*
import ohos.component.*
import ohos.state_manage.AppStorage
import ohos.hilog.Hilog
import ohos.router.Router
import std.collection.ArrayList
import lyricview.bean.Lyric
import lyricview.bean.LyricLine
import lyricview.bean.LyricParseStatus
import lyricview.parse.LyricParser
import lyricview.parse.FileParser
import lyricview.extensions.LyricLineDataSource
import lyricview.extensions.duration2text
import lyricview.extensions.seconds2text
import lyricview.view.LyricController
import lyricview.view.AlignMode

@Entry
@Component
class TestSmokeLint {
    @State
    var summary: String = "tap Run Smoke"

    private var passCount: Int64 = 0
    private var failCount: Int64 = 0

    private func logOne(cond: Bool, caseName: String): Bool {
        let mark: String = if (cond) { "PASS" } else { "FAIL" }
        Hilog.info(0x000000, "SmokeTest", mark + ": " + caseName)
        return cond
    }

    private func check(cond: Bool, caseName: String): Unit {
        if (this.logOne(cond, caseName)) { this.passCount += 1 } else { this.failCount += 1 }
    }

    private func isEmptyStatus(s: LyricParseStatus): Bool {
        match (s) { case LyricParseStatus.Empty => return true; case _ => return false }
    }
    private func isFailedStatus(s: LyricParseStatus): Bool {
        match (s) { case LyricParseStatus.Failed => return true; case _ => return false }
    }
    private func isPartialStatus(s: LyricParseStatus): Bool {
        match (s) { case LyricParseStatus.PartialFailure => return true; case _ => return false }
    }
    private func isSuccessStatus(s: LyricParseStatus): Bool {
        match (s) { case LyricParseStatus.Success => return true; case _ => return false }
    }
    private func isAlignCenter(a: AlignMode): Bool {
        match (a) { case AlignMode.Center => return true; case _ => return false }
    }

    // 解析与状态类用例: LyricParseStatus 四态 + setParseStatus/setFailedLineCount
    // + LyricLine.setBeginTime/setNextTime/setSecondText + 数组重载 + setter 直调
    private func parseCases(): Unit {
        let parser = LyricParser()

        // Case 2A-D: LyricParseStatus 四态 + getParseStatus + getFailedLineCount
        let emptyLyric = parser.parse("")
        this.check(this.isEmptyStatus(emptyLyric.getParseStatus()), "Case2A_EMPTY_INPUT_EMPTY_STATUS")

        // parse(String) 内部按双轨合并: 全部行非法时主轨 Failed + 空副轨 Empty → PartialFailure（见 doc 1.1.2），不产出兜底行
        let badLyric = parser.parse("[00:00.XXX]bad")
        this.check(this.isPartialStatus(badLyric.getParseStatus())
            && badLyric.getFailedLineCount() > 0, "Case2B_ALL_MALFORMED_PARTIAL")

        let partialLyric = parser.parse("[00:00.00]ok\n[00:00.XXX]bad")
        this.check(this.isPartialStatus(partialLyric.getParseStatus())
            && partialLyric.getLyricList().size >= 1
            && partialLyric.getFailedLineCount() >= 1, "Case2C_MIXED_INPUT_PARTIAL")

        let goodLyric = parser.parse("[00:00.00]ok")
        this.check(this.isSuccessStatus(goodLyric.getParseStatus())
            && goodLyric.getLyricList().size == 1
            && goodLyric.getFailedLineCount() == 0, "Case2D_VALID_INPUT_SUCCESS")

        // setParseStatus/setFailedLineCount 黑盒: 解析器写入后的状态一致性
        this.check(this.isSuccessStatus(goodLyric.getParseStatus())
            && goodLyric.getFailedLineCount() == 0, "Case3_SETTER_PARSESTATUS_BLACKBOX")
        this.check(this.isPartialStatus(badLyric.getParseStatus())
            && badLyric.getFailedLineCount() == 1, "Case4_SETTER_FAILEDCOUNT_BLACKBOX")

        // LyricLine.setBeginTime/setNextTime 黑盒
        let lines = goodLyric.getLyricList()
        this.check(lines.size == 1
            && lines[0].getBeginTime() >= 0
            && lines[0].getNextTime() > lines[0].getBeginTime(), "Case5_LYRICLINE_BEGIN_NEXT_TIME")

        // setSecondText 黑盒
        let dual = parser.parse(["[00:00.00]hi", "[00:00.01]world"], ["[00:00.00]cn", "[00:00.01]世界"])
        this.check(this.isSuccessStatus(dual.getParseStatus())
            && dual.getLyricList().size == 2
            && dual.getLyricList()[0].getSecondText() == "cn", "Case6_DUAL_LANGUAGE_SYNC")

        // 数组重载: LyricParser.parse(Array<String>)
        let arrLyric = parser.parse(["[00:00.00]line1", "[00:00.01]line2", "[00:00.02]line3"])
        this.check(this.isSuccessStatus(arrLyric.getParseStatus())
            && arrLyric.getLyricList().size == 3, "Case9_PARSER_ARRAY_OVERLOAD")

        // 内部跨包 setter 直接调用: LyricLine 写入口
        let sl = parser.parse("[00:00.00]origin")
        let sline = sl.getLyricList()[0]
        sline.setText("txtA")
        sline.setSecondText("txtB")
        sline.setBeginTime(1000)
        sline.setNextTime(2000)
        this.check(sline.getText() == "txtA" && sline.getSecondText() == "txtB"
            && sline.getBeginTime() == 1000 && sline.getNextTime() == 2000, "Case18_LYRICLINE_SETTERS_DIRECT")

        // 内部跨包 setter 直接调用: Lyric 状态写入口
        let slyric = parser.parse("[00:00.00]ok")
        slyric.setParseStatus(LyricParseStatus.Failed)
        let statusNowFailed = this.isFailedStatus(slyric.getParseStatus())
        slyric.setFailedLineCount(3)
        this.check(statusNowFailed && slyric.getFailedLineCount() == 3, "Case19_LYRIC_STATUS_SETTERS_DIRECT")

        // 元数据 getter: [ti:]/[ar:]/[al:]/[by:]/[offset:] 标签解析
        let metaLyric = parser.parse("[ti:画心][ar:张靓颖][al:432326][by:刀郎][offset:0][00:01.00]第一行")
        this.check(metaLyric.getTitle() == "画心" && metaLyric.getArtist() == "张靓颖"
            && metaLyric.getAlbum() == "432326" && metaLyric.getBy() == "刀郎"
            && metaLyric.getOffset() == 0, "Case20_METADATA_GETTERS")

        // 重载决议护栏: 向 parse 传两个 String 实参会被仓颉展开匹配到 parse(Array<String>) 单轨重载
        // (Array 形参可接多个 T 实参), 而非"报错"或"静默丢轨"; 双语必须显式用 parse(Array, Array)
        let twoStr = parser.parse("[00:00.00]en", "[00:00.00]cn")
        this.check(this.isSuccessStatus(twoStr.getParseStatus())
            && twoStr.getLyricList().size == 2
            && twoStr.getLyricList()[0].getSecondText() == ""
            && twoStr.getLyricList()[1].getSecondText() == "", "Case23_MULTI_STRING_TO_ARRAY_OVERLOAD")
    }

    // 适配器类用例: LyricLineDataSource 构造/CRUD/notify 链路
    private func adapterCases(goodLyric: Lyric): Unit {
        // Case 1: LyricLineDataSource 构造 + notifyDataDelete(listenerOp=None 不崩溃)
        var caught: Bool = false
        try {
            let ds = LyricLineDataSource(ArrayList<LyricLine>())
            ds.notifyDataDelete(0)
            ds.notifyDataDelete(99)
            ds.isEmpty()
        } catch (_) { caught = true }
        this.check(!caught, "Case1_ADAPTER_DATASOURCE_GUARD")

        // addDataList / clear / getData / totalCount
        let ds2 = LyricLineDataSource(ArrayList<LyricLine>())
        ds2.addDataList(goodLyric.getLyricList().toArray(), autoFlush: false)
        let before = ds2.totalCount()
        ds2.clear(autoFlush: false)
        let after = ds2.totalCount()
        this.check(before == 1 && after == 0, "Case7_ADAPTER_ADD_CLEAR_CRUD")

        let ds3 = LyricLineDataSource(goodLyric.getLyricList())
        let got = ds3.getData(0)
        this.check(got.getBeginTime() >= 0, "Case8_ADAPTER_TOTALCOUNT_GETDATA")

        // notify 通知链(无 listener 守卫)
        let dsL = LyricLineDataSource(goodLyric.getLyricList())
        var notifySafe = true
        try {
            dsL.notifyDataAdd(0)
            dsL.notifyDataReload()
            dsL.notifyDataDelete(0)
        } catch (_) { notifySafe = false }
        this.check(notifySafe && dsL.totalCount() == 1, "Case15_DATASOURCE_NOTIFY_GUARD")
    }

    // 文件解析用例: FileParser + rawfile 资源(异常受保护并输出诊断，不中断套件)
    private func fileParseCases(): Unit {
        var fileParseOk: Bool = false
        try {
            let fp = FileParser()
            let fileLyric = fp.parse("send_it_cn.lrc", abilityContext: AppStorage.get("globalAbilityContext"))
            fileParseOk = this.isSuccessStatus(fileLyric.getParseStatus())
                && fileLyric.getLyricList().size >= 1
            if (!fileParseOk) {
                Hilog.info(0x000000, "SmokeTest",
                    "Case10 diag: lyricLines=" + fileLyric.getLyricList().size.toString()
                    + ", failedLines=" + fileLyric.getFailedLineCount().toString()
                    + " (check rawfile send_it_cn.lrc & AppStorage key globalAbilityContext)")
            }
        } catch (e: Exception) {
            Hilog.info(0x000000, "SmokeTest", "Case10 diag: exception " + e.message)
        }
        this.check(fileParseOk, "Case10_FILEPARSER_PARSE")

        // 双文件重载: parse(mainLyrFile, secondLyrFile, abilityContext)
        var dualFileOk: Bool = false
        try {
            let fpDual = FileParser()
            let dualFile = fpDual.parse("send_it_cn.lrc", "send_it_cn.lrc", abilityContext: AppStorage.get("globalAbilityContext"))
            dualFileOk = !this.isFailedStatus(dualFile.getParseStatus())
                && !this.isEmptyStatus(dualFile.getParseStatus())
                && dualFile.getLyricList().size >= 1
            if (!dualFileOk) {
                Hilog.info(0x000000, "SmokeTest",
                    "Case22 diag: lyricLines=" + dualFile.getLyricList().size.toString()
                    + ", failedLines=" + dualFile.getFailedLineCount().toString()
                    + " (check rawfile send_it_cn.lrc & AppStorage key globalAbilityContext)")
            }
        } catch (e: Exception) {
            Hilog.info(0x000000, "SmokeTest", "Case22 diag: exception " + e.message)
        }
        this.check(dualFileOk, "Case22_FILEPARSER_DUAL_OVERLOAD")
    }

    // 控制器类用例: 全 setter/getter + 颜色 setter/getter + lyricsScrolling 定时器 + AlignMode
    private func controllerCases(goodLyric: Lyric): Unit {
        // LyricController 构造 + 全 setter/getter
        let ctrl = LyricController()
        ctrl.setLyric(goodLyric)
        ctrl.setTextSize(24.0)
        ctrl.setHighlightScale(2.0)
        ctrl.setHighlightBold(true)
        ctrl.setLineSpace(20.0)
        ctrl.setAnimationDuration(100)
        ctrl.setCacheSize(50)
        ctrl.setEmptyHint("--")
        ctrl.setAlignMode(AlignMode.Center)
        ctrl.updatePosition(500)
        let ok11 = ctrl.getLyric().isSome()
            && ctrl.getTextSize() == 24.0
            && ctrl.getHighlightScale() == 2.0
            && ctrl.isHighlightBold()
            && ctrl.getLineSpace() == 20.0
            && ctrl.getAnimationDuration() == 100
            && ctrl.getCacheSize() == 50
            && ctrl.getEmptyHint() == "--"
            && this.isAlignCenter(ctrl.getAlignMode())
        this.check(ok11, "Case11_CONTROLLER_SETTERS_GETTERS")

        // lyricsScrolling 定时器
        let ctrlS = LyricController()
        ctrlS.setLyric(goodLyric)
        var timerOk: Bool = false
        try {
            let t = ctrlS.lyricsScrolling({ _ => () })
            timerOk = t.isSome()
            if (let Some(timer) <- t) { timer.cancel() }
        } catch (_) { timerOk = false }
        this.check(timerOk, "Case16_CONTROLLER_LYRICS_SCROLLING")

        // AlignMode 双常量 + toString
        let leftStr = AlignMode.Left.toString()
        let centerStr = AlignMode.Center.toString()
        this.check(leftStr == "Left" && centerStr == "Center" && !this.isAlignCenter(AlignMode.Left),
            "Case17_ALIGNMODE_BOTH_CONSTANTS")

        // 颜色 setter/getter: setTextColor/getTextColor + setHighlightColor/getHighlightColor
        // 注: 本 SDK 的 Color 类型不支持 == / 模式比较，此处验证四个成员调用链可达（无异常），不比对色值
        let ctrlC = LyricController()
        var colorOk: Bool = false
        try {
            let chainedC = ctrlC.setTextColor(Color.RED).setHighlightColor(Color.GREEN)
            let _ = chainedC.getTextColor()
            let _ = chainedC.getHighlightColor()
            colorOk = true
        } catch (_) { colorOk = false }
        this.check(colorOk, "Case21_CONTROLLER_COLOR_SETTERS_GETTERS")
    }

    // 扩展函数与展示类用例: 格式化契约 + toString
    private func miscCases(): Unit {
        // duration2text/seconds2text 格式契约: 分钟不补零, 秒补零
        this.check(duration2text(65000) == "1:05" && seconds2text(65) == "1:05"
            && seconds2text(0) == "0:00" && seconds2text(59) == "0:59"
            && seconds2text(3600) == "60:00", "Case12_EXT_DURATION_SECONDS_2TEXT")

        let modeStr = AlignMode.Center.toString()
        this.check(modeStr == "Center", "Case13_ALIGNMODE_TOSTRING")

        let parser = LyricParser()
        let one = parser.parse("[00:00.00]ok")
        let tStr = one.getLyricList()[0].toString()
        this.check(!tStr.isEmpty(), "Case14_LYRICLINE_TOSTRING")
    }

    private func runAll(): Unit {
        this.passCount = 0
        this.failCount = 0
        let parser = LyricParser()
        let goodLyric = parser.parse("[00:00.00]ok")
        this.parseCases()
        this.adapterCases(goodLyric)
        this.fileParseCases()
        this.controllerCases(goodLyric)
        this.miscCases()
        let result: String = "PASS=" + this.passCount.toString() + " FAIL=" + this.failCount.toString()
        Hilog.info(0x000000, "SmokeTest", result)
        this.summary = result
    }

    func build() {
        Column {
            Text("SmokeLint Test")
                .width(100.percent)
                .fontColor(0x000000)
                .backgroundColor(0xFFFFFF)
                .fontSize(25)
                .textAlign(TextAlign.Center)
            Divider()
                .color(0x000000)
                .strokeWidth(1)
                .margin(top: 10, bottom: 10)
            Button("Run Smoke (23 cases)")
                .height(50)
                .fontColor(Color(0x000000))
                .width(100.percent)
                .backgroundColor(0x87CEEB)
                .onClick{ _ =>
                    this.runAll()
                }
            Text("结果: ${this.summary}")
                .fontColor(Color(0x000000))
                .fontSize(18)
                .padding(4)
                .textAlign(TextAlign.Start)
            Button("Back")
                .height(50)
                .fontColor(Color(0x000000))
                .width(100.percent)
                .backgroundColor(0x87CEEB)
                .onClick{ _ =>
                    Router.back()
                }
            Text("hilog 过滤: hdc shell hilog -x | grep SmokeTest")
                .fontColor(Color(0x000000))
                .fontSize(14)
                .padding(4)
                .textAlign(TextAlign.Start)
        }
        .width(100.percent)
        .height(100.percent)
        .backgroundColor(0xFFFFFF)
    }
}
