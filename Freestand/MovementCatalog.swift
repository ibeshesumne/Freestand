//
//  MovementCatalog.swift
//  Freestand
//

import Foundation

struct Movement: Codable, Hashable, Identifiable {
    /// Catalog can repeat the same display name under different muscle groups; SwiftUI needs a stable unique id per row.
    var id: String { "\(name)|\(muscleGroup)|\(image)" }
    var name: String
    var description: String
    var image: String
    var muscleGroup: String
    var bodyPart: String
    var type: String
}

struct MovementResponse: Codable {
    var movements: [Movement] = []
}

enum MovementCatalog {
    static func loadMovements(bundle: Bundle = .main) -> [Movement] {
        guard let url = bundle.url(forResource: "movements", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let r = try? JSONDecoder().decode(MovementResponse.self, from: data)
        else { return [] }
        return r.movements
    }
}
