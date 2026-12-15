import SwiftUI
import Foundation

struct DuoStory: Identifiable {
    let id: Int
    let category, date, title, summary, body, asset, actionTitle: String
    static let items = [
        DuoStory(id: 0,
            category: "Klinik",
            date: "15 Des 2026",
            title: "Kunjungan pertama di Senyum Sehat",
            summary: "Dari memilih cabang hingga mengecek jadwal, semua bisa kamu siapkan di Duo.",
            body: "Mulai dari menu Klinik di Beranda. Pilih Kemang atau Bintaro untuk melihat profil dokter dan jadwal praktik di masing-masing cabang.\n\nKetuk Pilih jadwal, tentukan tanggal dan jam, lalu periksa nama pasien sebelum mengirim permintaan. Untuk kunjungan keluarga, pilih profil yang sesuai terlebih dahulu.\n\nBuka tab Janji untuk melihat status permintaanmu. Jadwal yang masih menunggu perlu dikonfirmasi oleh klinik.",
            asset: "DuoClinic",
            actionTitle: "Lihat klinik & dokter"),
        DuoStory(id: 1,
            category: "Program",
            date: "12 Des 2026",
            title: "Paket perawatan untuk teman perjalanan",
            summary: "Tukar 500 poin dengan satu set sikat dan pasta gigi ukuran perjalanan.",
            body: "Buka Hadiah di Beranda, lalu pilih Bisa ditukar untuk melihat hadiah yang sesuai dengan saldo profil aktif.\n\nPilih paket perawatan dan cek sisa poin sebelum mengonfirmasi. Belum cukup poin? Ketuk ikon hati untuk menyimpannya dulu.",
            asset: "DuoKit",
            actionTitle: "Lihat hadiah"),
        DuoStory(id: 2,
            category: "Klinik",
            date: "9 Des 2026",
            title: "Kenali drg. Maya di cabang Bintaro",
            summary: "Di Duo, kamu bisa melihat jadwal drg. Maya Putri sebelum memilih waktu kunjungan.",
            body: "Cabang Bintaro melayani kunjungan pada hari kerja. Pada jadwal demo, tersedia pilihan waktu pagi dan siang.\n\nBuka profil dokter untuk memilih tanggal. Jam yang sudah terisi akan ditandai agar kamu bisa memilih waktu lain.",
            asset: "MayaPortrait",
            actionTitle: "Lihat profil drg. Maya"),
        DuoStory(id: 3,
            category: "Program",
            date: "5 Des 2026",
            title: "Cara menyimpan hadiah favorit",
            summary: "Simpan pilihanmu agar mudah ditemukan saat poin sudah cukup.",
            body: "Ketuk ikon hati di kartu hadiah. Buka Tersimpan untuk melihat daftar pilihanmu, termasuk Tumbler Duo yang bisa ditukar dengan 1.500 poin.\n\nDaftar ini mengikuti profil aktif. Jika kamu kembali ke profil keluarga lain, hadiah yang tersimpan juga akan berubah.",
            asset: "DuoBottle",
            actionTitle: "Buka katalog hadiah")
    ]
}

struct DuoBanner: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let pale = scheme == .dark ? Color(red: 0.11, green: 0.23, blue: 0.42) : Color(red: 0.88, green: 0.94, blue: 1)
        VStack(alignment: .leading, spacing: 14) {
            Text("Kunjungan pertama\ndi Senyum Sehat").font(.headline)
            HStack { Text("Baca panduan"); Image(systemName: "arrow.right") }.font(.footnote.bold())
        }.padding(18).frame(maxWidth: .infinity, minHeight: 134, alignment: .leading)
            .foregroundStyle(scheme == .dark ? Color.white : Color(red: 0.06, green: 0.19, blue: 0.42))
            .background {
                GeometryReader { proxy in
                    Image("DuoClinic").resizable().scaledToFill()
                        .frame(width: proxy.size.width * 0.66, height: proxy.size.height)
                        .clipped().frame(width: proxy.size.width, alignment: .trailing)
                        .overlay(LinearGradient(stops: [.init(color: pale, location: 0.4), .init(color: pale.opacity(0.83), location: 0.52), .init(color: .clear, location: 0.78)], startPoint: .leading, endPoint: .trailing))
                }
            }.clipShape(.rect(cornerRadius: 24))
    }
}

private struct StoryArt: View {
    let story: DuoStory
    var body: some View {
        Color.blue.opacity(0.1).overlay {
            if story.category == "Program" {
                Image(story.asset).resizable().scaledToFit().padding(10)
            } else {
                Image(story.asset).resizable().scaledToFill()
            }
        }.clipped().accessibilityHidden(true)
    }
}

struct DuoNews: View {
    @Environment(SenyumAccount.self) private var a
    @State private var category = "Semua"
    var body: some View {
        let stories = DuoStory.items.filter { category == "Semua" || $0.category == category }
        SenyumScreen {
            SenyumHeading(title: "Berita")
            VStack(alignment: .leading, spacing: 14) {
                DuoFilters(options: ["Semua", "Klinik", "Program"], choice: $category)
                ForEach(stories) { item in
                    let lead = item.id == stories.first?.id
                    Button { a.show(.article(item.id)) } label: {
                        let layout = lead ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
                        layout {
                            StoryArt(story: item).frame(maxWidth: lead ? .infinity : 94)
                                .frame(height: lead ? 195 : 92).clipShape(.rect(cornerRadius: lead ? 0 : 15))
                            VStack(alignment: .leading, spacing: 6) {
                                Text(item.category + " · " + item.date).font(.caption.bold()).foregroundStyle(.tint)
                                Text(item.title).font(lead ? .title2.bold() : .headline)
                                if lead { Text(item.summary).font(.subheadline).foregroundStyle(.secondary) }
                            }.padding(lead ? 17 : 12).frame(maxWidth: .infinity, alignment: .leading)
                        }.padding(lead ? 0 : 10).background(SenyumStyle.surface)
                            .clipShape(.rect(cornerRadius: lead ? 27 : 22))
                    }.buttonStyle(.plain)
                    if lead { Text("Berita lainnya").font(.title2.bold()).padding(.top, 8) }
                }
            }
        }.onChange(of: a.tab) { _, _ in category = "Semua" }
    }
}

struct DuoArticle: View {
    let item: DuoStory
    @Environment(SenyumAccount.self) private var a
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                StoryArt(story: item).frame(height: 196).clipShape(.rect(cornerRadius: 25))
                Text(item.category + " · " + item.date).font(.footnote.bold()).foregroundStyle(.tint)
                Text(item.title).font(.title.bold())
                Text(item.summary).font(.headline)
                Text(item.body).lineSpacing(4)
                SenyumAction(item.actionTitle) {
                    if item.category == "Program" { a.show(.catalog) }
                    else if item.id == 0 { a.show(.clinics) }
                    else { a.show(.dentist(.bintaro)) }
                }
                Text("Konten contoh · Senyum Sehat").font(.footnote).foregroundStyle(.secondary)
            }.padding(19)
        }.background(SenyumStyle.canvas).navigationTitle("Berita")
    }
}
