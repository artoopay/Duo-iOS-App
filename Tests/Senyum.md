# Senyum review

Open the existing Duo iOS App project with Xcode 27 or newer to read its project.xcproj format. The target still supports iOS 18. Use an iPhone simulator running iOS 26 or newer to see SwiftUI's system Liquid Glass tab bar. The five tabs use TabView without a custom floating overlay.

Run the following from the repository root on a Mac with Xcode selected. It runs the Swift model checks, type-checks the iOS source against the simulator SDK, then builds the project for a generic simulator without signing.

~~~sh
bash Tests/check-senyum.sh
~~~

## Review paths

- Use the prefilled dewi@example.com, Lanjutkan, Gunakan kode demo, then Masuk. Check that a refreshed code invalidates the previous one. Check registration with a new example.com address and Bintaro as the preferred clinic. It should have no history, points, appointments or family records.
- Beranda shows the appointment ticket and week, Layanan, the first-visit banner and Dokter kami. Open an available day, select a time, enter a note, review and submit. Check Janji and Notifikasi, and cancel the request. Confirm that a cancelled slot reopens. The demo clock is 15 December 2026, Jakarta time.
- Verify the doctor search and both clinic cards, the banner shortcut, all three news filters and links from articles to clinics, a doctor and the rewards catalog.
- In Hadiah, save the tumbler. Check Tersimpan and Bisa ditukar. Redeem the travel kit once. Dewi should have 750 points, with the original tier progress, a single claim and a debit in Poin saya. Switch to Raka and verify 350 points and separate favorites.
- In Riwayat check both the visit and invoice paths. Check the family picker, opening hours and notifications from Akun. Sign out and back in before restarting the app to check account isolation.
- Repeat on a small iPhone, in Dark Mode and at larger text sizes. The HTML inspector, simulated status bar, reset and appearance switches are preview controls. Use Xcode, restart the process and change system appearance for those functions.

The default route uses local fixtures and in-memory demo authentication. The mock medical history and balances are examples. No email, booking or redemption is sent to a service. The previous CRM scenario gallery remains available with the Debug launch argument -DuoScenarios.
