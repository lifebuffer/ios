import Foundation
import SwiftData

@Model
final class User {
    var id: UUID = UUID()
    var name: String
    var email: String
    var createdAt: Date
    var updatedAt: Date

    @Relationship(deleteRule: .cascade, inverse: \Activity.user)
    var activities: [Activity]?

    @Relationship(deleteRule: .cascade, inverse: \Context.user)
    var contexts: [Context]?

    @Relationship(deleteRule: .cascade, inverse: \Day.user)
    var days: [Day]?

    init(name: String, email: String) {
        self.name = name
        self.email = email
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}