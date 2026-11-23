//
//  Cache.swift
//  update-cli
//
//  Object classes for managing cached update data.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

import Foundation

class DataCache {
    private let fileManager = FileManager.default
    private let appName: String
    private let maxAge: TimeInterval
    
    init(appName: String, maxAgeInSeconds: TimeInterval) {
        self.appName = appName
        self.maxAge = maxAgeInSeconds
    }
    
    private var cacheDirectory: URL? {
        guard let homeDir = fileManager.homeDirectoryForCurrentUser as URL? else { return nil }
        return homeDir.appendingPathComponent(".cache").appendingPathComponent(appName)
    }
    
    /// Publicly accessible check to see if a cache file exists and is within the age limit
    func isFresh(filename: String) -> Bool {
        guard let directory = cacheDirectory else { return false }
        let fileURL = directory.appendingPathComponent("\(filename).json")
        
        // If the file doesn't exist, it's not fresh
        guard fileManager.fileExists(atPath: fileURL.path) else { return false }
        
        do {
            let attributes = try fileManager.attributesOfItem(atPath: fileURL.path)
            if let modificationDate = attributes[.modificationDate] as? Date {
                let age = Date().timeIntervalSince(modificationDate)
                return age <= self.maxAge
            }
        } catch {
            print("Error checking cache attributes: \(error)", to: &standardError)
        }
        
        return false
    }
    
    func save<T: Codable>(_ item: T, filename: String) {
        guard let directory = cacheDirectory else { return }
        
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: nil)
            let fileURL = directory.appendingPathComponent("\(filename).json")
            
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            
            let data = try encoder.encode(item)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Error saving cache: \(error)", to: &standardError)
        }
    }
    
    func read<T: Codable>(_ type: T.Type, filename: String) -> T? {
        guard let directory = cacheDirectory else { return nil }
        let fileURL = directory.appendingPathComponent("\(filename).json")
        
        // Leverage the standalone freshness check
        guard isFresh(filename: filename) else {
            // Silently clean up stale or missing files
            if fileManager.fileExists(atPath: fileURL.path) {
                try? fileManager.removeItem(at: fileURL)
            }
            return nil
        }
        
        // Safely read and decode now that freshness is guaranteed
        do {
            let data = try Data(contentsOf: fileURL)
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            print("Error reading cache payload: \(error)", to: &standardError)
            return nil
        }
    }
}

// Swift CLI helper to print errors to stderr instead of stdout
var standardError = FileHandle.standardError
extension FileHandle: @retroactive TextOutputStream {
    public func write(_ string: String) {
        let data = Data(string.utf8)
        self.write(data)
    }
}


