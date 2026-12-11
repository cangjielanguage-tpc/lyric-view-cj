package ohos_app_cangjie_entry

internal import ohos.base.LengthProp
internal import ohos.component.Column
internal import ohos.component.Row
internal import ohos.component.Button
internal import ohos.component.Text
internal import ohos.component.CustomView
internal import ohos.component.CJEntry
internal import ohos.component.ForEach
internal import ohos.component.loadNativeView
internal import ohos.component.ShapeType
internal import ohos.state_manage.SubscriberManager
internal import ohos.state_manage.ObservedProperty
internal import ohos.state_manage.LocalStorage
import ohos.state_macro_manage.Entry
import ohos.state_macro_manage.Component
import ohos.state_macro_manage.State
import ohos.state_macro_manage.r
import lyricview.extensions.*
import ohos.hilog.Hilog
import ohos.router.Router

import ohos_app_cangjie_entry.pages.*

@Entry
@Component
class EntryView {
    var simpleList: Array<String> = ["TestCase", "LyricViewTestCase", "TestLyricViewCase", "TestSmokeLint"]
    func build() {
        Row {
            Column {
                ForEach(this.simpleList, itemGeneratorFunc: {item: String, _: Int64 =>
                    Button(item).onClick {
                        evt => Router.push(url: item)
                    }.shape(ShapeType.Normal)
                    .stateEffect(true)
                    .borderRadius(8)
                    .backgroundColor(0x317aff)
                    .width(90)
                })

            }.width(100.percent)
        }.height(100.percent)
    }
}
