import SwiftUI
import Foundation

struct DuoFilters: View {
    let options: [String]
    @Binding var choice: String
    var body: some View {
        HStack(spacing: 5) {
            ForEach(options, id: \.self) { option in
                let active = choice == option
                Button { choice = option } label: {
                    Text(option).font(.footnote.weight(.semibold)).minimumScaleFactor(0.8)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .foregroundStyle(active ? Color.white : Color.primary)
                        .background(active ? Color(red: 0.15, green: 0.37, blue: 0.85) : SenyumStyle.surface, in: Capsule())
                }.buttonStyle(.plain).accessibilityAddTraits(active ? .isSelected : [])
            }
        }
    }
}

struct DuoCatalog: View {
    @Environment(SenyumAccount.self) private var a
    private var rewards: DuoRewards { a.rewards }
    private var visible: [DuoGift] {
        DuoGift.choices.filter { gift in
            switch a.category {
            case "Bisa ditukar": return gift.cost <= rewards.balance && !rewards.claimed.contains(gift.id)
            case "Tersimpan": return rewards.saved.contains(gift.id)
            default: return true
            }
        }
    }
    var body: some View {
        @Bindable var model = a
        SenyumScreen {
            Button { a.show(.points) } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Saldo poin · " + String(a.person.name.split(separator: " ").first ?? "")).font(.subheadline)
                        Text(rewards.balance.duoPoints).font(.largeTitle.bold())
                        Text("Lihat poin saya ›").font(.subheadline)
                    }
                    Spacer()
                    ZStack {
                        Circle().stroke(.white.opacity(0.24), lineWidth: 5)
                        Circle().trim(from: 0, to: CGFloat(rewards.earned) / CGFloat(rewards.goal))
                            .stroke(.white, lineWidth: 5).rotationEffect(.degrees(-90))
                        VStack { Image(systemName: "medal"); Text(rewards.tier).font(.footnote) }
                    }.frame(width: 78, height: 78)
                }.senyumHero()
            }.buttonStyle(.plain)
            HStack {
                Text("Pilihan hadiah").font(.title2.bold())
                Spacer()
                Text("\(visible.count) hadiah").font(.caption).foregroundStyle(.secondary)
            }
            DuoFilters(options: ["Semua", "Bisa ditukar", "Tersimpan"], choice: $model.category)
            SenyumGiftGrid(items: visible)
            if visible.isEmpty {
                ContentUnavailableView(a.category == "Tersimpan" ? "Ketuk ikon hati untuk menyimpan hadiah." :
                                        "Poin belum cukup untuk hadiah lain.", systemImage: "gift")
            }
        }.navigationTitle("Hadiah").toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Riwayat penukaran", systemImage: "clock.arrow.circlepath") { a.show(.claims) }
            }
        }
    }
}

struct SenyumClaims: View {
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        SenyumScreen {
            if a.rewards.claimed.isEmpty {
                SenyumMessage(icon: "gift", title: "Belum ada penukaran",
                              subtitle: "Hadiah yang sudah kamu tukar akan muncul di sini.")
                SenyumAction("Lihat hadiah") { a.back() }
            } else {
                SenyumGiftGrid(items: a.rewards.claimed.map { DuoGift.item($0) })
            }
        }.navigationTitle("Riwayat penukaran")
    }
}

private struct SenyumGiftGrid: View {
    @Environment(SenyumAccount.self) private var a
    private var rewards: DuoRewards { a.rewards }
    let items: [DuoGift]
    var body: some View {
        VStack(spacing: 12) {
            if items.contains(where: { $0.asset != nil }) {
                LazyVGrid(columns: SenyumStyle.pair, spacing: 12) {
                    ForEach(items.filter { $0.asset != nil }) { gift in card(gift) }
                }
            }
            ForEach(items.filter { $0.asset == nil }) { gift in card(gift) }
        }
    }
    private func card(_ gift: DuoGift) -> some View {
        Button { a.show(.product(gift.id)) } label: {
            let layout = gift.asset == nil ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            layout {
                GiftArt(gift: gift).frame(maxWidth: gift.asset == nil ? 126 : .infinity)
                    .frame(height: gift.asset == nil ? 112 : 149)
                VStack(alignment: .leading, spacing: 4) {
                    Text(gift.title).font(.subheadline.bold())
                    Text(rewards.claimed.contains(gift.id) ? "Ditukar" : gift.cost.duoPoints).font(.footnote.bold()).foregroundStyle(.tint)
                }.padding(6).frame(maxWidth: .infinity, alignment: .leading)
            }.padding(8).background(SenyumStyle.surface, in: .rect(cornerRadius: 24))
        }.buttonStyle(.plain)
            .overlay(alignment: .topTrailing) { SaveGift(gift: gift, rewards: rewards).padding(8) }
    }
}

private struct GiftArt: View {
    let gift: DuoGift
    var body: some View {
        RoundedRectangle(cornerRadius: 18).fill(Color.blue.opacity(0.11))
            .overlay {
                if let asset = gift.asset {
                    Image(asset).resizable().scaledToFit().padding(12)
                } else {
                    VStack { Text("duo · Senyum Sehat").font(.caption2); Text("Rp50.000").font(.headline) }.foregroundStyle(.white).padding(10)
                        .background(.blue.gradient, in: .rect(cornerRadius: 12)).rotationEffect(.degrees(-9))
                }
            }.accessibilityHidden(true)
    }
}

