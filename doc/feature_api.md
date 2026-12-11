# lyric-view-cj

## 介绍

lyric-view-cj 是一个可关联音乐播放器的自定义歌词组件。

## 1 关联音乐播放器的自定义歌词组件

前置条件：NA

场景：

1. 从文件解析双语歌词
2. 从文本解析双语歌词
3. 设置拖动歌词时选中歌词的字体颜色
4. 设置拖动歌词时左侧时间字体颜色
5. 设置歌词为空时屏幕中央显示的文字，如“暂无歌词”
6. 支持自定义样式

### 1.1 主要接口

#### 1.1.1 LyricLine

```
public open class LyricLine {
// 可见性说明：构造器为 protected（当前模块内可见，外部模块不可直接实例化）——
// LyricParser / FileParser / LyricView 经 protected 构造器内部创建实例；外部子类可继承并调用 super()
// 例外说明：setText/setSecondText/setBeginTime/setNextTime 有意保留 public——
// 供外部基于 getLyricList() 获取的实例做二次加工与测试断言（误用风险：直接改写组件内部状态）

    /**
     * 获取下一行歌词起始时间戳
     *
     * 返回值 Int64 - 下一行歌词起始时间戳
     */
    public func getNextTime(): Int64 
    
    /**
     * 获取当前行歌词起始时间戳
     *
     * 返回值 Int64 - 当前行歌词起始时间戳
     */
    public func getBeginTime(): Int64
    
    /**
     * 获取第一种语言歌词内容
     *
     * 返回值 String - 第一种语言歌词内容
     */
    public func getText(): String
    
    /**
     * 获取第二种语言歌词内容
     *
     * 返回值 String - 第二种语言歌词内容
     */
    public func getSecondText(): String

    /**
     * 设置第一种语言歌词内容（由 LyricParser / FileParser 内部调用，外部一般无需直接调用）
     *
     * 参数 text - 第一种语言歌词内容
     */
    public func setText(text: String): LyricLine

    /**
     * 设置第二种语言歌词内容（由解析器双语合并时内部调用）
     *
     * 参数 secondText - 第二种语言歌词内容
     */
    public func setSecondText(secondText: String): LyricLine

    /**
     * 设置当前行歌词起始时间戳（由解析器内部调用）
     *
     * 参数 beginTime - 起始时间戳（毫秒）
     */
    public func setBeginTime(beginTime: Int64): LyricLine

    /**
     * 设置下一行歌词起始时间戳（由解析器排序回填时内部调用）
     *
     * 参数 nextTime - 下一行起始时间戳（毫秒）
     */
    public func setNextTime(nextTime: Int64): LyricLine

    /**
     * 单行歌词数据结构信息字符串形式
     *
     * 返回值 String - 单行歌词数据结构信息
     */
    public func toString(): String

}
```
#### 1.1.2 Lyric

```
public enum LyricParseStatus {
    | Success
    | Empty
    | PartialFailure
    | Failed
}

public class Lyric {

    /**
     * 获取歌词艺术家
     *
     * 返回值 String - 歌词艺术家
     */
    public func getArtist(): String 
    
    /**
     * 获取标题
     *
     * 返回值 String - 标题
     */
    public func getTitle(): String
    
    /**
     * 获取专辑
     *
     * 返回值 String - 专辑
     */
    public func getAlbum(): String
    
    /**
     * 获取作者
     *
     * 返回值 String - 作者
     */
    public func getBy(): String
    
    /**
     * 获取时间戳偏移量
     *
     * 返回值 Int64 - 时间戳偏移量
     */
    public func getOffset(): Int64
    
    /**
     * 获取歌词行数组
     *
     * 返回值 ArrayList<LyricLine> - 歌词行数组
     */
    public func getLyricList(): ArrayList<LyricLine>

    /**
     * 获取解析状态，调用方可以用此替代捕获异常的方式判断解析结果
     *
     * 返回值 LyricParseStatus - 解析状态：
     *   Empty          - 输入为空（空字符串、空数组或双轨均为空），未产出歌词行
     *   Failed         - 单轨解析未产出任何有效歌词行（如 parse(Array<String>) 中全部行非法），
     *                    或双轨合并时两轨均为 Failed
     *   PartialFailure - 存在解析失败的行（失败行被直接丢弃，不产出兜底行，失败行数见 getFailedLineCount）；
     *                    或双轨合并时任一轨为 Failed/PartialFailure。注意 parse(String) 内部按双轨合并处理，
     *                    全部行非法时主轨为 Failed、副轨为 Empty，合并结果为 PartialFailure（此时 getLyricList() 为空）
     *   Success        - 全部行解析成功（无失败行且产出行数大于 0）
     */
    public func getParseStatus(): LyricParseStatus

    /**
     * 设置解析状态（有意保留 public：供外部基于实例做状态加工与测试断言；解析器写入路径，外部一般无需直接调用）
     *
     * 参数 status - 解析状态
     */
    public func setParseStatus(status: LyricParseStatus): Unit

    /**
     * 获取解析失败的行数，可与 getParseStatus 组合用于定位歌词问题
     *
     * 返回值 Int64 - 解析失败的行数
     */
    public func getFailedLineCount(): Int64

    /**
     * 设置解析失败行数（有意保留 public：供外部做测试断言与状态修正；解析器写入路径，外部一般无需直接调用）
     *
     * 参数 count - 失败行数
     */
    public func setFailedLineCount(count: Int64): Unit
}
```

