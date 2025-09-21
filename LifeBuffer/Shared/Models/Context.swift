import Foundation
import SwiftData
import SwiftUI

@Model
final class Context {
    var id: UUID = UUID()
    var serverId: Int32?
    var name: String
    var icon: String // Emoji
    var colorHex: String
    var sortOrder: Int32
    var createdAt: Date
    var updatedAt: Date
    var deletedAt: Date?
    var syncStatusRaw: Int

    @Relationship(deleteRule: .nullify, inverse: \Activity.context)
    var activities: [Activity]?

    @Relationship
    var user: User?

    @Transient
    var syncStatus: SyncStatus {
        get { SyncStatus(rawValue: syncStatusRaw) ?? .pending }
        set { syncStatusRaw = newValue.rawValue }
    }

    @Transient
    var color: Color {
        Color(hex: colorHex) ?? .blue
    }

    @Transient
    var activityCount: Int {
        activities?.filter { $0.deletedAt == nil }.count ?? 0
    }

    init(name: String, icon: String, colorHex: String) {
        self.name = name
        self.icon = icon
        self.colorHex = colorHex
        self.sortOrder = 0
        self.createdAt = Date()
        self.updatedAt = Date()
        self.syncStatusRaw = SyncStatus.pending.rawValue
    }
}

extension Color {
    init?(hex: String) {
        let r, g, b: Double
        var hexColor = hex

        if hexColor.hasPrefix("#") {
            hexColor = String(hexColor.dropFirst())
        }

        guard hexColor.count == 6 else { return nil }

        let scanner = Scanner(string: hexColor)
        var hexNumber: UInt64 = 0

        if scanner.scanHexInt64(&hexNumber) {
            r = Double((hexNumber & 0xff0000) >> 16) / 255
            g = Double((hexNumber & 0x00ff00) >> 8) / 255
            b = Double(hexNumber & 0x0000ff) / 255

            self.init(red: r, green: g, blue: b)
        } else {
            return nil
        }
    }

    func toHex() -> String {
        let components = UIColor(self).cgColor.components ?? [0, 0, 0]
        let r = Int(components[0] * 255)
        let g = Int(components[1] * 255)
        let b = Int(components[2] * 255)
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}