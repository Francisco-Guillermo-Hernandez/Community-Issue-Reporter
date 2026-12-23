//
//  MapExplorerService.swift
//  Community Issue Reporter
//
//  Created by Francisco Hernandez on 29/5/26.
//

import Foundation
import SwiftMsgpack

struct MapExplorerService {
    
    private let client: ServiceClient
    /// The spots are the only response of the map that comes as JSON
    private let spotsClient: ServiceClient
    init(
        client: ServiceClient =  ServiceClient(decoderType: .messagePack(MsgPackDecoder())),
        spotsClient: ServiceClient = ServiceClient()
    ) {
        self.client = client
        self.spotsClient = spotsClient
    }
    
    func reports(q: MapExplorerQueryParams, h: [HTTPHeader]) async throws -> MapExplorerReports {
        return try await client.get(path: "map-explorer/reports", query: q, headers: h, withOAuth: false)
    }
    
    func report(_ id: String, h: [HTTPHeader]) async throws -> MapExplorerReport {
        return try await client.get(path: "map-explorer/reports/\(id)", headers: h, withOAuth: false)
    }
    
    /// Places with reports around a point, without their details
    func spots(q: SpotsQueryParams) async throws -> [ReportSpot] {
        return try await spotsClient.get(path: "map-explorer/spots", query: q, withOAuth: false)
    }
}
