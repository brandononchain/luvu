import Foundation
@preconcurrency import MapKit

@MainActor
protocol TravelTimeProviding {
    func travelMinutes(
        from source: MKMapItem,
        to destination: MKMapItem,
        transport: MKDirectionsTransportType
    ) async throws -> Int
}

@MainActor
final class MapKitTravelTimeProvider: TravelTimeProviding {
    func travelMinutes(
        from source: MKMapItem,
        to destination: MKMapItem,
        transport: MKDirectionsTransportType = .automobile
    ) async throws -> Int {
        let request = MKDirections.Request()
        request.source = source
        request.destination = destination
        request.transportType = transport

        let response = try await MKDirections(
            request: request
        ).calculate()

        guard let route = response.routes.min(
            by: {
                $0.expectedTravelTime
                    < $1.expectedTravelTime
            }
        ) else {
            throw TravelError.noRoute
        }

        return Int(
            ceil(route.expectedTravelTime / 60)
        )
    }

    enum TravelError: LocalizedError {
        case noRoute

        var errorDescription: String? {
            "No travel route was available."
        }
    }
}
