import Foundation

@main
struct SenyumChecks {
    @MainActor static func main() {
        let session = SenyumSession()
        session.enter("missing@example.com", registration: nil, preference: .kemang)
        precondition(session.active == nil)
        session.enter(SenyumSession.demo, registration: nil, preference: .kemang)
        guard let account = session.active else { fatalError("Demo login failed") }
        let store = account.store
        precondition(account.person.name == "Dewi Kartika" && account.rewards.balance == 1250)
        precondition(store.upcoming.count == 1 && store.upcoming.first?.slot.day == 17)
        precondition(account.unread)
        account.show(.notices)
        precondition(!account.unread)
        account.go(2)
        account.show(.article(1))
        account.show(.catalog)
        account.show(.points)
        account.show(.catalog)
        precondition(account.paths[2] == [.article(1), .catalog])
        account.rewards.saved.insert(2)
        account.redeem(DuoGift.item(2))
        precondition(account.rewards.balance == 1250)
        account.redeem(DuoGift.item(0))
        account.redeem(DuoGift.item(0))
        precondition(account.rewards.balance == 750 && account.rewards.claimed == [0])
        precondition(account.rewards.earned == 1250)
        precondition(account.paths[2] == [.article(1), .catalog, .redeemed(0)])
        account.select(store.profiles[1])
        precondition(account.rewards.balance == 350 && account.rewards.saved.isEmpty && account.unread)
        precondition(store.upcoming.first?.slot.hour == "10.30")
        account.select(store.profiles[0])
        precondition(account.rewards.balance == 750 && account.rewards.saved == [2])
        precondition(account.slots(.kemang, 19).isEmpty)
        precondition(account.slots(.kemang, 16).map(\.hour) == ["11.30", "15.00"])
        let taken = account.slots(.bintaro, 18)[1]
        precondition(store.occupied(taken))
        precondition(!store.submit(id: UUID(), slot: taken, note: ""))
        account.show(.dentist(.bintaro))
        account.begin(.bintaro, day: 21)
        account.closeBooking()
        precondition(account.paths[0] == [.dentist(.bintaro)])
        for slot in account.slots(.kemang, 16) {
            account.begin()
            account.draft.slot = slot
            account.draft.note = String(repeating: "x", count: 260)
            account.submit()
            precondition(account.tab == 1 && account.unread)
            precondition(store.notes[account.draft.id]?.count == 240)
        }
        precondition(store.upcoming.count == 3)
        account.begin()
        precondition(account.paths[1].last == .limit)
        let record = store.upcoming[0]
        store.change(record.id, .cancelled)
        precondition(store.upcoming.count == 2 && !store.occupied(record.slot))
        precondition(account.cancelled.count == 1)
        session.logout()
        session.enter("new@example.com", registration: "Nadia Putri", preference: .bintaro)
        guard let fresh = session.active else { fatalError("Registration failed") }
        precondition(fresh.clinics.first == .bintaro && fresh.rewards.balance == 0)
        precondition(fresh.store.own.isEmpty && !fresh.hasHistory && !fresh.unread)
        fresh.begin()
        fresh.draft.slot = fresh.slots(.bintaro, 16).first
        fresh.submit()
        session.logout()
        session.enter("new@example.com", registration: nil, preference: .kemang)
        precondition(session.active?.store.upcoming.count == 1)
        session.logout()
        session.enter(SenyumSession.demo, registration: nil, preference: .kemang)
        precondition(session.active?.store.upcoming.count == 2)
        print("Senyum session, reservations and rewards checks passed")
    }
}