private struct SaveGift: View {
    let gift: DuoGift
    let rewards: DuoRewards
    var body: some View {
        let saved = rewards.saved.contains(gift.id)
        Button {
            if saved { rewards.saved.remove(gift.id) } else { rewards.saved.insert(gift.id) }
        } label: {
            Image(systemName: saved ? "heart.fill" : "heart")
                .frame(width: 34, height: 34).background(SenyumStyle.surface, in: Circle())
                .frame(width: 44, height: 44).contentShape(Rectangle())
        }.accessibilityLabel((saved ? "Hapus dari tersimpan, " : "Simpan ") + gift.title)
    }
}

struct SenyumProduct: View {
    @Environment(SenyumAccount.self) private var a
    @State private var index: Int
    init(id: Int) {
        _index = State(initialValue: DuoGift.choices.firstIndex { $0.id == id } ?? 0)
    }
    var body: some View {
        let gift = DuoGift.choices[index]
        let remaining = gift.cost - a.rewards.balance
        SenyumScreen {
            GiftArt(gift: gift).frame(height: 345)
                .overlay(alignment: .topTrailing) { SaveGift(gift: gift, rewards: a.rewards).padding(12) }
                .overlay {
                    HStack {
                        Button("Hadiah sebelumnya", systemImage: "chevron.left") {
                            index = (index + DuoGift.choices.count - 1) % DuoGift.choices.count
                        }.frame(width: 44, height: 44)
                        Spacer()
                        Button("Hadiah berikutnya", systemImage: "chevron.right") {
                            index = (index + 1) % DuoGift.choices.count
                        }.frame(width: 44, height: 44)
                    }.labelStyle(.iconOnly).font(.title3)
                }
            Text(gift.fullName).font(.title.bold())
            Text(gift.cost.duoPoints).font(.title2).foregroundStyle(.tint)
            Text(gift.description).foregroundStyle(.secondary)
            LabeledContent("Saldo kamu", value: a.rewards.balance.duoPoints).padding(.vertical)
            if a.rewards.claimed.contains(gift.id) {
                SenyumAction("Lihat riwayat penukaran") { a.show(.claims) }
            } else if remaining > 0 {
                Text("Butuh " + remaining.duoPoints + " lagi.")
                SenyumAction("Lihat poin saya") { a.show(.points) }
            } else {
                SenyumAction("Tukar hadiah") { a.show(.confirm(gift.id)) }
            }
            Text("Simulasi penukaran di Senyum Sehat.").font(.footnote).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        }.navigationTitle("Detail hadiah")
    }
}

struct SenyumExchange: View {
    @Environment(SenyumAccount.self) private var a
    let gift: DuoGift
    let complete: Bool
    var body: some View {
        SenyumScreen {
            if complete {
                SenyumMessage(icon: "checkmark.circle", title: "Hadiah berhasil ditukar",
                              subtitle: gift.fullName + " sudah tercatat dalam riwayat demo. Tidak ada transaksi nyata.")
                VStack(spacing: 14) {
                    LabeledContent("Poin terpakai", value: gift.cost.duoPoints)
                    LabeledContent("Sisa poin", value: a.rewards.balance.duoPoints)
                }.senyumCard()
                SenyumAction("Kembali ke hadiah") { a.back() }
            } else {
                GiftArt(gift: gift).frame(height: 186)
                Text(gift.fullName).font(.title.bold())
                Text("Poin akan dipotong dari saldo demo " + a.person.name + ".")
                VStack(spacing: 14) {
                    LabeledContent("Saldo awal", value: a.rewards.balance.duoPoints)
                    LabeledContent("Poin ditukar", value: "−" + gift.cost.duoPoints)
                    LabeledContent("Sisa poin", value: (a.rewards.balance - gift.cost).duoPoints)
                }.senyumCard()
                SenyumAction("Konfirmasi · " + gift.cost.duoPoints) { a.redeem(gift) }
                    .disabled(a.rewards.claimed.contains(gift.id) || a.rewards.balance < gift.cost)
                Button("Batal") { a.back() }.frame(maxWidth: .infinity, minHeight: 44)
            }
        }.navigationTitle(complete ? "Penukaran" : "Konfirmasi penukaran")
    }
}

struct SenyumPoints: View {
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        let wallet = a.rewards
        SenyumScreen {
            VStack(alignment: .leading, spacing: 14) {
                HStack { Text("Senyum Sehat"); Spacer(); Label(wallet.tier, systemImage: "medal") }
                Text(wallet.balance.duoPoints).font(.largeTitle.bold())
                ProgressView(value: Double(wallet.earned), total: Double(wallet.goal)).tint(.white)
                Text((wallet.goal - wallet.earned).duoPoints + " lagi menuju " + wallet.next).font(.footnote)
            }.senyumHero()
            Button { a.show(.catalog) } label: {
                HStack(spacing: 14) {
                    GiftArt(gift: DuoGift.item(0)).frame(width: 86, height: 86)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Pilihan hadiah").font(.headline)
                        Text("Mulai 500 poin").font(.footnote)
                    }
                    Spacer()
                    Image(systemName: "arrow.right").foregroundStyle(.tint)
                }.senyumCard(12)
            }.buttonStyle(.plain)
            Text("Aktivitas poin").font(.title2.bold())
            if a.hasHistory {
                VStack(spacing: 14) {
                    ForEach(wallet.claimed.reversed(), id: \.self) { id in
                        let gift = DuoGift.item(id)
                        LabeledContent(gift.title, value: "−" + gift.cost.duoPoints)
                    }
                    LabeledContent("20 November 2026", value: wallet.earned == 350 ? "+50" : "+150")
                }.senyumCard()
            } else {
                ContentUnavailableView("Belum ada aktivitas poin.", systemImage: "medal")
            }
        }.navigationTitle("Poin saya")
    }
}
