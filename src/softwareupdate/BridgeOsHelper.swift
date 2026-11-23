//
//  BridgeOsHelper.swift
//  update-cli
//
//  Provides utilities for determining the presence of a BridgeOS update for T2-equipped Macs.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import ArgumentParser

class BridgeOsHelper {
    var logFile: String = "/var/log/install.log"
    var binGrep: URL = URL(fileURLWithPath: "/usr/bin/grep")
    var binSP: URL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
    var version: String
    
    init(version: String) {
        self.version = version
    }
    
    func isBridgeOs() throws -> Bool {
        let isT2 = try? isT2();
        if(isT2 ?? false) {
            let task: Process = Process()
            task.executableURL = self.binGrep
            task.arguments = ["-o", "-E", "\"macOS ([a-zA-Z]+) \(self.version) .*BRIDGEOS:([YESNO]+)\"", "\(self.logFile)"]
            let outputPipe: Pipe = Pipe()
            let errorPipe: Pipe = Pipe()
            task.standardOutput = outputPipe
            task.standardError = errorPipe
            try task.run()
            task.waitUntilExit()
            var out: String = ""
            if(task.terminationStatus == 0) {
                let outputData: Data = outputPipe.fileHandleForReading.readDataToEndOfFile()
                out = String(decoding: outputData, as: UTF8.self)
            } else {
                let outputData: Data = outputPipe.fileHandleForReading.readDataToEndOfFile()
                let errorData: Data = errorPipe.fileHandleForReading.readDataToEndOfFile()
                let outputPart: String = String(decoding: outputData, as: UTF8.self)
                let errorPart: String = String(decoding: errorData, as: UTF8.self)
                out = "\(errorPart)\n\(outputPart)"
            }
            
            if(out.contains("BRIDGEOS:YES")) {
                return true
            }
        }
    
        return false
    }
    
    func isIntel() -> Bool {
        #if arch(x86_64)
          return true
        #else
          return false
        #endif
    }
    
    func isT2() throws -> Bool {
        if(isIntel()) {
            let task: Process = Process()
            task.executableURL = binSP
            task.arguments = ["SPiBridgeDataType"]
            let outputPipe: Pipe = Pipe()
            let errorPipe: Pipe = Pipe()
            task.standardOutput = outputPipe
            task.standardError = errorPipe
            try task.run()
            task.waitUntilExit()
            var out: String = ""
            if(task.terminationStatus == 0) {
                let outputData: Data = outputPipe.fileHandleForReading.readDataToEndOfFile()
                out = String(decoding: outputData, as: UTF8.self)
            } else {
                let outputData: Data = outputPipe.fileHandleForReading.readDataToEndOfFile()
                let errorData: Data = errorPipe.fileHandleForReading.readDataToEndOfFile()
                let outputPart: String = String(decoding: outputData, as: UTF8.self)
                let errorPart: String = String(decoding: errorData, as: UTF8.self)
                out = "\(errorPart)\n\(outputPart)"
            }
            
            if(out.contains("Apple T2 Security Chip")) {
                return true
            }
        }
        
        
        return false
    }
}
