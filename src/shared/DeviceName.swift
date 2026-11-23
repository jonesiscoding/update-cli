//
//  DeviceName.swift
//  update-cli
//
//  Object struct representing a Apple device name. Provides access to long, short, and bundle representations of the device name.

//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation
import SystemConfiguration

struct DeviceName {
    static var long: String? {
        // Establish a temporary session with the System Configuration dynamic store
            guard let store = SCDynamicStoreCreate(kCFAllocatorDefault, "com.yourdomain.fqdnlookup" as CFString, nil, nil) else {
                return nil
            }
            
            // Query the global "Setup:/System" preferences key dictionary
            let systemKey = "Setup:/System" as CFString
            guard let propertyList = SCDynamicStoreCopyValue(store, systemKey) else {
                return nil
            }
            
            // Cast the property list to a Swift Dictionary
            guard let dict = propertyList as? [String: Any] else {
                return nil
            }
            
            // Extract the explicit "HostName" key (this maps directly to scutil --get HostName)
            return dict["HostName"] as? String
    }
    
    static var short: String? {
        // Split the hostname into components
        guard let hostname = self.long else {
            return nil
        }
        
        let components = hostname.components(separatedBy: ".")
        
        // If we have less than 2 components, we can't form a reverse domain
        guard components.count >= 2 else {
            return nil
        }
        
        // Get the machine name (first component)
        return components[0]
    }
    
    static var bundle: String? {
        // Split the hostname into components
        guard let hostname = DeviceName.long else {
            return nil
        }
        
        // Split the hostname into components
        let components = hostname.components(separatedBy: ".")
        
        // If we have less than 2 components, we can't form a reverse domain
        guard components.count >= 2 else {
            return nil
        }
        
        // Create a list of domain components excluding the machine name
        let domainComponents = Array(components.dropFirst())
        
        // If we only have one domain component left, just return it
        guard domainComponents.count >= 1 else {
            return nil
        }
        
        // Join the remaining components in reverse order for reverse domain format
        return domainComponents.reversed().prefix(2).joined(separator: ".")
    }
}
