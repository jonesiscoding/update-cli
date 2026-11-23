//
//  BoolExtension.swift
//  update-cli
//
//  Extension providing convenience properties for converting Bool values to Int and String representations.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2023-04 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

extension Bool {
    var int: Int {
        return self ? 1 : 0
    }
    
    var string: String {
        return self ? "YES" : "NO"
    }
}
