import Darwin
import Foundation
import IOKit

/// 每次只采集一个维度；需要两次采样的维度在第一次调用时留下基线。
nonisolated struct ProcessUsage: Sendable {
    private struct CounterSample: Sendable {
        var values: [Int32: UInt64]
        var time: UInt64
    }

    private var cpuSample: CounterSample?
    private var energySample: CounterSample?
    private var gpuSample: CounterSample?

    /// proc_pid_rusage 的 CPU 时间字段是 mach absolute time 的 tick，不是纳秒。
    static let cpuTimebase: Double = {
        var info = mach_timebase_info_data_t()
        mach_timebase_info(&info)
        return Double(info.numer) / Double(info.denom)
    }()

    mutating func sample(_ kind: String) -> [UsageItem]? {
        switch kind {
        case "cpu":
            let now = DispatchTime.now().uptimeNanoseconds
            let values = Self.cpuTimes()
            let items = Self.changes(values, from: cpuSample, now: now, scale: 100 * Self.cpuTimebase)
            cpuSample = CounterSample(values: values, time: now)
            return items
        case "power":
            let now = DispatchTime.now().uptimeNanoseconds
            let values = Self.energyTimes()
            let items = Self.changes(values, from: energySample, now: now, scale: 1)
            energySample = CounterSample(values: values, time: now)
            return items
        case "gpu":
            let now = DispatchTime.now().uptimeNanoseconds
            let values = Self.gpuTimes()
            let items = Self.changes(values, from: gpuSample, now: now, scale: 100)
            gpuSample = CounterSample(values: values, time: now)
            return items
        case "memory":
            return Self.memoryFootprints()
        default:
            return nil
        }
    }

    private static func changes(_ values: [Int32: UInt64], from previous: CounterSample?, now: UInt64, scale: Double) -> [UsageItem] {
        guard let previous, now > previous.time else { return [] }
        let elapsed = Double(now - previous.time)
        return values.compactMap { pid, value in
            guard let old = previous.values[pid], value > old else { return nil }
            return UsageItem(name: name(pid), value: Double(value - old) / elapsed * scale, pid: pid)
        }
    }

    private static func memoryFootprints() -> [UsageItem] {
        allPIDs().compactMap { pid in
            guard let info = rusage(pid), info.ri_phys_footprint > 0 else { return nil }
            return UsageItem(name: name(pid), value: Double(info.ri_phys_footprint), pid: pid)
        }
    }

    private static func cpuTimes() -> [Int32: UInt64] {
        var values: [Int32: UInt64] = [:]
        for pid in allPIDs() {
            guard let info = rusage(pid) else { continue }
            values[pid] = info.ri_user_time &+ info.ri_system_time
        }
        return values
    }

    private static func energyTimes() -> [Int32: UInt64] {
        var values: [Int32: UInt64] = [:]
        for pid in allPIDs() {
            guard let info = rusage(pid) else { continue }
            values[pid] = info.ri_energy_nj
        }
        return values
    }

    private static func allPIDs() -> [Int32] {
        let count = proc_listallpids(nil, 0)
        guard count > 0 else { return [] }
        var pids = [Int32](repeating: 0, count: Int(count) + 64)
        let actual = proc_listallpids(&pids, Int32(pids.count * MemoryLayout<Int32>.stride))
        guard actual > 0 else { return [] }
        return pids.prefix(Int(actual)).filter { $0 > 0 }
    }

    private static func rusage(_ pid: Int32) -> rusage_info_v6? {
        var info = rusage_info_v6()
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { raw in
                proc_pid_rusage(pid, RUSAGE_INFO_V6, raw)
            }
        }
        return result == 0 ? info : nil
    }

    private static func name(_ pid: Int32) -> String {
        var buffer = [CChar](repeating: 0, count: 256)
        if proc_name(pid, &buffer, 256) > 0 {
            return String(cString: buffer)
        }
        return pid == 0 ? "kernel_task" : "PID \(pid)"
    }

    /// IOGPU 的 AGXDeviceUserClient 节点把当前命令队列的累计 GPU 时间放在
    /// AppUsage[].accumulatedGPUTime，创建者字符串里带 PID（单位纳秒）。
    private static func gpuTimes() -> [Int32: UInt64] {
        var values: [Int32: UInt64] = [:]
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOGPU"), &iterator) == KERN_SUCCESS else { return values }
        while case let service = IOIteratorNext(iterator), service != 0 {
            visitGPU(service, values: &values)
            IOObjectRelease(service)
        }
        IOObjectRelease(iterator)
        return values
    }

    private static func visitGPU(_ entry: io_registry_entry_t, values: inout [Int32: UInt64]) {
        if let className = IOObjectCopyClass(entry)?.takeRetainedValue() as? String, className == "AGXDeviceUserClient",
           let creator = IORegistryEntryCreateCFProperty(entry, "IOUserClientCreator" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? String,
           let prefix = creator.split(separator: ",", maxSplits: 1).first, prefix.hasPrefix("pid "),
           let pid = Int32(prefix.dropFirst(4).trimmingCharacters(in: .whitespaces)),
           let usage = IORegistryEntryCreateCFProperty(entry, "AppUsage" as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() as? [[String: Any]] {
            for item in usage {
                if let time = item["accumulatedGPUTime"] as? NSNumber {
                    values[pid, default: 0] &+= time.uint64Value
                }
            }
        }
        var children: io_iterator_t = 0
        guard IORegistryEntryGetChildIterator(entry, kIOServicePlane, &children) == KERN_SUCCESS else { return }
        while case let child = IOIteratorNext(children), child != 0 {
            visitGPU(child, values: &values)
            IOObjectRelease(child)
        }
        IOObjectRelease(children)
    }
}
