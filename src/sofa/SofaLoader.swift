//
//  SofaLoader.swift
//  update-cli
//
//  Loads data from the MacAdmins SOFA feed, handling caching and returning a Sofa object
//
//  - Author:    AMJones <am@jonesiscoding.com>
//  - Copyright: Copyright © 2026-10 AMJones, All rights reserved.
//  - License:   Apache 2.0 + NOTICE (https://github.com/jonesiscoding/udpate-cli/blob/main/LICENSE)
//

import Foundation

class SofaLoader {
    // Define a explicit cache configuration (Memory: 10MB, Disk: 50MB)
    private let cache = URLCache(
        memoryCapacity: 10 * 1024 * 1024,
        diskCapacity: 50 * 1024 * 1024,
        diskPath: "sofa_loader_cache"
    )
    
    private lazy var session: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = cache
        configuration.requestCachePolicy = .useProtocolCachePolicy
        return URLSession(configuration: configuration)
    }()

    func loadSofa(from url: URL) async throws -> Sofa {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.cachePolicy = .reloadIgnoringLocalCacheData
        
        // Manually read from cache to inject the ETag header
        if let cachedResponse = cache.cachedResponse(for: request),
           let httpResponse = cachedResponse.response as? HTTPURLResponse,
           let eTag = httpResponse.value(forHTTPHeaderField: "ETag") {
            request.setValue(eTag, forHTTPHeaderField: "If-None-Match")
        }
        
        let (data, response) = try await session.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NSError(domain: "Invalid Response Type", code: 0)
        }
        
        // Handle 304 Not Modified (Server says data hasn't changed)
        if httpResponse.statusCode == 304 {
            if let cachedResponse = cache.cachedResponse(for: request) {
                
                return try JSONDecoder().decode(Sofa.self, from: cachedResponse.data)
            } else {
                throw NSError(domain: "Cache Miss on 304", code: 304)
            }
        }
        
        // Handle 200 OK (New data received)
        guard httpResponse.statusCode == 200 else {
            throw NSError(domain: "HTTP Error", code: httpResponse.statusCode)
        }
        
        // Explicitly store the successful 200 response into our custom store
        let cachedObject = CachedURLResponse(response: httpResponse, data: data)
        cache.storeCachedResponse(cachedObject, for: request)
        
        return try JSONDecoder().decode(Sofa.self, from: data)
    }
}
