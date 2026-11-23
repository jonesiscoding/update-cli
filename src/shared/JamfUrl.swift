//
//  JamfUrl.swift
//  update-cli
//
//  Object representing the JAMF Pro URL, with utilities to extract a bundle prefix.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//
//

import Foundation

struct JamfUrl {
    static var url: String? {
        // Define the path to the plist file
        let plistPath = "/Library/Preferences/com.jamfsoftware.jamf.plist"
        
        // Check if the file exists
        guard FileManager.default.fileExists(atPath: plistPath) else {
            print("Plist file not found at \(plistPath)")
            return nil
        }
        
        do {
            // Read the plist data
            let data = try Data(contentsOf: URL(fileURLWithPath: plistPath))
            
            // Parse the plist
            if let plist = try PropertyListSerialization.propertyList(
                from: data,
                options: [],
                format: nil
            ) as? [String: Any] {
                
                // Extract the jss_url value
                return plist["jss_url"] as? String
            }
        } catch {
            print("Error reading or parsing plist: \(error)")
        }
        
        return nil
    }
    
    static var bundle: String? {
        // Split the hostname into components
        guard let jamfURL = self.url else {
            return nil
        }
        
        // Check if it's a jamfcloud URL
        if jamfURL.contains("jamfcloud.com") {
            // For jamfcloud URLs like https://ep.jamfcloud.com
            // Extract the part before .jamfcloud.com
            let components = jamfURL.components(separatedBy: ".jamfcloud.com")
            if components.count > 1 {
                // Get the first component which is the endpoint
                let endpoint = components[0].components(separatedBy: "https://")[1]
                return "org.\(endpoint)"
            }
        } else {
            // For regular JSS URLs like https://jss.domain.com
            // Remove protocol and get the domain parts
            var cleanURL = jamfURL.replacingOccurrences(of: "https://", with: "")
            cleanURL = cleanURL.replacingOccurrences(of: "http://", with: "")
            
            // Split by dots and reverse the order
            let parts = cleanURL.split(separator: ".")
            
            if parts.count >= 2 {
                // Take all parts except the first one (the subdomain)
                // and reverse them to create the reverse domain
                let reversedParts = Array(parts.dropFirst()).reversed()
                return reversedParts.joined(separator: ".")
            }
        }
        
        return nil
    }
}