#### 1.1.3 LyricParser

```
public class LyricParser  {

    /**
     * 解析本地歌词
     * 例如 [ti:镜听][ar:刀郎][al:山歌寥哉][by:刀郎音乐工作室][offset:0][00:00.00]作词：刀郎[00:01.50]作曲：刀郎[00:03.20]制作人：刀郎[00:05.80]编曲：刀郎[00:08.30][00:19.00]因为梦没有留下种子镜光嘲笑她的发丝
     *
     * 参数 source - 字符串格式的歌词
     * 返回值 Lyric - 歌词数据结构
     */
    public func parse(source: String): Lyric

   
    /**
     * 解析本地歌词
     *  例如：
     *  [ti:画心]
     *  [ar:张靓颖]
     *  [al:432326]
     *  [by:]
     *  [offset:0]
     *  [00:00.10]画心 - 张靓颖
     *  [01:05.49]看不穿 是你失落的魂魄
     *
     * 参数 text - 字符串数组格式的歌词
     * 注意：仓颉语言允许向 Array<String> 形参传多个 String 实参，故 parse("行1", "行2")
     *       等价于 parse(["行1", "行2"])，按单轨解析（各元素为一行、无副轨文本）；
     *       双语解析请显式使用 parse(Array<String>, Array<String>) 重载
     * 返回值 Lyric - 歌词数据结构
     */
    public func parse(text: Array<String>): Lyric
    
    /**
     * 解析双语字符串数组格式的本地歌词
     *
     * 参数 mainLyric - 第一种语言歌词
     * 参数 secondLyric - 第二种语言歌词
     * 返回值 Lyric - 歌词数据结构
     */
    public func parse(mainLyric: Array<String>, secondLyric: Array<String>): Lyric
}

```
#### 1.1.4 FileParser

```
public class FileParser{
    /**
     * 解析文件歌词
     *
     * 参数 source - 文件地址
     * 参数 abilityContext - 上下文
     * 返回值 Lyric - 歌词数据结构
     */
    public func parse(source: String, abilityContext!: ?AbilityContext): Lyric
    
    /**
     * 解析文件歌词
     *
     * 参数 mainLyrFile - 第一种语言文件地址
     * 参数 secondLyrFile - 第一种语言文件地址
     * 参数 abilityContext - 上下文
     * 返回值 Lyric - 歌词数据结构
     */
    public func parse(mainLyrFile: String, secondLyrFile: String, abilityContext!: ?AbilityContext): Lyric
}
```
#### 1.1.5 LyricController LyricView 组件控制器

