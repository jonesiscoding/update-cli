//
//  ReleaseCollection.swift
//  update-cli
//
//  Represents a collection of MacOSRelease objects that describe the latest version available for a specific purpose.
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

struct ReleasesOutput: Codable {
    let next: NextReleases
    let available: Releases
    
    init(available: Releases, current: MacOsRelease) {
        self.available = available
        self.next = NextReleases(releases: available, current: current)
    }
}

struct NextReleases: Codable {
    let major: MacOsRelease
    let minor: MacOsRelease
    let patch: MacOsRelease
    
    enum CodingKeys: String, CodingKey {
        case major
        case minor
        case patch
    }
    
    // Encodes the public state (evaluating the getters)
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        // Encode standard stored properties
        try container.encode(major, forKey: .major)
        try container.encode(minor, forKey: .minor)
        try container.encode(patch, forKey: .patch)
    }
    
    init(releases: Releases, current: MacOsRelease) {
        major = releases.updates
            .filter { $0.productVersion.major > current.productVersion.major }
            .min { $0.productVersion < $1.productVersion } ?? current
        
        // Best Minor
        minor = releases.updates
            .filter { $0.productVersion.major == current.productVersion.major }
            .min { $0.productVersion < $1.productVersion } ?? current
        
        // Best Patch
        patch = releases.updates
            .filter { $0.productVersion.major == current.productVersion.major }
            .filter { $0.productVersion.minor == current.productVersion.minor }
            .filter { $0.productVersion.patch > current.productVersion.patch }
            .min { $0.productVersion < $1.productVersion } ?? current
    }
}

struct Releases: Codable {
    private var _device: MacOsRelease?
    private var _model: MacOsRelease?
    private var _mdm: MacOsRelease?
    private var _org: MacOsRelease?
    private var _latest: MacOsRelease?
    
    var current: MacOsRelease
    var installer: MacOsRelease?
    var enforced: MacOsRelease?
    
    var updates: [MacOsRelease] {
        [self.latest, self.device, self.model, self.mdm, self.org]
    }
    
    init(current: MacOsRelease) {
        self.current = current
    }
    
    enum CodingKeys: String, CodingKey {
        case current
        case installer
        case enforced
        case latest
        case device
        case model
        case mdm
        case org
    }

    // Encodes the public state (evaluating the getters)
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        // Encode standard stored properties
        try container.encode(current, forKey: .current)
        try container.encodeIfPresent(installer, forKey: .installer)
        try container.encodeIfPresent(enforced, forKey: .enforced)
        
        // Encode computed properties via their public getters
        try container.encode(latest, forKey: .latest)
        try container.encode(device, forKey: .device)
        try container.encode(model, forKey: .model)
        try container.encode(mdm, forKey: .mdm)
        try container.encode(org, forKey: .org)
    }

    // Decodes incoming keys directly into the underlying private backing storage
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        // Decode standard stored fields
        self.current = try container.decode(MacOsRelease.self, forKey: .current)
        self.installer = try container.decodeIfPresent(MacOsRelease.self, forKey: .installer)
        self.enforced = try container.decodeIfPresent(MacOsRelease.self, forKey: .enforced)
        
        // Decode directly into private backing stores to respect the fallback chain logic
        self._latest = try container.decodeIfPresent(MacOsRelease.self, forKey: .latest)
        self._device = try container.decodeIfPresent(MacOsRelease.self, forKey: .device)
        self._model = try container.decodeIfPresent(MacOsRelease.self, forKey: .model)
        self._mdm = try container.decodeIfPresent(MacOsRelease.self, forKey: .mdm)
        self._org = try container.decodeIfPresent(MacOsRelease.self, forKey: .org)
    }

    var latest: MacOsRelease {
        get {
            return _latest ?? self.current
        }
        set {
            _latest = newValue
        }
    }
    
    var device: MacOsRelease {
        get {
            return _device ?? self.latest
        }
        set {
            _device = newValue
        }
    }
    
    var model: MacOsRelease {
        get {
            return _model ?? self.device
        }
        set {
            _model = newValue
        }
    }
    
    var mdm: MacOsRelease {
        get {
            return self._mdm ?? self.model
        }
        set {
            self._mdm = newValue
        }
    }
    
    var org: MacOsRelease {
        get {
            return _org ?? self.mdm
        }
        set {
            _org = newValue
        }
    }
}
