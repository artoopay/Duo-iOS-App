import SwiftUI
import Foundation
import UIKit

enum SenyumStyle {
    static let blue = Color(red: 0.153, green: 0.373, blue: 0.855)
    static let accent = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.64, green: 0.78, blue: 1, alpha: 1)
            : UIColor(red: 0.14, green: 0.35, blue: 0.80, alpha: 1)
    })
    static let canvas = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.063, green: 0.082, blue: 0.125, alpha: 1)
            : UIColor(red: 0.95, green: 0.96, blue: 0.98, alpha: 1)
    })
    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor(red: 0.118, green: 0.149, blue: 0.208, alpha: 1) : .white
    })
    static let gradient = LinearGradient(colors: [Color(red: 0.12, green: 0.32, blue: 0.73), blue,
        Color(red: 0.19, green: 0.54, blue: 0.87)], startPoint: .topLeading, endPoint: .bottomTrailing)
    static let pair = [GridItem(.flexible(), spacing: 12), GridItem(.flexible())]
}

extension View {
    func senyumCard(_ padding: CGFloat = 16) -> some View {
        self.padding(padding).frame(maxWidth: .infinity, alignment: .leading)
            .background(SenyumStyle.surface, in: .rect(cornerRadius: 24))
    }

    func senyumHero() -> some View {
        self.padding(21).frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(.white).background(SenyumStyle.gradient, in: .rect(cornerRadius: 28))
    }
}

struct SenyumScreen<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18, content: content)
                .padding(.horizontal, 19).padding(.top, 10).padding(.bottom, 24)
        }.background(SenyumStyle.canvas).scrollDismissesKeyboard(.interactively)
    }
}

struct SenyumAction: View {
    let title: String
    let action: () -> Void
    @Environment(\.isEnabled) private var enabled
    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }
    var body: some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 54)
                .foregroundStyle(.white).background(SenyumStyle.blue, in: Capsule())
        }.buttonStyle(.plain).opacity(enabled ? 1 : 0.45)
    }
}

struct SenyumCircle: View {
    let symbol: String
    let title: String
    let action: () -> Void
    var body: some View {
        Group {
            if #available(iOS 26.0, *) {
                Button(action: action) { icon }.buttonStyle(.glass).buttonBorderShape(.circle)
            } else {
                Button(action: action) { icon.frame(width: 44, height: 44).background(.regularMaterial, in: Circle()) }
                    .buttonStyle(.plain)
            }
        }.accessibilityLabel(title)
    }
    private var icon: some View {
        Image(systemName: symbol).font(.title3).foregroundStyle(.primary).frame(width: 24, height: 30)
    }
}

struct SenyumAvatar: View {
    @Environment(SenyumAccount.self) private var a
    var size: CGFloat = 48
    var body: some View {
        Button { a.show(.family) } label: {
            Text(a.person.initials).font(size > 60 ? .title.bold() : .headline)
                .frame(width: size, height: size)
                .foregroundStyle(SenyumStyle.accent).background(SenyumStyle.blue.opacity(0.14), in: Circle())
                .overlay(Circle().stroke(.white.opacity(0.7), lineWidth: 2))
        }.buttonStyle(.plain).accessibilityLabel("Pilih profil, " + a.person.name)
    }
}

struct SenyumHeading: View {
    let title: String
    var body: some View {
        HStack {
            Text(title).font(.largeTitle.bold())
            Spacer()
            SenyumAvatar()
        }
    }
}

struct SenyumTabs: View {
    @Environment(SenyumAccount.self) private var a
    let logout: () -> Void
    var body: some View {
        // The system owns the tab bar material, safe areas, accessibility and selection animations.
        TabView(selection: Binding(get: { a.tab }, set: { a.go($0) })) {
            Tab("Beranda", systemImage: "house", value: 0) { root(0) { SenyumHome() } }
            Tab("Janji", systemImage: "calendar", value: 1) { root(1) { SenyumAgenda() } }
            Tab("Berita", systemImage: "newspaper", value: 2) { root(2) { DuoNews() } }
            Tab("Riwayat", systemImage: "clock.arrow.circlepath", value: 3) { root(3) { SenyumHistory() } }
            Tab("Akun", systemImage: "person.crop.circle", value: 4) { root(4) { SenyumProfile(logout: logout) } }
        }
    }

    private func root<Content: View>(_ index: Int, @ViewBuilder content: () -> Content) -> some View {
        NavigationStack(path: Binding(get: { a.paths[index] }, set: { a.paths[index] = $0 })) {
            content()
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: SenyumPage.self) { page in
                    destination(page)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar(.visible, for: .navigationBar)
                        .toolbar(page.focused ? .hidden : .visible, for: .tabBar)
                }
        }
    }

    @ViewBuilder private func destination(_ page: SenyumPage) -> some View {
        switch page {
        case .family: SenyumFamily()
        case .notices: SenyumNotices()
        case .help: SenyumHelp()
        case .clinics: SenyumDirectory()
        case .dentist(let clinic): SenyumDentist(clinic: clinic)
        case .article(let index): DuoArticle(item: DuoStory.items[index])
        case .points: SenyumPoints()
        case .catalog: DuoCatalog()
        case .claims: SenyumClaims()
        case .product(let id): SenyumProduct(id: id)
        case .confirm(let id): SenyumExchange(gift: DuoGift.item(id), complete: false)
        case .redeemed(let id): SenyumExchange(gift: DuoGift.item(id), complete: true)
        case .visit: SenyumPastDetail()
        case .bill: SenyumBill()
        case .appointment(let id), .cancel(let id), .sent(let id):
            if let record = a.store.own.first(where: { $0.id == id }) {
                SenyumReservation(record: record, page: page)
            } else {
                ContentUnavailableView("Janji tidak ditemukan", systemImage: "calendar")
            }
        case .choose: SenyumBooking(step: 1)
        case .schedule: SenyumBooking(step: 2)
        case .review: SenyumBooking(step: 3)
        case .limit:
            SenyumScreen {
                ContentUnavailableView("Kamu sudah memiliki tiga janji mendatang.", systemImage: "calendar")
                SenyumAction("Lihat janji") { a.go(1) }
            }.navigationTitle("Batas janji tercapai")
        }
    }
}

#Preview("Senyum · Beranda") {
    SenyumTabs(logout: {}).environment(SenyumAccount()).tint(SenyumStyle.accent)
}