```

public class LyricController {
    
    /**
     * 设置歌词内容，需要通过提供的 LyricParser 或 FileParser 解析歌词。
     *
     * 参数 lyric - 歌词
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setLyric(lyric: ?Lyric): LyricController 

    /**
     * 更新媒体播放进度，组件会自动刷新歌词显示。
     *
     * 参数 mediaPosition - 媒体播放进度
     * 返回值 Unit
     */
    public func updatePosition(mediaPosition: Int64): Unit

    /**
     * 获取歌词信息
     *
     * 返回值 ?Lyric - 歌词信息
     */
    public func getLyric(): ?Lyric

    /**
     * 启动自动滚动定时器，按当前歌词时间轴周期性推进播放进度并触发回调。
     * 适用于无真实播放器驱动的演示或预览场景。
     *
     * 参数 cbFn - 滚动回调，入参为推进后的媒体进度（毫秒）
     * 返回值 ?Timer - 滚动定时器，调用方可通过 cancel() 主动停止滚动
     * 说明：重复调用会自动取消上一次返回的 Timer 并使旧回调失效（内部先 cancel 旧定时器再创建新定时器），
     *       无需调用方手动取消；回调每秒触发一次，在异步协程中执行，进度每次推进 1000ms
     */
    public func lyricsScrolling(cbFn: (Int64) -> Unit): ?Timer

    /**
     * 设置歌词文本普通颜色，默认为灰白。
     *
     * 参数 color -  文本普通颜色
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setTextColor(color: Color): LyricController 

    /**
     * 获取歌词文本普通颜色，默认为灰白。
     *
     * 返回值 Color - 歌词文本普通颜色
     */
    public func getTextColor(): Color 

    /**
     * 设置歌词文本尺寸，默认为 18 vp。
     *
     * 参数 textSize - 歌词文本尺寸
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setTextSize(textSize: Float64): LyricController 

    /**
     * 获取歌词文本尺寸，默认为 18 vp。
     *
     * 返回值 Float64 - 歌词文本尺寸
     */
    public func getTextSize(): Float64

    /**
     * 设置歌词文本聚焦颜色，当前播放的歌词属于聚焦状态，默认为黑色。
     *
     * 参数 color - 歌词文本聚焦颜色
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setHighlightColor(color: Color): LyricController 

    /**
     * 获取歌词文本聚焦颜色，当前播放的歌词属于聚焦状态，默认为黑色。
     * 返回值 Color - 歌词文本聚焦颜色
     */
    public func getHighlightColor(): Color

    /**
     * 设置歌词文本聚焦缩放，当前播放的歌词属于聚焦状态，默认为 1.2f。
     *
     * 参数 scale - 歌词文本聚焦缩放
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setHighlightScale(scale: Float32): LyricController 

    /**
     * 获取歌词文本聚焦缩放
     * 返回值 - 焦点歌词的比例
     */
    public func getHighlightScale(): Float32 

    /**
     * 设置焦点歌词是否加粗，默认 true
     *
     * 参数 isBold - 是否加粗
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setHighlightBold(isBold: Bool): LyricController

    /**
     * 判断焦点歌词是否加粗
     *
     * 返回值 Bool - 焦点歌词是否加粗
     */
    public func isHighlightBold(): Bool 

    /**
     * 设置歌词行间距，默认为 16vp。
     *
     * 参数 lineSpace - 歌词行间距
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setLineSpace(lineSpace: Float64): LyricController

    /**
     * 获取歌词行间距
     * 返回值 Float64 - 歌词行间距
     */
    public func getLineSpace(): Float64 

    /**
     * 设置歌词滚动动效时长，默认为 300 ms。
     *
     * 参数 duration - 歌词滚动动效时长
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setAnimationDuration(duration: Int32): LyricController 

    /**
     * 获取歌词滚动时长
     * 返回值 Int32 - 歌词滚动时长
     */
    public func getAnimationDuration(): Int32 

    /**
     * 设置歌词绘制的缓存量，在屏幕外会预绘制一定数量的歌词，提升上下滑动的显示性能，默认为 4 行。
     *
     * 参数 cacheSize - 歌词绘制的缓存量
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setCacheSize(cacheSize: Int32): LyricController 

    /**
     * 获取歌词绘制的缓存量
     * 返回值 Int32 - 歌词绘制的缓存量
     */
    public func getCacheSize(): Int32

    /**
     * 设置无歌词时的提示语，默认为`--`。
     *
     * 参数 hint - 无歌词时的提示语
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setEmptyHint(hint: String): LyricController

    /**
     * 获取无歌词时的提示语
     * 返回值 String - 提示 没有歌词时显示
     */
    public func getEmptyHint(): String

    /**
     * 设置歌词显示模式，目前支持居中显示和居左显示。
     *
     * 参数 align - 歌词显示模式，默认 Center
     * 返回值 LyricController - LyricView 组件控制器
     */
    public func setAlignMode(align: AlignMode): LyricController

    /**
     * 获取歌词显示模式
     *
     * 返回值 AlignMode - 歌词显示模式
     */
    public func getAlignMode(): AlignMode
}
```

#### 1.1.6 AlignMode 歌词显示模式

```
public enum AlignMode {
    | Left
    | Center

    public func toString(): String
}
```

- Left - 居左显示
- Center - 居中显示，默认值
- toString - AlignMode 的成员方法，返回枚举名称字符串形式

