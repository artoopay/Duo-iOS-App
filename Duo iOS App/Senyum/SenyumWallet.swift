import SwiftUI
import Foundation
import Observation

@Observable final class DuoRewards {
    let earned: Int
    private(set) var balance: Int
    var tier: String { earned == 0 ? "Dasar" : earned < 1000 ? "Silver" : "Gold" }
    var goal: Int { earned == 0 ? 500 : earned < 1000 ? 1000 : 2000 }
    var next: String { earned == 0 ? "Silver" : earned < 1000 ? "Gold" : "Platinum" }
    var saved: Set<Int> = []
    private(set) var claimed: [Int] = []
    init(points: Int = 0) { earned = points; balance = points }
    func redeem(_ gift: DuoGift) -> Bool {
        guard balance >= gift.cost, !claimed.contains(gift.id) else { return false }
        claimed.append(gift.id)
        balance -= gift.cost
        return true
    }
}

struct DuoGift: Identifiable {
    let id: Int
    let title: String
    let cost: Int
    let asset: String?
    let description: String
    var fullName: String { id == 0 ? "Paket perawatan gigi" : title }
    static func item(_ id: Int) -> DuoGift { choices.first { $0.id == id } ?? choices[0] }
    static let choices = [
        DuoGift(id: 0, title: "Paket perawatan", cost: 500, asset: "DuoKit", description: "Sikat dan pasta gigi ukuran perjalanan."),
        DuoGift(id: 2, title: "Tumbler Duo", cost: 1500, asset: "DuoBottle", description: "Tumbler Senyum Sehat."),
        DuoGift(id: 1, title: "Voucher klinik", cost: 1000, asset: nil, description: "Potongan Rp50.000 untuk kunjungan berikutnya.")
    ]
}

extension Int {
    var duoPoints: String { formatted(.number.locale(Locale(identifier: "id_ID"))) + " poin" }
}
