//
//  UpdateFile.swift
//  update-cli
//
//  Utilities for managing update-related files with caching mechanisms.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2023-04 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

class CacheTime {
    var minutes: Int
    var date: Date {
        return Calendar.current.date(byAdding: .minute, value: Int(0 - self.minutes), to: Date())!
    }

    init(_ minutes: Int) {
        let upMinutes: Int = Int(CacheTime.uptime() / 60)
        if minutes > upMinutes {
            self.minutes = upMinutes
        } else {
            self.minutes = minutes
        }
    }

    static func uptime() -> time_t {
        var boottime: timeval = timeval()
        var mib: [Int32] = [CTL_KERN, KERN_BOOTTIME]
        var size: Int = MemoryLayout<timeval>.stride
            
        var now: time_t = time_t()
        var uptime: time_t = -1
            
        time(&now)
        if (sysctl(&mib, 2, &boottime, &size, nil, 0) != -1 && boottime.tv_sec != 0) {
            uptime = now - boottime.tv_sec
        }
        return uptime
    }
}

class UpdateFile {
    var location: URL

    init(location: URL, cacheTime: Int = 30) throws {
        let fm = FileManager()
        let cache = CacheTime(cacheTime)

        if fm.fileExists(atPath: location.path) {
            if let attributes: [FileAttributeKey : Any] = try? FileManager.default.attributesOfItem(atPath: location.path) as [FileAttributeKey: Any],
            let creationDate: Date = attributes[FileAttributeKey.modificationDate] as? Date {
                if creationDate < cache.date {
                    try fm.removeItem(at: location)
                    fm.createFile(atPath: location.path, contents: nil)
                }
            }
        } else {
            fm.createFile(atPath: location.path, contents: nil)
        }

        self.location = location
    }

    func isEmpty() -> Bool {
        if let fileAttributes: [FileAttributeKey : Any] = try? FileManager.default.attributesOfItem(atPath: self.location.path) {
            if let bytes: Int64 = fileAttributes[.size] as? Int64 {
                if bytes > 0 {
                    return false
                }
            }
        }

        return true
    }
}
//
//class JsonUpdateFile: UpdateFile {
//    init(prefix: String, cacheTime: Int = 30) throws {
//        try super.init(location: URL(fileURLWithPath: "\(workPath)/\(prefix).json"), cacheTime: cacheTime)
//    }
//}
//
//class RawUpdateFile: UpdateFile {
//    init(prefix: String, cacheTime: Int = 30) throws {
//        try super.init(location: URL(fileURLWithPath: "\(workPath)/\(prefix).raw"), cacheTime: cacheTime)
//    }
//}