#### 1.1.7 LyricView

> **对外配置参数约定**：LyricView 对外提供的配置参数以下所列 6 个为准（`controller` / `enableSeek` / `seekUIColor` / `seekLineColor` / `seekUIStyle` / `onSeekAction`），其余字段均为组件内部状态，不应由外部传参。
>
> **可见性处理**：类中原无修饰符的普通字段 `listAdapter` / `scroller` / `centerOffsetSize` / `appResource` 已标注为 `internal`——本库 `lyricview.view` 包内继续可用，跨模块不可访问（双仓外部用例零引用，编译已验证），不计入对外接口面。
>
> **语言约束**：其余字段由 `@State` 等状态宏修饰，**不能**添加 `public` / `internal` / `private` 修饰符（`@State private var x` 会被编译器直接拒绝），因此 `@Component` 生成的构造器在语法上仍可接收这些内部状态字段（实测 `isLyricEmpty` / `textSize` / `currentIndex` 可传入）。这是框架机制而非本库的可选设计；向其传入非默认值可能导致组件状态不一致，请勿在外部使用。

```cangjie
@Component
public class LyricView {
// 歌词组件控制器   
@State var controller:LyricController = LyricController()

    // 是否支持滑动歌词 seek 操作，默认 true 
    @State var enableSeek: Bool 

    //  滑动歌词 seek 界面的按钮和文本颜色，默认 0x000000
    @State var seekUIColor: Color

    // 滑动歌词 seek 进度线颜色，默认 0x000000
    @State var seekLineColor: Color

    // 滑动歌词 seek 界面样式，默认 listItem
    @State var seekUIStyle: String

    // 滑动歌词 seek 回调，返回 true 表示用户消费该事件   
    @State var onSeekAction: (position: Int64) -> Bool         
}
```

#### 1.1.8 LyricLineDataSource 歌词适配器

> 组件内部适配器（LyricView 内部构造并绑定到 List 组件），一般无需直接使用。
> 其中 onRegisterDataChangeListener / onUnregisterDataChangeListener 的参数类型 DataChangeListener 为 ArkUI 框架封闭抽象类（不可继承、不可实例化），仅由 List/LazyForEach 组件内部持有与回调。

```
public class LyricLineDataSource <: IDataSource<LyricLine> {

    /**
     * 构造歌词数据适配器
     *
     * 参数 data_ - 歌词行数据列表
     */
    public LyricLineDataSource(data_: ArrayList<LyricLine>)

    /**
     * 获取数据总行数（IDataSource 契约）
     */
    public func totalCount(): Int64

    /**
     * 获取指定下标的歌词行（IDataSource 契约）
     */
    public func getData(index: Int64): LyricLine

    /**
     * 判断歌词列表是否为空
     */
    public func isEmpty(): Bool

    /**
     * 批量追加歌词行（组件内部写数据入口）
     */
    public func addDataList(list: Array<LyricLine>, autoFlush!: Bool = true): Unit

    /**
     * 清空歌词行（组件内部写数据入口）
     */
    public func clear(autoFlush!: Bool = true): Unit

    /**
     * 通知指定下标新增数据（无监听器时安全跳过）
     */
    public func notifyDataAdd(index: Int64): Unit

    /**
     * 通知指定下标删除数据（无监听器时安全跳过）
     */
    public func notifyDataDelete(index: Int64): Unit

    /**
     * 通知数据整体刷新（无监听器时安全跳过）
     */
    public func notifyDataReload(): Unit

    /**
     * 注册数据变更监听器（IDataSource 契约，由 ArkUI List 组件回调）
     */
    public func onRegisterDataChangeListener(listener: DataChangeListener): Unit

    /**
     * 注销数据变更监听器（IDataSource 契约，由 ArkUI List 组件回调）
     */
    public func onUnregisterDataChangeListener(_: DataChangeListener): Unit
}
```

#### 1.1.9 扩展函数

```
/**
 * 将时长（毫秒）格式化为 m:ss 文本（分钟不补零，如 65 秒输出 1:05）
 *
 * 参数 duration - 时长毫秒数
 * 返回值 String - 格式化文本
 */
public func duration2text(duration: Int64): String

/**
 * 将秒数格式化为 m:ss 文本（分钟不补零，如 65 秒输出 1:05）
 *
 * 参数 seconds - 秒数
 * 返回值 String - 格式化文本
 */
public func seconds2text(seconds: Int64): String
```
