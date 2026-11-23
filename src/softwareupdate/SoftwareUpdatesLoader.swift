//
//  SoftwareUpdatesLoader.swift
//  update-cli
//
//  Parses and loads macOS software updates from the 'softwareupdate' command output.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2023-04 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

class SoftwareUpdateLoader: UpdateLoader {
    
    let excludedLines: [String] = [
        "Software Update Tool",
        "XType:",
        "Finding available software",
        "Software Update found the following new or updated software:",
        "The operation couldn’t be completed."
    ]
    
    func isUpdateLine(line: String) -> Bool {
        if(line.isEmpty) {
            return false
        }

        for bad: String in self.excludedLines {
            if line.contains(bad) {
                return false
            }
        }
        
        return true
    }

    private func normalize(_ str: String) -> String {
        var normal =  str.replacingOccurrences(of: "* Label: ", with: "Label: ")
        normal = normal.replacingOccurrences(of: "\t", with: "")
        normal = normal.trimmingCharacters(in: .whitespacesAndNewlines)
        
        return normal
    }
    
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
        
        if T.self == [SoftwareUpdate].self {
            
            var parsed: [SoftwareUpdate] = []
            let myLines: [String] = output.components(separatedBy: .newlines)
            var joinedLines: [[String]] = []
            for line: String in myLines {
                if(self.isUpdateLine(line: line)) {
                    
                    if line.hasPrefix("* Label: ") {
                        joinedLines.append([])
                    }
                    
                    if !joinedLines.isEmpty {
                        joinedLines[joinedLines.endIndex - 1].append(self.normalize(line))
                    }
                }
            }
            
            for lines in joinedLines {
                let fullLine: String = lines.joined(separator: ", ")
                if let update: SoftwareUpdate = try? SoftwareUpdate(fromLine: fullLine) {
                    parsed.append(update)
                }
            }
            
            return parsed as? T
        }
        
        if T.self == SoftwareUpdate.self {
            if(self.isUpdateLine(line: output)) {
                let line: String = self.normalize(output)
                if let update: SoftwareUpdate = try? SoftwareUpdate(fromLine: line) {
                    return update as? T
                }
            }
        }
        
        return nil
    }
    
    public func pull() throws -> String {
        let task: Process = Process()
        task.executableURL = MacOsExecutable.softwareupdate.url
        task.arguments = ["--list", "--all", "--include-config"]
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
