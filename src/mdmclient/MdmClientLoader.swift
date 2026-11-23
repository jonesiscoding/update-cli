//
//  MdmClientLoader.swift
//  update-cli
//
//  Handles loading and parsing of mdmclient update information for macOS devices.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

class MdmClientLoader: UpdateLoader {
    
    public func parse<T: Codable>(_ type: T.Type, fileUrl: URL) -> T? {
        do {
            let data: String = try String(contentsOfFile: fileUrl.path(), encoding: .utf8)
            
            return self.parse(type, output: data)
        } catch {
            print(error)
        }
        
        return nil
    }
    
    public func parse<T: Codable>(_ type: T.Type, output: String) -> T? {
        
        if T.self == [MdmClientUpdate].self {
            
            var parsed: [MdmClientUpdate] = []
            
            let myLines: [String] = output.components(separatedBy: .newlines)
            var goodLines: [String] = []
            var joinedLines: [[String]] = []
            var updatesStarted: Bool = false
            for line: String in myLines {
                if(!updatesStarted)  {
                    updatesStarted = line.hasPrefix("Available updates")
                } else if(line.trimmingCharacters(in: .whitespacesAndNewlines) != ")") {
                    goodLines.append(line)
                }
            }
            
            updatesStarted = false
            for line: String in goodLines {
                let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
                
                if(!trimmed.isEmpty) {
                    if(trimmed.hasPrefix("{")) {
                        joinedLines.append([])
                    } else if(!trimmed.hasPrefix("}")) {
                        joinedLines[joinedLines.endIndex - 1].append(line)
                    }
                }
            }

            for lines in joinedLines {
                var updateDictionary: Dictionary<String, String> = [:]
                for line in lines {
                    if line.contains(" = ") {
                        let parts = line.components(separatedBy: " = ")
                        if let key = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) {
                            if let value = parts.last?.trimmingCharacters(in: .whitespacesAndNewlines) {
                                if(key != "AppIdentifiersToClose") {
                                    let normalized = value.trimmingCharacters(in: .punctuationCharacters)
                                    updateDictionary.updateValue(normalized, forKey: key)
                                }
                            }
                        }
                    }
                }
                
                let mdmClientUpdate = MdmClientUpdate(fromDictionary: updateDictionary)
                parsed.append(mdmClientUpdate)
            }
            
            return parsed as? T
        }
        
        return nil
    }
    
    public func pull() throws -> String {
        let task: Process = Process()
        task.executableURL = MacOsExecutable.mdmclient.url
        task.arguments = ["AvailableOSUpdates"]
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
        
        return out
    }
}
