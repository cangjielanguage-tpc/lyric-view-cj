/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025-2025. All rights reserved.
 */
package lyricview.extensions
import ohos.hilog.Hilog

public class LyricLineDataSource <: IDataSource<LyricLine> {
    public LyricLineDataSource(let data_: ArrayList<LyricLine>) {}

    public var listenerOp: Option<DataChangeListener> = None

    public func totalCount(): Int64 {
        return data_.size
    }

    public func isEmpty(): Bool {
        if(this.data_.size <= 0){
            return true;
        }
        for (i in 0..this.data_.size) {
            var line = data_[i]
            if (!line.getText().trimAscii().isEmpty()) {
                return false
            }
            if (!line.getSecondText().trimAscii().isEmpty()) {
                return false
            }
        }
        return true
    }

    public func getData(index: Int64): LyricLine {
        return data_[index]
    }

    public func getLyricLineData(): ArrayList<LyricLine> {
        return data_
    }

    public func addData(data: LyricLine, autoFlush!: Bool = true): Unit {
        data_.add(data)
        if (autoFlush) {
            this.notifyDataAdd(this.data_.size - 1)
        }
    }

    public func addDataWithIndex(data: LyricLine, index: Int64, autoFlush!: Bool = true): Unit {
        data_.add(data, at: index)
        if (autoFlush) {
            this.notifyDataAdd(index)
        }
    }

    public func addDataList(list: Array<LyricLine>, autoFlush!: Bool = true): Unit {
        for(i in list) {
            this.addData(i, autoFlush: false)
        }
        if (autoFlush) {
            this.notifyDataReload()
        }
    }

    public func clear(autoFlush!: Bool = true): Unit {
        data_.clear()
        if (autoFlush) {
            this.notifyDataReload()
        }
    }

    public func removeData(data: LyricLine, autoFlush!: Bool = true): Unit {
        if (this.data_.size <= 0) {
            return
        }
        var index: Int64 = -1
        for(i in 0..data_.size) {
            if(data_[i].getBeginTime() == data.getBeginTime() && data_[i].getText() == data.getText()) {
                index = i
                break
            }
        }

        if (index >= 0 && index < this.data_.size) {
            this.data_.remove(at: index)
            if (autoFlush) {
                this.notifyDataDelete(index)
            }
        }
    }

    public func notifyDataAdd(index: Int64): Unit {
        if (!listenerOp.isNone()) {
            let listener: DataChangeListener = listenerOp.getOrThrow()
            listener.onDataAdd(index)
        }
    }

    public func notifyDataDelete(index: Int64): Unit {
        if (listenerOp.isNone()) {
            return
        }
        let listener: DataChangeListener = listenerOp.getOrThrow()
        listener.onDataDelete(index)
    }

    public func notifyDataReload(): Unit {
        if(!listenerOp.isNone()){
            let listener: DataChangeListener = listenerOp.getOrThrow()
            listener.onDataReloaded()
        }
    }

    public func onRegisterDataChangeListener(listener: DataChangeListener): Unit {
        listenerOp = listener
    }

    public func onUnregisterDataChangeListener(listener: DataChangeListener): Unit {
        listenerOp = None
    }
}