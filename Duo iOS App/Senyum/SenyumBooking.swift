import SwiftUI
import Foundation

struct SenyumAgenda: View {
    @Environment(SenyumAccount.self) private var a
    private var visible: [PortalReservation] {
        (a.past ? a.cancelled : a.store.upcoming).filter { a.calendarDay == nil || $0.slot.day == a.calendarDay }
    }
    var body: some View {
        SenyumScreen {
            HStack {
                Text("Janji").font(.largeTitle.bold())
                Spacer()
                SenyumCircle(symbol: "plus", title: "Buat janji") { a.begin() }
                SenyumAvatar()
            }
            Picker("Janji", selection: Binding(get: { a.past }, set: { a.past = $0; a.calendarDay = nil })) {
                Text("Mendatang").tag(false)
                Text("Sebelumnya").tag(true)
            }.pickerStyle(.segmented)
            if !a.past { calendar }
            HStack {
                Text(a.calendarDay.map { "\($0) Desember" } ?? (a.past ? "Janji sebelumnya" : "Agenda kamu"))
                    .font(.title2.bold())
                Spacer()
                Text("\(visible.count + (a.past && a.hasHistory ? 1 : 0)) janji").font(.footnote).foregroundStyle(.secondary)
            }
            ForEach(visible) { record in
                Button { a.show(.appointment(record.id)) } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Text(record.slot.hour).font(.headline.monospacedDigit()).foregroundStyle(.tint).padding(.top, 16)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(record.slot.location.dentist).font(.headline)
                            Text(record.slot.dayLabel + " · " + record.slot.location.name).font(.footnote).foregroundStyle(.secondary)
                            SenyumStatus(record: record)
                        }.senyumCard()
                    }
                }.buttonStyle(.plain)
            }
            if a.past && a.hasHistory { SenyumPastRow() }
            else if visible.isEmpty {
                ContentUnavailableView(a.calendarDay == nil ? "Belum ada janji." : "Belum ada janji pada tanggal ini.",
                                       systemImage: "calendar")
            }
            if !a.past {
                SenyumAction("Buat janji" + (a.calendarDay.map { " · \($0) Desember" } ?? "")) { a.begin(day: a.calendarDay) }
            }
        }
    }
    private var calendar: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Desember 2026").font(.headline)
                Spacer()
                Button("Semua janji") { a.calendarDay = nil }.font(.footnote.bold())
            }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 2), count: 7), spacing: 3) {
                ForEach(["Sen","Sel","Rab","Kam","Jum","Sab","Min"], id: \.self) { day in
                    Text(day).font(.caption).foregroundStyle(.secondary)
                }
                Color.clear.frame(height: 1)
                ForEach(1..<32, id: \.self) { day in dayButton(day) }
            }
        }.senyumCard(13)
    }

    private func dayButton(_ day: Int) -> some View {
        let selected = day == a.calendarDay
        let hasVisit = a.store.upcoming.contains { $0.slot.day == day }
        let available = SenyumAccount.dates.contains(day)
        return Button {
            a.calendarDay = selected ? nil : day
        } label: {
            Text(String(day)).font(.subheadline.weight(.medium))
                .frame(maxWidth: .infinity, minHeight: 37)
                .foregroundStyle(selected ? Color.white : Color.primary)
                .background(selected ? SenyumStyle.blue : Color.clear, in: Circle())
                .overlay(alignment: .bottom) {
                    if hasVisit { Circle().fill(selected ? Color.white : SenyumStyle.accent).frame(width: 5, height: 5).padding(.bottom, 3) }
                }.contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(!available).opacity(available ? 1 : 0.3)
            .accessibilityLabel("\(day) Desember" + (hasVisit ? ", ada janji" : ""))
    }
}

