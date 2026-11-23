//
//  JQ.swift
//  update-cli
//
//  Provides a Swift interface for running jq queries on JSON data.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import Subprocess

enum JQError: Error {
    case custom(String)
}

class JQ {
    var query: String
    let json: String
    
    init(json: String, query: String = ".") {
        self.json = json
        self.query = query
    }
    
    init(data: Data,query: String = ".") throws {
        self.query = query
        self.json = String(data: data, encoding: .utf8) ?? "{}"
    }
    
    init(obj: Codable, query: String = ".") throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(obj) else {
            throw JQError.custom("Could not convert object to JSON string.")
        }
        
        self.json = String(data: data, encoding: .utf8) ?? "{}"
        self.query = query
    }
    
    func run() async -> String? {
        
        var arguments: [String] = ["-r"]
            
        if Terminal.isStdOut && Terminal.colors > 0 {
            arguments.append("-C")
        }
        
        arguments.append(self.query)
        
        do {
            let result = try await Subprocess.run(
                .name("jq"),
                arguments: Arguments(arguments),
                input: .string(self.json), // Directly pipes Swift JSON string to jq STDIN
                output: .string(limit: 10 * 1024 * 1024) // 10MB limit safeguard
            )
            
            return result.standardOutput
        } catch {
            print("JQ Execution failed: \(error)")
            return nil
        }
    }
}