struct SenyumBooking: View {
    @Environment(SenyumAccount.self) private var a
    let step: Int
    var body: some View {
        SenyumScreen {
            HStack(spacing: 6) {
                ForEach(1...3, id: \.self) { i in
                    Capsule().fill(i <= step ? SenyumStyle.blue : Color.secondary.opacity(0.2)).frame(height: 5)
                }
            }
            Text("Langkah \(step) dari 3 · " + a.person.name).font(.subheadline).foregroundStyle(.secondary)
            Text(["Pilih klinik & dokter","Pilih jadwal","Tinjau janji"][step - 1]).font(.title.bold())
            if step == 1 {
                SenyumDoctorGrid(selecting: true)
                VStack(alignment: .leading, spacing: 8) {
                    Text("Senyum Sehat · " + a.draft.clinic.name).font(.headline)
                    Text("Senin–Jumat, 09.00–17.00 WIB").font(.subheadline)
                }.senyumCard()
                SenyumAction("Pilih jadwal") { a.show(.schedule) }
            } else if step == 2 {
                schedule
            } else if let slot = a.draft.slot {
                SenyumSummary(slot: slot, note: a.draft.note)
                Text("Simulasi saja. Tidak ada permintaan yang dikirim ke klinik.").font(.footnote).foregroundStyle(.secondary)
                if a.submitError { Text("Jadwal tidak tersedia. Kembali dan pilih waktu lain.").foregroundStyle(.red) }
                SenyumAction("Kirim permintaan") { a.submit() }.disabled(a.store.records.contains { $0.id == a.draft.id })
            }
        }.navigationTitle("Buat janji")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Tutup", systemImage: "xmark") { a.closeBooking() }
                }
            }
    }

    @ViewBuilder private var schedule: some View {
        let slots = a.slots(a.draft.clinic, a.draft.day)
        SenyumDoctorRow(clinic: a.draft.clinic).senyumCard()
        Text("Desember 2026").font(.title2.bold())
        HStack(spacing: 6) {
            ForEach(SenyumAccount.dates, id: \.self) { day in
                let chosen = day == a.draft.day
                Button {
                    a.draft.day = day
                    a.draft.slot = nil
                } label: {
                    VStack(spacing: 6) {
                        Text(localDate(SenyumAccount.date(day), "EEE")).font(.caption)
                        Text(String(day)).font(.title3.bold())
                    }.frame(maxWidth: .infinity, minHeight: 74)
                        .foregroundStyle(chosen ? Color.white : Color.primary)
                        .background(chosen ? SenyumStyle.blue : SenyumStyle.surface, in: .rect(cornerRadius: 20))
                }.buttonStyle(.plain)
            }
        }
        Text("Waktu tersedia · WIB").font(.headline)
        HStack {
            ForEach(slots, id: \.self) { slot in
                let selected = slot == a.draft.slot
                let busy = a.store.occupied(slot)
                Button {
                    a.draft.slot = slot
                    a.submitError = false
                } label: {
                    Text(slot.hour).font(.subheadline.bold()).strikethrough(busy)
                        .frame(maxWidth: .infinity, minHeight: 46)
                        .foregroundStyle(selected ? Color.white : Color.primary)
                        .background(selected ? SenyumStyle.blue : SenyumStyle.surface, in: Capsule())
                }.buttonStyle(.plain).disabled(busy).opacity(busy ? 0.35 : 1)
            }
        }
        if slots.allSatisfy({ a.store.occupied($0) }) { Text("Jadwal penuh. Pilih hari lain.") }
        Text("Keluhan (opsional)").font(.subheadline.bold())
        TextField("Tulis keluhan singkat", text: Binding(get: { a.draft.note }, set: { a.draft.note = String($0.prefix(240)) }), axis: .vertical)
            .lineLimit(2...5).senyumCard()
        SenyumAction("Lanjut") { a.show(.review) }.disabled(a.draft.slot == nil)
    }
}

struct SenyumSummary: View {
    @Environment(SenyumAccount.self) private var a
    let slot: PortalSlot
    let note: String
    var record: PortalReservation?
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            SenyumDoctorRow(clinic: slot.location)
            HStack {
                Text(slot.dayLabel)
                Spacer()
                Text(slot.hour + " WIB")
            }.font(.subheadline.bold()).senyumHero()
            LabeledContent("Pasien", value: a.person.name)
            if !note.isEmpty { LabeledContent("Keluhan", value: note) }
            if let record { LabeledContent("Status") { SenyumStatus(record: record) } }
        }.senyumCard()
    }
}

struct SenyumReservation: View {
    @Environment(SenyumAccount.self) private var a
    let record: PortalReservation
    let page: SenyumPage
    private var summary: some View {
        SenyumSummary(slot: record.slot, note: a.store.notes[record.id] ?? "", record: record)
    }
    var body: some View {
        switch page {
        case .cancel:
            SenyumScreen {
                SenyumMessage(icon: "calendar.badge.minus", title: "Batalkan janji?",
                              subtitle: record.slot.dayLabel + " · " + record.slot.hour + " WIB\n" + record.slot.location.dentist)
                SenyumAction("Pertahankan janji") { a.back() }
                Button("Ya, batalkan janji", role: .destructive) {
                    a.store.change(record.id, .cancelled)
                    a.go(1)
                }.frame(maxWidth: .infinity, minHeight: 44)
            }.navigationTitle("Pembatalan")
        case .sent:
            SenyumScreen {
                SenyumMessage(icon: "checkmark.circle", title: "Permintaan dibuat",
                              subtitle: "Menunggu konfirmasi · " + record.slot.dayLabel + " · " + record.slot.hour + " WIB")
                summary
                SenyumAction("Lihat janji") { a.go(1) }
            }.navigationTitle("Janji")
        default:
            SenyumScreen {
                summary
                SenyumAction("Lihat profil dokter") { a.show(.dentist(record.slot.location)) }
                if record.canCancel(at: a.store.now) {
                    Button("Batalkan janji", role: .destructive) { a.show(.cancel(record.id)) }
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
            }.navigationTitle("Detail janji")
        }
    }
}

struct SenyumMessage: View {
    let icon: String
    let title: String
    let subtitle: String
    var body: some View {
        VStack(spacing: 13) {
            Image(systemName: icon).font(.largeTitle).foregroundStyle(.tint)
                .frame(width: 82, height: 82).background(.blue.opacity(0.12), in: Circle())
            Text(title).font(.title2.bold())
            Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
        }.multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.vertical, 22)
    }
}
