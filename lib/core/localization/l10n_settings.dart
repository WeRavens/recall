part of 'app_localizations.dart';

const Map<String, Map<String, String>> _settingsStrings = {
  'id': {
    // Settings Screen
    'sp_algo_sm2_selected': 'Algoritma SM-2 dipilih',
    'sp_algo_fsrs_selected': 'Algoritma FSRS dipilih',
    'sp_reminder_active_at': 'Aktif setiap hari pukul {time}',
    'sp_notif_perm_required': 'Izin notifikasi diperlukan untuk pengingat.',
    'sp_reminder_scheduled': 'Pengingat belajar dijadwalkan pukul {time}',
    'sp_reminder_disabled': 'Pengingat belajar dinonaktifkan',
    'sp_reminder_time_label': 'Jam pengingat: {time}',
    'sp_test_notif_btn': 'Uji Coba Notifikasi Sekarang',
    'sp_notif_denied_settings':
        'Izin notifikasi ditolak. Aktifkan izin di Pengaturan Android.',
    'sp_test_notif_sent':
        'Notifikasi uji coba terkirim! Periksa panel notifikasi HP Anda.',
    'sp_test_notif_failed': 'Gagal mengirim notifikasi: {err}',
    'sp_reminder_time_updated': 'Pengingat dijadwalkan pukul {time}',
    'sp_locale_detected':
        'Bahasa & negara disesuaikan: {flag} {name} ({country})',
    'sp_language_changed': 'Bahasa diubah ke {lang}',
    'sp_ai_quota_added': '+{n} Kuota AI berhasil ditambahkan!',
    'sp_export_all_sub':
        'Simpan semua deck ke berkas .recall, .colpkg, atau .apkg',
    'sp_import_backup_sub': 'Gabungkan deck, kartu, tag, dan riwayat review',
    'sp_delete_all_sub':
        'Hapus kartu, deck, tag, dan riwayat review. Pengaturan tetap tersimpan.',
    'sp_delete_account_sub':
        'Hapus akun login beserta data profil cloud secara permanen.',
    'sp_privacy_sub': 'Pelajari cara kami menjaga data Anda',
    'sp_privacy_body':
        'Recall menyimpan deck, kartu, dan riwayat belajar di perangkat Anda. Cadangan hanya dibagikan ketika Anda memilih Ekspor. Jika penilaian AI diaktifkan melalui proxy yang Anda konfigurasi, pertanyaan, jawaban acuan, dan jawaban yang Anda ketik dikirim ke proxy tersebut untuk dinilai. Jangan masukkan data sensitif. Recall tidak menjual data belajar Anda.',
    'sp_terms_sub': 'Baca syarat dan ketentuan kami',
    'sp_terms_body':
        'Recall adalah alat bantu belajar. Hasil penilaian AI bersifat saran dan pengguna tetap menentukan rating review. Anda bertanggung jawab atas materi yang diimpor, dibagikan, atau dikirim ke layanan pihak ketiga. Selalu simpan cadangan data sebelum mengganti perangkat atau menghapus aplikasi.',
    'sp_contact_sub': 'Kirim feedback atau laporan bug',
    'sp_contact_dialog_title': 'Kirim Masukan',
    'sp_contact_body':
        'Untuk laporan bug atau masukan kepada WeRavens, hubungi dev.weravens@gmail.com dan sertakan versi aplikasi, perangkat, serta tangkapan layar bila perlu.',
    'sp_fb_title': 'Hubungi WeRavens / Feedback',
    'sp_fb_subtitle':
        'Laporkan bug, saran fitur, atau kendala akun langsung ke tim WeRavens.',
    'sp_fb_cat_label': 'Kategori',
    'sp_fb_cat_bug': 'Laporan Bug',
    'sp_fb_cat_feature': 'Saran Fitur',
    'sp_fb_cat_billing': 'Recall Pro & Pembelian',
    'sp_fb_cat_other': 'Lainnya',
    'sp_fb_msg_label': 'Pesan / Detail Masukan',
    'sp_fb_msg_hint': 'Jelaskan kendala, langkah kejadian, atau saranmu...',
    'sp_fb_msg_short': 'Tuliskan pesan minimal 10 karakter.',
    'sp_fb_email_label': 'Email Balasan (Opsional)',
    'sp_fb_email_hint': 'nama@email.com',
    'sp_fb_attach_btn': 'Lampirkan Screenshot (Opsional)',
    'sp_fb_remove_img': 'Hapus foto',
    'sp_fb_send_btn': 'Kirim Feedback',
    'sp_fb_sending': 'Mengirim...',
    'sp_fb_sent_ok':
        'Terima kasih! Feedback Anda sudah terkirim ke tim WeRavens.',
    'sp_fb_cooldown': 'Tunggu {sec} detik sebelum mengirim feedback lagi.',
    'sp_fb_send_failed':
        'Gagal mengirim feedback ({err}). Coba lagi atau salin email dukungan.',
    'sp_fb_not_configured':
        'Layanan feedback belum aktif di server. Silakan hubungi dev.weravens@gmail.com.',
    'sp_fb_or_email': 'Atau hubungi email dukungan resmi WeRavens:',
    'sp_fb_copy_email': 'Salin Email',
    'sp_fb_email_copied': 'Email dukungan disalin: dev.weravens@gmail.com',
    'sp_export_sheet_title': 'Ekspor Semua Data',
    'sp_export_sheet_sub':
        'Pilih format cadangan atau paket koleksi Anki untuk semua deck Anda.',
    'sp_export_recall_title': 'Cadangan Penuh (.recall)',
    'sp_export_recall_sub':
        'Semua deck, kartu, jadwal belajar & pengaturan Recall',
    'sp_export_colpkg_title': 'Koleksi Anki (.colpkg)',
    'sp_export_colpkg_sub':
        'Seluruh koleksi deck & media kompatibel dengan Anki',
    'sp_export_apkg_title': 'Paket Anki (.apkg)',
    'sp_export_apkg_sub': 'Semua deck & kartu dalam satu paket standar Anki',
    'sp_export_failed': 'Gagal mengekspor cadangan: {err}',
    'sp_sync_pro_only_sub':
        'Khusus pengguna Recall Pro — sinkronkan deck & kartu lintas perangkat',
    'sp_sync_ready_sub': 'Cadangkan & gabungkan deck/kartu lintas perangkat',
    'sp_sync_last_time': 'Terakhir sinkronisasi: {date}',
    'sp_sync_pro_only_snack':
        'Sinkronisasi Cloud hanya tersedia untuk pengguna Recall Pro.',
    'sp_sync_progress': 'Menyinkronkan deck, kartu & riwayat ke Cloud...',
    'sp_sync_done_merged':
        'Sinkronisasi berhasil! {n} kartu dari cloud digabungkan.',
    'sp_sync_done_clean':
        'Sinkronisasi Cloud selesai! Data perangkat sudah aman tersimpan.',
    'sp_sync_failed': 'Gagal sinkronisasi Cloud: {err}',
    'sp_file_unreadable': 'Berkas tidak dapat dibaca.',
    'sp_import_success': '{n} kartu berhasil diimpor.',
    'sp_backup_unreadable': 'Cadangan tidak dapat dibaca.',
    'sp_delete_all_confirm_title': 'Hapus semua deck dan kartu?',
    'sp_delete_all_confirm_body':
        'Semua deck, kartu, tag, sesi belajar, dan riwayat review akan dihapus permanen. Pengaturan aplikasi dan akun Anda tetap tersimpan. Ekspor cadangan terlebih dahulu jika ingin menyimpan data.',
    'sp_delete_all_btn': 'Hapus semua',
    'sp_delete_all_done': 'Semua data belajar telah dihapus.',
    'sp_delete_all_failed': 'Gagal menghapus data belajar: {err}',
    'sp_delete_account_confirm_title': 'Hapus akun permanen?',
    'sp_delete_account_confirm_body':
        'Akun login, status langganan di cloud, serta seluruh deck, kartu, dan riwayat belajar di perangkat ini akan dihapus permanen dan tidak dapat dipulihkan.',
    'sp_delete_account_btn': 'Hapus akun',
    'sp_delete_account_done': 'Akun dan seluruh data berhasil dihapus.',
    'sp_delete_account_reauth':
        'Demi keamanan, silakan keluar (Logout) lalu masuk kembali terlebih dahulu sebelum menghapus akun.',
    'sp_delete_account_failed': 'Gagal menghapus akun: {err}',
    'sp_daily_goal_per_day': '{n} kartu per hari',
    'sp_daily_goal_max_hint':
        'Maksimum {n} kartu, sesuai seluruh kartu yang tersedia.',
    'sp_logout': 'Keluar',
    'sp_logout_confirm_title': 'Keluar dari Akun?',
    'sp_logout_confirm_body':
        'Data lokal Anda tetap tersimpan di perangkat ini.',
    'sp_pro_features_active': 'Fitur Recall Pro Aktif',
    'sp_pro_features_active_sub':
        'Semua keunggulan Pro tanpa batas telah terbuka',

    // Premium Upgrade Dialog
    'sp_pro_unsafe_env':
        'Lingkungan pembelian tidak aman atau terdeteksi aplikasi patcher billing. Transaksi dibatalkan.',
    'sp_pro_verify_failed':
        'Verifikasi struk Google Play gagal atau transaksi tidak valid.',
    'sp_pro_activated': '🎉 Recall Pro berhasil diaktifkan!',
    'sp_pro_purchase_failed': 'Pembelian gagal: {err}',
    'sp_common_error_unknown': 'Terjadi kesalahan',
    'sp_pro_blocked_patcher':
        'Pembelian diblokir: terdeteksi aplikasi modifikasi/patcher billing pada perangkat ini.',
    'sp_pro_billing_unavailable':
        'Layanan Google Play Billing tidak tersedia di perangkat ini.',
    'sp_pro_products_unavailable':
        'Paket langganan Recall Pro Bulanan/Tahunan belum tersedia di Play Store. Gunakan kode lisensi atau coba lagi nanti.',
    'sp_pro_start_failed': 'Gagal memulai pembelian: {err}',
    'sp_pro_restored': 'Lisensi Recall Pro berhasil dipulihkan!',
    'sp_pro_restore_not_found':
        'Tidak ditemukan transaksi Recall Pro sebelumnya.',
    'sp_pro_restore_failed': 'Gagal memulihkan pembelian: {err}',
    'sp_pro_enter_code': 'Masukkan kode lisensi',
    'sp_pro_code_activated':
        '🎉 Kode lisensi valid! Akun Recall Pro Anda telah aktif.',
    'sp_pro_code_invalid': 'Kode tidak valid atau sudah kedaluwarsa',
    'sp_pro_code_verify_failed': 'Gagal memverifikasi kode: {err}',
    'sp_pro_subtitle':
        'Tingkatkan daya ingat dan produktivitas belajar tanpa batasan',
    'sp_pro_code_hint': 'Contoh: RECALLPRO2026',
    'sp_pro_code_label': 'Kode Lisensi Pro',
    'sp_pro_activate_code_btn': 'Aktivasi Kode',

    // Auth Bottom Sheet
    'sp_auth_welcome': 'Selamat datang, {name}!',
    'sp_auth_default_user': 'Pengguna',
    'sp_auth_google_failed': 'Gagal masuk dengan Google: {err}',
    'sp_auth_register_success':
        'Akun berhasil dibuat! Selamat datang di Recall.',
    'sp_auth_login_success': 'Berhasil masuk sebagai {name}!',
    'sp_auth_error_generic': 'Terjadi kesalahan autentikasi.',
    'sp_auth_error_invalid_cred': 'Email atau kata sandi tidak sesuai.',
    'sp_auth_error_email_in_use':
        'Email ini sudah terdaftar. Silakan pilih Masuk.',
    'sp_auth_error_weak_password': 'Kata sandi minimal 6 karakter.',
    'sp_auth_name_required': 'Nama tidak boleh kosong',
    'sp_auth_email_required': 'Email wajib diisi',
    'sp_auth_email_invalid': 'Format email tidak valid',
    'sp_auth_password_min': 'Kata sandi minimal 6 karakter',

    // Streak Freeze Sheet
    'sp_sf_buy_success':
        'Berhasil menukar {cost} EXP menjadi 1 Pembeku Streak!',
    'sp_sf_buy_full':
        'Kapasitas Pembeku Streak sudah penuh ({max}/{max}).',
    'sp_sf_buy_not_enough_xp':
        'EXP belum cukup! Kamu butuh {cost} EXP (tersedia {xp} EXP).',
    'sp_sf_sheet_sub':
        'Lindungi streak saat hari sibuk atau tukar EXP belajar',
    'sp_sf_how_it_works_title': 'Cara Kerja Pembeku Streak',
    'sp_sf_how_it_works_body':
        '• Jika kamu melewatkan 1 hari tanpa review, 1 Pembeku Streak otomatis terpakai agar streak tidak putus.\n• Dapatkan EXP dari sesi review terjadwal, mode ketik pada Latihan Bebas, atau hadiah Liga Mingguan.\n• Maksimal penyimpanan adalah {max} Pembeku.',
    'sp_sf_history_title': 'Riwayat Hari Diselamatkan Freeze',

    // App Tutorial Sheet (5 chapters)
    'sp_tut_c1_tab': 'Deck & Kartu',
    'sp_tut_c1_title': '1. Buat Deck & Kartu Fleksibel',
    'sp_tut_c1_summary':
        'Kumpulkan materi belajar ke dalam Deck dan Subdeck agar terstruktur rapi.',
    'sp_tut_c1_s1':
        'Buka tab Decks lalu tekan "+ Deck Baru" untuk membuat topik belajar.',
    'sp_tut_c1_s2':
        'Tambahkan kartu di SISI DEPAN & SISI BELAKANG menggunakan teks, beberapa gambar, maupun rekaman audio.',
    'sp_tut_c1_s3':
        'Punya catatan panjang? Gunakan AI Smart Generator atau impor file CSV / .apkg / .recall.',
    'sp_tut_c1_tip':
        'Tips: Kartu dengan gambar atau audio saja tetap valid tanpa harus mengetik teks!',
    'sp_tut_c2_tab': 'Belajar & AI',
    'sp_tut_c2_title': '2. Sesi Belajar & Evaluasi AI',
    'sp_tut_c2_summary':
        'Latih daya ingat aktif dengan sistem pengulangan terjadwal (Spaced Repetition).',
    'sp_tut_c2_s1':
        'Ketuk kartu untuk membalik atau aktifkan mode Ketik Jawaban agar dinilai langsung oleh AI.',
    'sp_tut_c2_s2':
        'Geser kanan/kiri atau pilih tombol Ulang, Sulit, Bagus, dan Mudah sesuai tingkat ingatanmu.',
    'sp_tut_c2_s3':
        'Butuh bantuan hafalan? Tekan tombol Trik Mengingat (Mnemonic AI) untuk membuat jembatan keledai.',
    'sp_tut_c2_tip':
        'Tips: AI otomatis menyesuaikan bahasa penjelasan sesuai bahasa aplikasi yang kamu pilih.',
    'sp_tut_c3_tab': 'Streak & EXP',
    'sp_tut_c3_title': '3. Target Harian, EXP & Perisai Streak',
    'sp_tut_c3_summary':
        'Bangun kebiasaan belajar konsisten setiap hari tanpa takut streak terputus.',
    'sp_tut_c3_s1':
        'Selesaikan target kartu harian di Beranda untuk menambah Streak dan mengumpulkan EXP.',
    'sp_tut_c3_s2':
        'Buka ikon 🧊 Perisai Streak di Profil atau Liga untuk menukar 500 EXP menjadi 1 Perisai.',
    'sp_tut_c3_s3':
        'Perisai otomatis melindungi Streak saat kamu berhalangan belajar 1 hari.',
    'sp_tut_c3_tip':
        'Tips: Kamu bisa menyimpan hingga maksimal 5 Perisai Streak sekaligus.',
    'sp_tut_c4_tab': 'Liga Mingguan',
    'sp_tut_c4_title': '4. Liga Mingguan & Ujian AI',
    'sp_tut_c4_summary':
        'Uji pemahaman lintas deck bersama pelajar lain dari berbagai negara setiap minggu.',
    'sp_tut_c4_s1':
        'Senin–Jumat: Ikuti Liga, rajin review kartu (maks. 500 poin persiapan), dan pastikan kamu punya minimal 5 kartu aktif.',
    'sp_tut_c4_s2':
        'Sabtu–Minggu 15:30: Kerjakan 20 soal Ujian AI online yang dibuat dari kartu yang aktif kamu pelajari.',
    'sp_tut_c4_s3':
        'Minggu 16:00: Semua skor & peringkat asli dibuka! Sebelum 16:00 urutan diacak agar tetap misterius.',
    'sp_tut_c4_tip':
        'Tips: Ketuk profil peserta lain di Liga untuk membandingkan streak dan mengirim semangat!',
    'sp_tut_c5_tab': 'Profil & Bahasa',
    'sp_tut_c5_title': '5. Profil Global, Bendera & Bahasa',
    'sp_tut_c5_summary':
        'Tunjukkan identitas belajarmu dan gunakan Recall dalam 8 bahasa pilihan.',
    'sp_tut_c5_s1':
        'Buka tab Profil → Edit Profil Publik untuk memilih karakter bidang (Pelajar, Kedokteran, Programmer, dll) dan bendera negara.',
    'sp_tut_c5_s2':
        'Buka Pengaturan → Bahasa Aplikasi untuk mengganti antarmuka ke Indonesia, English, 日本語, 한국어, العربية, 中文, Español, atau Deutsch.',
    'sp_tut_c5_s3':
        'Gunakan "Deteksi Otomatis Negara & Bahasa" untuk menyesuaikan otomatis dengan perangkatmu.',
    'sp_tut_c5_tip':
        'Tips: Jangan lupa sinkronisasi Cloud di Pengaturan jika ingin memulihkan progres di perangkat lain.',

    // Rewarded Ad Dialog
    'sp_ad_loading': 'Memuat iklan reward...',
    'sp_ad_dialog_title': 'Iklan Reward (+{n} Kuota AI)',
    'sp_ad_promo_title': 'Recall Pro — Belajar Tanpa Batas',
    'sp_ad_promo_body':
        'Upgrade ke Recall Pro untuk Sinkronisasi Cloud multi-perangkat, kuota AI harian lebih besar (50x/hari), dan bebas iklan.',
    'sp_ad_done_hint':
        'Iklan selesai! Tekan tombol di bawah untuk klaim +{n} kuota AI.',
    'sp_ad_wait_hint':
        'Tunggu {sec} detik lagi (tidak dapat di-skip) untuk mendapatkan +{n} kuota AI...',
    'sp_ad_claim_btn': 'Selesai & Klaim +{n} Kuota AI',
    'sp_ad_running_btn': 'Iklan sedang berjalan... ({sec} dtk)',

    // Main Navigation Shell
    'sp_quick_notes_title': 'Catatan Cepat',
    'sp_quick_notes_desc': 'Kartu instan yang ditangkap dari aplikasi lain',

    // Dashboard
    'sp_due_badge': '{n} Due',

    // Notifications, AI Service & Cloud Sync
    'sp_notif_daily_title': 'Waktunya review flashcard',
    'sp_notif_daily_body':
        'Luangkan beberapa menit untuk menjaga ingatanmu tetap tajam.',
    'sp_notif_channel_name': 'Pengingat belajar',
    'sp_notif_channel_desc': 'Pengingat review flashcard Recall',
    'sp_notif_test_title': '🔔 Notifikasi Recall Berfungsi!',
    'sp_notif_test_body':
        'Pengingat belajar aktif dan siap mengingatkan jadwal review harianmu.',
    'sp_ai_err_401':
        'Untuk menggunakan fitur AI ini kamu harus login dulu ya! (401)',
    'sp_ai_err_403': 'Akses ditolak oleh server AI (403).',
    'sp_ai_err_404': 'Layanan AI tidak ditemukan (404).',
    'sp_ai_err_429':
        'Batas permintaan layanan AI (429) tercapai. Tunggu sebentar lalu coba lagi.',
    'sp_ai_err_400': 'Permintaan ditolak oleh server AI (400).',
    'sp_ai_err_code': 'Server AI mengembalikan kode {code}.',
    'sp_ai_err_not_configured':
        'Layanan AI belum dikonfigurasi di server/cloud. Silakan gunakan Generator Biasa untuk membuat kartu secara offline.',
    'sp_ai_err_empty_extract':
        'AI tidak menghasilkan flashcard dari teks tersebut. Coba perjelas materi atau gunakan Generator Biasa.',
    'sp_ai_err_connect':
        'Gagal terhubung ke layanan AI. Periksa koneksi internet atau konfigurasi server AI ({err}).',
    'sp_ai_test_empty': 'Masukkan kredensial AI terlebih dahulu.',
    'sp_ai_test_invalid': 'Format kredensial AI tidak valid.',
    'sp_ai_test_ok':
        'Terhubung ke layanan AI! Koneksi aktif dan siap digunakan.',
    'sp_ai_test_fail':
        'Gagal menghubungi server AI. Periksa koneksi internet Anda ({err}).',
    'sp_ai_mnemonic_fallback':
        '💡 Trik Asosiasi: Hubungkan bunyi kata kunci "{answer}" dengan situasi unik pada "{question}". Bayangkan gambar visual yang mencolok atau lucu di kepalamu agar otak lebih mudah mengingatnya!',
    'sp_ai_parse_ok': 'Jawaban Anda benar secara substansi.',
    'sp_ai_parse_wrong': 'Jawaban belum tepat.',
    'sp_ai_eval_unconfigured': 'AI belum dikonfigurasi',
    'sp_ai_parse_err_fmt': 'Format respons AI ({model}) tidak dapat dibaca.',
    'sp_ai_fb_quota_match':
        'Kuota AI harian habis (mode lokal); jawaban tampak cocok berdasarkan kesamaan kata.',
    'sp_ai_fb_quota_miss':
        'Kuota AI harian habis (mode lokal). Silakan bandingkan dengan kunci jawaban.',
    'sp_ai_fb_unconf_match':
        'Penilaian AI belum dikonfigurasi; jawaban tampak cocok berdasarkan kesamaan kata.',
    'sp_ai_fb_unconf_miss':
        'Penilaian AI belum dikonfigurasi. Silakan bandingkan dengan kunci jawaban.',
    'sp_ai_fb_err_match': '{reason} (Mode lokal: jawaban tampak cocok).',
    'sp_ai_fb_err_miss':
        '{reason} Silakan periksa API Key atau bandingkan manual.',
    'sp_ai_fb_offline_match':
        'Koneksi AI tidak tersedia; jawaban tampak cocok berdasarkan kesamaan kata.',
    'sp_ai_fb_offline_miss':
        'Koneksi AI tidak tersedia. Silakan bandingkan dengan kunci jawaban.',
    'sp_ai_exam_fb_empty':
        'Jawaban belum diisi. Jangan menyerah, tinjau kembali materi ini agar minggu depan makin siap!',
    'sp_ai_exam_fb_great':
        'Keren! Jawabanmu sangat relevan dengan konsep inti. Pertahankan semangat belajarmu!',
    'sp_ai_exam_fb_good':
        'Bagus! Beberapa kata kunci utamanya sudah tepat. Lengkapi sedikit lagi detailnya agar makin mantap!',
    'sp_ai_exam_fb_effort':
        'Usahamu menjawab patut diapresiasi! Coba periksa kembali catatan utama kartu ini untuk mempertajam ketepatan konsepnya.',
    'sp_ai_exam_fb_short':
        'Jawaban masih terlalu singkat atau kurang tepat. Yuk review ulang deck ini pelan-pelan!',
    'sp_cloud_sync_pro_only':
        'Sinkronisasi Cloud hanya tersedia untuk pelanggan Recall Pro.',
  },
  'en': {
    // Settings Screen
    'sp_algo_sm2_selected': 'SM-2 algorithm selected',
    'sp_algo_fsrs_selected': 'FSRS algorithm selected',
    'sp_reminder_active_at': 'Active daily at {time}',
    'sp_notif_perm_required':
        'Notification permission is required for reminders.',
    'sp_reminder_scheduled': 'Study reminder scheduled for {time}',
    'sp_reminder_disabled': 'Study reminder disabled',
    'sp_reminder_time_label': 'Reminder time: {time}',
    'sp_test_notif_btn': 'Test Notification Now',
    'sp_notif_denied_settings':
        'Notification permission denied. Enable it in Android Settings.',
    'sp_test_notif_sent':
        'Test notification sent! Check your device notification tray.',
    'sp_test_notif_failed': 'Failed to send notification: {err}',
    'sp_reminder_time_updated': 'Reminder scheduled for {time}',
    'sp_locale_detected':
        'Language & region updated: {flag} {name} ({country})',
    'sp_language_changed': 'Language changed to {lang}',
    'sp_ai_quota_added': '+{n} AI Quota added successfully!',
    'sp_export_all_sub':
        'Save all decks to .recall, .colpkg, or .apkg files',
    'sp_import_backup_sub': 'Merge decks, cards, tags, and review history',
    'sp_delete_all_sub':
        'Delete cards, decks, tags, and review history. Settings remain saved.',
    'sp_delete_account_sub':
        'Permanently delete your account and cloud profile data.',
    'sp_privacy_sub': 'Learn how we protect your data',
    'sp_privacy_body':
        'Recall stores your decks, cards, and study history on your device. Backups are only shared when you choose Export. If AI evaluation is enabled via your configured proxy, the question, reference answer, and your typed answer are sent to that proxy for scoring. Do not enter sensitive data. Recall does not sell your learning data.',
    'sp_terms_sub': 'Read our terms of service',
    'sp_terms_body':
        'Recall is a study aid. AI scoring results are suggestions and you always decide the final review rating. You are responsible for materials imported, shared, or sent to third-party services. Always back up your data before switching devices or uninstalling the app.',
    'sp_contact_sub': 'Send feedback or bug reports',
    'sp_contact_dialog_title': 'Send Feedback',
    'sp_contact_body':
        'For bug reports or feedback to WeRavens, contact dev.weravens@gmail.com and include your app version, device model, and screenshots if helpful.',
    'sp_fb_title': 'Contact WeRavens / Feedback',
    'sp_fb_subtitle':
        'Report bugs, request features, or share account issues directly with WeRavens.',
    'sp_fb_cat_label': 'Category',
    'sp_fb_cat_bug': 'Bug Report',
    'sp_fb_cat_feature': 'Feature Request',
    'sp_fb_cat_billing': 'Recall Pro & Billing',
    'sp_fb_cat_other': 'Other',
    'sp_fb_msg_label': 'Message / Feedback Details',
    'sp_fb_msg_hint': 'Describe the issue, steps to reproduce, or your idea...',
    'sp_fb_msg_short': 'Please write at least 10 characters.',
    'sp_fb_email_label': 'Reply Email (Optional)',
    'sp_fb_email_hint': 'name@email.com',
    'sp_fb_attach_btn': 'Attach Screenshot (Optional)',
    'sp_fb_remove_img': 'Remove photo',
    'sp_fb_send_btn': 'Send Feedback',
    'sp_fb_sending': 'Sending...',
    'sp_fb_sent_ok': 'Thank you! Your feedback has been sent to WeRavens.',
    'sp_fb_cooldown': 'Please wait {sec} seconds before sending another feedback.',
    'sp_fb_send_failed':
        'Failed to send feedback ({err}). Please try again or copy the support email.',
    'sp_fb_not_configured':
        'Feedback service is not configured on the server yet. Please contact dev.weravens@gmail.com.',
    'sp_fb_or_email': 'Or contact official WeRavens support:',
    'sp_fb_copy_email': 'Copy Email',
    'sp_fb_email_copied': 'Support email copied: dev.weravens@gmail.com',
    'sp_export_sheet_title': 'Export All Data',
    'sp_export_sheet_sub':
        'Choose a backup format or Anki collection package for all your decks.',
    'sp_export_recall_title': 'Full Backup (.recall)',
    'sp_export_recall_sub':
        'All decks, cards, study schedules & Recall settings',
    'sp_export_colpkg_title': 'Anki Collection (.colpkg)',
    'sp_export_colpkg_sub': 'Full deck collection & media compatible with Anki',
    'sp_export_apkg_title': 'Anki Package (.apkg)',
    'sp_export_apkg_sub': 'All decks & cards in a standard Anki package',
    'sp_export_failed': 'Failed to export backup: {err}',
    'sp_sync_pro_only_sub':
        'Recall Pro exclusive — sync decks & cards across devices',
    'sp_sync_ready_sub': 'Back up & merge decks/cards across devices',
    'sp_sync_last_time': 'Last synced: {date}',
    'sp_sync_pro_only_snack':
        'Cloud Sync is only available for Recall Pro users.',
    'sp_sync_progress': 'Syncing decks, cards & history to Cloud...',
    'sp_sync_done_merged':
        'Sync complete! {n} cards from the cloud were merged.',
    'sp_sync_done_clean':
        'Cloud Sync complete! Your device data is safely up to date.',
    'sp_sync_failed': 'Cloud Sync failed: {err}',
    'sp_file_unreadable': 'File cannot be read.',
    'sp_import_success': '{n} cards imported successfully.',
    'sp_backup_unreadable': 'Backup file cannot be read.',
    'sp_delete_all_confirm_title': 'Delete all decks and cards?',
    'sp_delete_all_confirm_body':
        'All decks, cards, tags, study sessions, and review history will be permanently deleted. Your app settings and account remain intact. Export a backup first if you want to keep your data.',
    'sp_delete_all_btn': 'Delete all',
    'sp_delete_all_done': 'All learning data has been deleted.',
    'sp_delete_all_failed': 'Failed to delete learning data: {err}',
    'sp_delete_account_confirm_title': 'Permanently delete account?',
    'sp_delete_account_confirm_body':
        'Your login account, cloud subscription status, and all decks, cards, and study history on this device will be permanently deleted and cannot be recovered.',
    'sp_delete_account_btn': 'Delete account',
    'sp_delete_account_done': 'Account and all data deleted successfully.',
    'sp_delete_account_reauth':
        'For security, please log out and sign back in before deleting your account.',
    'sp_delete_account_failed': 'Failed to delete account: {err}',
    'sp_daily_goal_per_day': '{n} cards per day',
    'sp_daily_goal_max_hint':
        'Maximum {n} cards, matching all available cards.',
    'sp_logout': 'Log Out',
    'sp_logout_confirm_title': 'Log out of your account?',
    'sp_logout_confirm_body':
        'Your local data will remain saved on this device.',
    'sp_pro_features_active': 'Recall Pro Features Active',
    'sp_pro_features_active_sub':
        'All unlimited Pro perks are unlocked',

    // Premium Upgrade Dialog
    'sp_pro_unsafe_env':
        'Unsafe purchase environment or billing patcher detected. Transaction canceled.',
    'sp_pro_verify_failed':
        'Google Play receipt verification failed or transaction is invalid.',
    'sp_pro_activated': '🎉 Recall Pro activated successfully!',
    'sp_pro_purchase_failed': 'Purchase failed: {err}',
    'sp_common_error_unknown': 'An error occurred',
    'sp_pro_blocked_patcher':
        'Purchase blocked: a billing modification/patcher app was detected on this device.',
    'sp_pro_billing_unavailable':
        'Google Play Billing is unavailable on this device.',
    'sp_pro_products_unavailable':
        'Recall Pro Monthly/Yearly plans are not yet available on the Play Store. Use a license code or try again later.',
    'sp_pro_start_failed': 'Failed to start purchase: {err}',
    'sp_pro_restored': 'Recall Pro license restored successfully!',
    'sp_pro_restore_not_found': 'No previous Recall Pro purchase was found.',
    'sp_pro_restore_failed': 'Failed to restore purchases: {err}',
    'sp_pro_enter_code': 'Enter a license code',
    'sp_pro_code_activated':
        '🎉 Valid license code! Your Recall Pro account is now active.',
    'sp_pro_code_invalid': 'Invalid or expired license code',
    'sp_pro_code_verify_failed': 'Failed to verify code: {err}',
    'sp_pro_subtitle':
        'Boost your memory retention and study productivity without limits',
    'sp_pro_code_hint': 'Example: RECALLPRO2026',
    'sp_pro_code_label': 'Pro License Code',
    'sp_pro_activate_code_btn': 'Activate Code',

    // Auth Bottom Sheet
    'sp_auth_welcome': 'Welcome, {name}!',
    'sp_auth_default_user': 'Learner',
    'sp_auth_google_failed': 'Google Sign-In failed: {err}',
    'sp_auth_register_success':
        'Account created successfully! Welcome to Recall.',
    'sp_auth_login_success': 'Signed in as {name}!',
    'sp_auth_error_generic': 'An authentication error occurred.',
    'sp_auth_error_invalid_cred': 'Incorrect email or password.',
    'sp_auth_error_email_in_use':
        'This email is already registered. Please log in instead.',
    'sp_auth_error_weak_password':
        'Password must be at least 6 characters.',
    'sp_auth_name_required': 'Name cannot be empty',
    'sp_auth_email_required': 'Email is required',
    'sp_auth_email_invalid': 'Invalid email format',
    'sp_auth_password_min': 'Password must be at least 6 characters',

    // Streak Freeze Sheet
    'sp_sf_buy_success':
        'Successfully exchanged {cost} EXP for 1 Streak Freeze!',
    'sp_sf_buy_full':
        'Streak Freeze capacity is already full ({max}/{max}).',
    'sp_sf_buy_not_enough_xp':
        'Not enough EXP! You need {cost} EXP ({xp} EXP available).',
    'sp_sf_sheet_sub':
        'Protect your streak on busy days or exchange study EXP',
    'sp_sf_how_it_works_title': 'How Streak Freeze Works',
    'sp_sf_how_it_works_body':
        '• If you miss 1 day without reviewing, 1 Streak Freeze is automatically used so your streak stays intact.\n• Earn EXP from scheduled review sessions, Typing Mode in Free Practice, or Weekly League rewards.\n• Maximum capacity is {max} Freezes.',
    'sp_sf_history_title': 'Days Saved by Streak Freeze',

    // App Tutorial Sheet
    'sp_tut_c1_tab': 'Decks & Cards',
    'sp_tut_c1_title': '1. Create Decks & Rich Cards',
    'sp_tut_c1_summary':
        'Organize your study topics into clean Decks and Subdecks.',
    'sp_tut_c1_s1':
        'Open the Decks tab and tap "+ New Deck" to create a subject.',
    'sp_tut_c1_s2':
        'Fill the FRONT and BACK sides with text, multiple images, or audio clips.',
    'sp_tut_c1_s3':
        'Have long notes? Use AI Smart Generator or import CSV / .apkg / .recall files.',
    'sp_tut_c1_tip':
        'Tip: Media-only cards (images or audio without text) are fully supported!',
    'sp_tut_c2_tab': 'Study & AI',
    'sp_tut_c2_title': '2. Active Study & AI Examiner',
    'sp_tut_c2_summary':
        'Strengthen long-term memory with adaptive Spaced Repetition.',
    'sp_tut_c2_s1':
        'Tap a card to flip, or enable Typing Mode to get instant semantic feedback from AI.',
    'sp_tut_c2_s2':
        'Swipe or rate Again, Hard, Good, or Easy based on how well you recalled the answer.',
    'sp_tut_c2_s3':
        'Need a memory hook? Tap AI Mnemonic to generate a creative association.',
    'sp_tut_c2_tip':
        'Tip: AI responses automatically adapt to your selected app language.',
    'sp_tut_c3_tab': 'Streak & EXP',
    'sp_tut_c3_title': '3. Daily Goals, EXP & Streak Freeze',
    'sp_tut_c3_summary':
        'Stay consistent every day and protect your streak when life gets busy.',
    'sp_tut_c3_s1':
        'Complete your daily card target on Home to grow your Streak and earn EXP.',
    'sp_tut_c3_s2':
        'Tap the 🧊 Streak Freeze icon in Profile or League to exchange 500 EXP for 1 Freeze.',
    'sp_tut_c3_s3':
        'Streak Freeze automatically protects your streak if you miss a day.',
    'sp_tut_c3_tip': 'Tip: You can hold up to 5 Streak Freezes at a time.',
    'sp_tut_c4_tab': 'Weekly League',
    'sp_tut_c4_title': '4. Weekly League & AI Exam',
    'sp_tut_c4_summary':
        'Compete in cross-deck comprehension exams with learners worldwide.',
    'sp_tut_c4_s1':
        'Mon–Fri: Join the League, earn up to 500 prep points by reviewing regularly, and keep at least 5 active cards.',
    'sp_tut_c4_s2':
        'Sat–Sun 15:30: Take the 20-question online AI Exam generated from your active cards.',
    'sp_tut_c4_s3':
        'Sun 16:00: Final scores and rankings are revealed! Order stays shuffled & secret until 16:00.',
    'sp_tut_c4_tip':
        'Tip: Tap any participant in the League to view badges, head-to-head stats, and send kudos!',
    'sp_tut_c5_tab': 'Profile & Global',
    'sp_tut_c5_title': '5. Global Profile, Flags & 8 Languages',
    'sp_tut_c5_summary':
        'Customize your study persona, country flag, and interface language.',
    'sp_tut_c5_s1':
        'Go to Profile → Edit Public Profile to pick your field avatar and country flag.',
    'sp_tut_c5_s2':
        'Go to Settings → App Language to switch between 8 languages anytime.',
    'sp_tut_c5_s3':
        'Use "Auto-Detect Country & Language" to match your device locale in one tap.',
    'sp_tut_c5_tip':
        'Tip: Use Cloud Sync in Settings to back up and restore your progress across devices.',

    // Rewarded Ad Dialog
    'sp_ad_loading': 'Loading rewarded ad...',
    'sp_ad_dialog_title': 'Rewarded Ad (+{n} AI Quota)',
    'sp_ad_promo_title': 'Recall Pro — Unlimited Learning',
    'sp_ad_promo_body':
        'Upgrade to Recall Pro for multi-device Cloud Sync, a larger daily AI quota (50x/day), and an ad-free experience.',
    'sp_ad_done_hint':
        'Ad finished! Tap the button below to claim +{n} AI quota.',
    'sp_ad_wait_hint':
        'Wait {sec} more seconds (cannot be skipped) to earn +{n} AI quota...',
    'sp_ad_claim_btn': 'Finish & Claim +{n} AI Quota',
    'sp_ad_running_btn': 'Ad playing... ({sec}s)',

    // Main Navigation Shell
    'sp_quick_notes_title': 'Quick Notes',
    'sp_quick_notes_desc': 'Instant cards captured from other apps',

    // Dashboard
    'sp_due_badge': '{n} Due',

    // Notifications, AI Service & Cloud Sync
    'sp_notif_daily_title': 'Time to review flashcards',
    'sp_notif_daily_body':
        'Take a few minutes to keep your memory sharp.',
    'sp_notif_channel_name': 'Study reminders',
    'sp_notif_channel_desc': 'Recall flashcard review reminders',
    'sp_notif_test_title': '🔔 Recall Notifications Work!',
    'sp_notif_test_body':
        'Study reminders are active and ready to remind you of your daily review schedule.',
    'sp_ai_err_401': 'Please sign in first to use this AI feature! (401)',
    'sp_ai_err_403': 'Access denied by the AI server (403).',
    'sp_ai_err_404': 'AI service not found (404).',
    'sp_ai_err_429':
        'AI request limit reached (429). Please wait a moment and try again.',
    'sp_ai_err_400': 'Request rejected by the AI server (400).',
    'sp_ai_err_code': 'AI server returned status code {code}.',
    'sp_ai_err_not_configured':
        'AI service is not configured on the server/cloud. Please use Standard Generator to create cards offline.',
    'sp_ai_err_empty_extract':
        'AI did not produce any flashcards from that text. Try clarifying the notes or use Standard Generator.',
    'sp_ai_err_connect':
        'Failed to connect to the AI service. Check your internet connection or AI server configuration ({err}).',
    'sp_ai_test_empty': 'Please enter AI credentials first.',
    'sp_ai_test_invalid': 'Invalid AI credentials format.',
    'sp_ai_test_ok':
        'Connected to the AI service! Connection is active and ready to use.',
    'sp_ai_test_fail':
        'Failed to contact the AI server. Check your internet connection ({err}).',
    'sp_ai_mnemonic_fallback':
        '💡 Memory Hook: Link the sound of "{answer}" with a vivid scene from "{question}". Picture a funny or striking image in your mind so it sticks effortlessly!',
    'sp_ai_parse_ok': 'Your answer is substantively correct.',
    'sp_ai_parse_wrong': 'Answer is not quite right yet.',
    'sp_ai_eval_unconfigured': 'AI is not configured',
    'sp_ai_parse_err_fmt': 'Unable to parse AI response format ({model}).',
    'sp_ai_fb_quota_match':
        'Daily AI quota reached (local mode); answer appears to match based on keyword overlap.',
    'sp_ai_fb_quota_miss':
        'Daily AI quota reached (local mode). Please compare with the answer key.',
    'sp_ai_fb_unconf_match':
        'AI grading is not configured; answer appears to match based on keyword overlap.',
    'sp_ai_fb_unconf_miss':
        'AI grading is not configured. Please compare with the answer key.',
    'sp_ai_fb_err_match': '{reason} (Local mode: answer appears to match).',
    'sp_ai_fb_err_miss':
        '{reason} Please check your API key or compare manually.',
    'sp_ai_fb_offline_match':
        'AI connection unavailable; answer appears to match based on keyword overlap.',
    'sp_ai_fb_offline_miss':
        'AI connection unavailable. Please compare with the answer key.',
    'sp_ai_exam_fb_empty':
        'No answer entered. Do not give up—review this material so you will be even more ready next week!',
    'sp_ai_exam_fb_great':
        'Awesome! Your answer is right on target with the core concept. Keep up the great momentum!',
    'sp_ai_exam_fb_good':
        'Good job! Several key concepts are accurate. Add a few more details to make it even stronger!',
    'sp_ai_exam_fb_effort':
        'Great effort trying to answer! Revisit this card’s main notes to sharpen the concept.',
    'sp_ai_exam_fb_short':
        'Answer is too brief or off the mark. Let us review this deck again step by step!',
    'sp_cloud_sync_pro_only':
        'Cloud Sync is only available for Recall Pro subscribers.',
  },
  'ja': {
    // Settings Screen
    'sp_algo_sm2_selected': 'SM-2アルゴリズムを選択しました',
    'sp_algo_fsrs_selected': 'FSRSアルゴリズムを選択しました',
    'sp_reminder_active_at': '毎日 {time} に通知',
    'sp_notif_perm_required': 'リマインダーには通知の許可が必要です。',
    'sp_reminder_scheduled': '学習リマインダーを {time} に設定しました',
    'sp_reminder_disabled': '学習リマインダーをオフにしました',
    'sp_reminder_time_label': '通知時刻: {time}',
    'sp_test_notif_btn': '今すぐテスト通知を送信',
    'sp_notif_denied_settings':
        '通知の許可が拒否されています。端末の設定から有効にしてください。',
    'sp_test_notif_sent': 'テスト通知を送信しました！通知パネルをご確認ください。',
    'sp_test_notif_failed': '通知の送信に失敗しました: {err}',
    'sp_reminder_time_updated': 'リマインダーを {time} に設定しました',
    'sp_locale_detected': '言語と地域を自動設定しました: {flag} {name} ({country})',
    'sp_language_changed': '言語を {lang} に変更しました',
    'sp_ai_quota_added': 'AI利用枠 +{n} 回分を追加しました！',
    'sp_export_all_sub': 'すべてのデッキを .recall / .colpkg / .apkg で保存',
    'sp_import_backup_sub': 'デッキ、カード、タグ、復習履歴を統合します',
    'sp_delete_all_sub':
        'カード、デッキ、タグ、復習履歴を削除します（設定は保持されます）。',
    'sp_delete_account_sub':
        'ログインアカウントとクラウドのプロフィールデータを完全に削除します。',
    'sp_privacy_sub': 'データの保護方針について確認する',
    'sp_privacy_body':
        'Recallはデッキ、カード、学習履歴をお使いの端末内に保存します。バックアップはエクスポートを選択したときのみ共有されます。設定したプロキシ経由でAI採点を有効にした場合、問題・模範解答・入力した解答のみが採点のためプロキシへ送信されます。機密情報は入力しないでください。Recallは学習データを販売しません。',
    'sp_terms_sub': '利用規約を確認する',
    'sp_terms_body':
        'Recallは学習支援ツールです。AI採点の結果は参考情報であり、最終的な復習評価はご自身で決定します。インポート、共有、または外部サービスへ送信する教材については利用者が責任を負います。機種変更やアンインストール前には必ずバックアップを作成してください。',
    'sp_contact_sub': 'フィードバックや不具合の報告を送る',
    'sp_contact_dialog_title': 'フィードバックを送信',
    'sp_contact_body':
        'WeRavensへの不具合報告やご意見は dev.weravens@gmail.com までご連絡ください。アプリバージョン、端末モデル、スクリーンショットを添えていただけると助かります。',
    'sp_fb_title': 'WeRavensへ連絡 / フィードバック',
    'sp_fb_subtitle': '不具合報告や機能リクエストをWeRavensチームへ直接送信できます。',
    'sp_fb_cat_label': 'カテゴリ',
    'sp_fb_cat_bug': '不具合報告',
    'sp_fb_cat_feature': '機能リクエスト',
    'sp_fb_cat_billing': 'Recall Pro・課金',
    'sp_fb_cat_other': 'その他',
    'sp_fb_msg_label': 'メッセージ / 詳細',
    'sp_fb_msg_hint': '発生した問題や再現手順、ご要望をご記入ください...',
    'sp_fb_msg_short': '10文字以上入力してください。',
    'sp_fb_email_label': '返信先メール（任意）',
    'sp_fb_email_hint': 'name@email.com',
    'sp_fb_attach_btn': 'スクリーンショットを添付（任意）',
    'sp_fb_remove_img': '画像を削除',
    'sp_fb_send_btn': 'フィードバックを送信',
    'sp_fb_sending': '送信中...',
    'sp_fb_sent_ok': 'ありがとうございます！WeRavensチームに送信されました。',
    'sp_fb_cooldown': '再送信まであと {sec} 秒お待ちください。',
    'sp_fb_send_failed': '送信に失敗しました ({err})。再試行するかサポートメールをご利用ください。',
    'sp_fb_not_configured':
        'サーバー側のフィードバック機能が未設定です。dev.weravens@gmail.com までご連絡ください。',
    'sp_fb_or_email': 'または WeRavens 公式サポートへ:',
    'sp_fb_copy_email': 'メールをコピー',
    'sp_fb_email_copied': 'サポートメールをコピーしました: dev.weravens@gmail.com',
    'sp_export_sheet_title': 'すべてのデータをエクスポート',
    'sp_export_sheet_sub':
        'バックアップ形式またはAnkiコレクションパッケージを選択してください。',
    'sp_export_recall_title': '完全バックアップ (.recall)',
    'sp_export_recall_sub': 'すべてのデッキ、カード、学習スケジュール、Recall設定',
    'sp_export_colpkg_title': 'Ankiコレクション (.colpkg)',
    'sp_export_colpkg_sub': 'Ankiと互換性のある全デッキ＆メディア一式',
    'sp_export_apkg_title': 'Ankiパッケージ (.apkg)',
    'sp_export_apkg_sub': '標準Ankiパッケージ形式の全デッキ＆カード',
    'sp_export_failed': 'バックアップのエクスポートに失敗しました: {err}',
    'sp_sync_pro_only_sub':
        'Recall Pro限定 — 複数端末間でデッキとカードを同期',
    'sp_sync_ready_sub': '複数端末間でデッキとカードをバックアップ・統合',
    'sp_sync_last_time': '最終同期: {date}',
    'sp_sync_pro_only_snack': 'クラウド同期はRecall Proユーザーのみ利用できます。',
    'sp_sync_progress': 'デッキ・カード・学習履歴をクラウドと同期中...',
    'sp_sync_done_merged': '同期完了！クラウドから {n} 枚のカードを統合しました。',
    'sp_sync_done_clean': 'クラウド同期完了！端末のデータは安全に保存されています。',
    'sp_sync_failed': 'クラウド同期に失敗しました: {err}',
    'sp_file_unreadable': 'ファイルを読み込めません。',
    'sp_import_success': '{n} 枚のカードをインポートしました。',
    'sp_backup_unreadable': 'バックアップファイルを読み込めません。',
    'sp_delete_all_confirm_title': 'すべてのデッキとカードを削除しますか？',
    'sp_delete_all_confirm_body':
        'すべてのデッキ、カード、タグ、学習セッション、復習履歴が完全に削除されます。アプリ設定とアカウントは保持されます。データを残したい場合は先にバックアップをエクスポートしてください。',
    'sp_delete_all_btn': 'すべて削除',
    'sp_delete_all_done': 'すべての学習データを削除しました。',
    'sp_delete_all_failed': '学習データの削除に失敗しました: {err}',
    'sp_delete_account_confirm_title': 'アカウントを完全に削除しますか？',
    'sp_delete_account_confirm_body':
        'ログインアカウント、クラウド上のサブスクリプション状態、この端末内のすべてのデッキ・カード・学習履歴が完全に削除され、元に戻せません。',
    'sp_delete_account_btn': 'アカウントを削除',
    'sp_delete_account_done': 'アカウントとすべてのデータを削除しました。',
    'sp_delete_account_reauth':
        'セキュリティのため、一度ログアウトして再ログインしてからアカウント削除を行ってください。',
    'sp_delete_account_failed': 'アカウントの削除に失敗しました: {err}',
    'sp_daily_goal_per_day': '1日 {n} 枚',
    'sp_daily_goal_max_hint': '利用可能なカード総数に合わせて最大 {n} 枚まで設定できます。',
    'sp_logout': 'ログアウト',
    'sp_logout_confirm_title': 'ログアウトしますか？',
    'sp_logout_confirm_body': 'ローカルのデータはこの端末にそのまま残ります。',
    'sp_pro_features_active': 'Recall Pro 機能が有効です',
    'sp_pro_features_active_sub': 'すべてのPro特典を制限なく利用できます',

    // Premium Upgrade Dialog
    'sp_pro_unsafe_env':
        '安全でない購入環境または課金改ざんツールが検出されました。取引を中止します。',
    'sp_pro_verify_failed':
        'Google Playの領収書確認に失敗したか、取引が無効です。',
    'sp_pro_activated': '🎉 Recall Pro が有効になりました！',
    'sp_pro_purchase_failed': '購入に失敗しました: {err}',
    'sp_common_error_unknown': 'エラーが発生しました',
    'sp_pro_blocked_patcher':
        '購入がブロックされました: この端末で課金改ざんアプリが検出されました。',
    'sp_pro_billing_unavailable':
        'この端末ではGoogle Play Billingを利用できません。',
    'sp_pro_products_unavailable':
        'Recall Proの月額/年額プランはまだPlayストアで利用できません。ライセンスコードを使うか、後ほどお試しください。',
    'sp_pro_start_failed': '購入を開始できませんでした: {err}',
    'sp_pro_restored': 'Recall Proライセンスを復元しました！',
    'sp_pro_restore_not_found': '以前のRecall Pro購入履歴が見つかりませんでした。',
    'sp_pro_restore_failed': '購入の復元に失敗しました: {err}',
    'sp_pro_enter_code': 'ライセンスコードを入力してください',
    'sp_pro_code_activated': '🎉 コードを確認しました！Recall Proが有効になりました。',
    'sp_pro_code_invalid': 'コードが無効または有効期限切れです',
    'sp_pro_code_verify_failed': 'コードの確認に失敗しました: {err}',
    'sp_pro_subtitle': '記憶力と学習効率を制限なしで最大限に引き出しましょう',
    'sp_pro_code_hint': '例: RECALLPRO2026',
    'sp_pro_code_label': 'Pro ライセンスコード',
    'sp_pro_activate_code_btn': 'コードを有効化',

    // Auth Bottom Sheet
    'sp_auth_welcome': 'ようこそ、{name}さん！',
    'sp_auth_default_user': 'ユーザー',
    'sp_auth_google_failed': 'Googleログインに失敗しました: {err}',
    'sp_auth_register_success': 'アカウントを作成しました！Recallへようこそ。',
    'sp_auth_login_success': '{name} としてログインしました！',
    'sp_auth_error_generic': '認証エラーが発生しました。',
    'sp_auth_error_invalid_cred': 'メールアドレスまたはパスワードが正しくありません。',
    'sp_auth_error_email_in_use':
        'このメールアドレスはすでに登録されています。ログインしてください。',
    'sp_auth_error_weak_password': 'パスワードは6文字以上で入力してください。',
    'sp_auth_name_required': '名前を入力してください',
    'sp_auth_email_required': 'メールアドレスを入力してください',
    'sp_auth_email_invalid': '有効なメールアドレス形式で入力してください',
    'sp_auth_password_min': 'パスワードは6文字以上必要です',

    // Streak Freeze Sheet
    'sp_sf_buy_success': '{cost} EXP を 1 連続フリーズと交換しました！',
    'sp_sf_buy_full': '連続フリーズの所持数が上限に達しています ({max}/{max})。',
    'sp_sf_buy_not_enough_xp':
        'EXPが不足しています！{cost} EXP 必要です（現在 {xp} EXP）。',
    'sp_sf_sheet_sub': '忙しい日でも連続記録を守り、学習EXPと交換できます',
    'sp_sf_how_it_works_title': '連続フリーズの仕組み',
    'sp_sf_how_it_works_body':
        '• 1日復習をスキップしても、連続フリーズが1つ自動消費され連続記録が途切れません。\n• 通常の復習、フリー練習の入力モード、または週間リーグ報酬からEXPを獲得できます。\n• 最大 {max} 個まで保有できます。',
    'sp_sf_history_title': 'フリーズで守られた日の履歴',

    // App Tutorial Sheet
    'sp_tut_c1_tab': 'デッキ＆カード',
    'sp_tut_c1_title': '1. 柔軟なデッキ＆カード作成',
    'sp_tut_c1_summary':
        'デッキとサブデッキを使って、学習教材をわかりやすく整理できます。',
    'sp_tut_c1_s1':
        '「デッキ」タブを開き、「+ 新規デッキ」をタップして科目を作成します。',
    'sp_tut_c1_s2':
        '表面と裏面に、テキスト・複数画像・音声クリップを追加できます。',
    'sp_tut_c1_s3':
        '長いノートがある場合は、AIスマートジェネレーターや CSV / .apkg / .recall インポートを活用しましょう。',
    'sp_tut_c1_tip': 'ヒント: 画像や音声のみのカードもテキストなしで作成できます！',
    'sp_tut_c2_tab': '学習＆AI',
    'sp_tut_c2_title': '2. アクティブ学習＆AI採点',
    'sp_tut_c2_summary':
        '間隔反復（Spaced Repetition）で記憶を長期定着させます。',
    'sp_tut_c2_s1':
        'カードをタップしてめくるか、入力モードでAIによる即時採点を受けましょう。',
    'sp_tut_c2_s2':
        '思い出し具合に応じてスワイプまたは「もう一度・難しい・普通・簡単」で評価します。',
    'sp_tut_c2_s3':
        '覚えにくいカードには、AI語呂合わせ（Mnemonic）で連想フックを作れます。',
    'sp_tut_c2_tip': 'ヒント: AIの解説は選択中のアプリ言語に自動で合わせられます。',
    'sp_tut_c3_tab': '連続記録＆EXP',
    'sp_tut_c3_title': '3. 毎日の目標・EXP・連続フリーズ',
    'sp_tut_c3_summary':
        '連続記録を守りながら、毎日無理なく学習習慣を続けましょう。',
    'sp_tut_c3_s1':
        'ホーム画面の1日の目標を達成して、連続日数とEXPを増やしましょう。',
    'sp_tut_c3_s2':
        'プロフィールやリーグの 🧊 アイコンから、500 EXP でフリーズ1個と交換できます。',
    'sp_tut_c3_s3':
        '1日お休みしても、連続フリーズが自動で連続記録を保護します。',
    'sp_tut_c3_tip': 'ヒント: 連続フリーズは最大5個まで同時にストックできます。',
    'sp_tut_c4_tab': '週間リーグ',
    'sp_tut_c4_title': '4. 週間リーグ＆AI試験',
    'sp_tut_c4_summary':
        '毎週、世界中の学習者と全デッキ横断の理解度テストで競い合いましょう。',
    'sp_tut_c4_s1':
        '月〜金: リーグに参加して日々の復習で準備ポイントを貯め（最大500点）、有効カードを5枚以上用意します。',
    'sp_tut_c4_s2':
        '土〜日曜 15:30: 学習中カードから自動出題される20問のオンラインAI試験に挑戦！',
    'sp_tut_c4_s3':
        '日曜 16:00: 本番スコアと順位が一斉公開！16:00までは順番がランダム表示されます。',
    'sp_tut_c4_tip':
        'ヒント: リーグの参加者をタップすると、バッジや直接対決データを見て応援を送れます！',
    'sp_tut_c5_tab': 'プロフィール＆言語',
    'sp_tut_c5_title': '5. グローバル設定・国旗・8言語対応',
    'sp_tut_c5_summary':
        '学習スタイルに合わせたキャラ、国旗、表示言語をカスタマイズできます。',
    'sp_tut_c5_s1':
        'プロフィール → 公開プロフィールを編集 から、学習分野キャラや国旗を選べます。',
    'sp_tut_c5_s2':
        '設定 → アプリ言語 から8言語いつでも切り替え可能です。',
    'sp_tut_c5_s3':
        '「国と言語を自動検出」を使えば、端末設定に合わせてワンタップで調整できます。',
    'sp_tut_c5_tip':
        'ヒント: 別端末にデータを引き継ぐ場合は、設定のクラウド同期をお忘れなく。',

    // Rewarded Ad Dialog
    'sp_ad_loading': 'リワード広告を読み込み中...',
    'sp_ad_dialog_title': 'リワード広告 (+{n} AI利用枠)',
    'sp_ad_promo_title': 'Recall Pro — 無制限の学習体験',
    'sp_ad_promo_body':
        'Recall Proにアップグレードすると、複数端末クラウド同期、1日50回のAI利用枠、広告なし体験が解放されます。',
    'sp_ad_done_hint':
        '広告の視聴が完了しました！下のボタンを押して +{n} AI利用枠を受け取りましょう。',
    'sp_ad_wait_hint':
        '+{n} AI利用枠を獲得するまであと {sec} 秒お待ちください（スキップ不可）...',
    'sp_ad_claim_btn': '完了して +{n} AI利用枠を受け取る',
    'sp_ad_running_btn': '広告を再生中... (残り {sec} 秒)',

    // Main Navigation Shell
    'sp_quick_notes_title': 'クイックメモ',
    'sp_quick_notes_desc': '他アプリから共有された即席カード',

    // Dashboard
    'sp_due_badge': '{n}件期限',

    // Notifications, AI Service & Cloud Sync
    'sp_notif_daily_title': 'フラッシュカード復習の時間です',
    'sp_notif_daily_body': '数分だけ使って記憶を定着させましょう。',
    'sp_notif_channel_name': '学習リマインダー',
    'sp_notif_channel_desc': 'Recall フラッシュカード復習リマインダー',
    'sp_notif_test_title': '🔔 Recall の通知は正常です！',
    'sp_notif_test_body': '学習リマインダーが有効になり、毎日の復習時刻をお知らせします。',
    'sp_ai_err_401': 'このAI機能を使うには先にログインしてください！(401)',
    'sp_ai_err_403': 'AIサーバーによりアクセスが拒否されました (403)。',
    'sp_ai_err_404': 'AIサービスが見つかりませんでした (404)。',
    'sp_ai_err_429': 'AIリクエスト上限に達しました (429)。少し待ってから再試行してください。',
    'sp_ai_err_400': 'AIサーバーによりリクエストが拒否されました (400)。',
    'sp_ai_err_code': 'AIサーバーがステータスコード {code} を返しました。',
    'sp_ai_err_not_configured':
        'サーバー／クラウドでAIサービスが設定されていません。オフラインで作成するには通常ジェネレーターをご利用ください。',
    'sp_ai_err_empty_extract':
        'テキストからフラッシュカードを生成できませんでした。内容を明確にするか通常ジェネレーターをお試しください。',
    'sp_ai_err_connect':
        'AIサービスに接続できませんでした。インターネット接続またはサーバー設定をご確認ください ({err})。',
    'sp_ai_test_empty': '先にAI認証情報を入力してください。',
    'sp_ai_test_invalid': 'AI認証情報の形式が無効です。',
    'sp_ai_test_ok': 'AIサービスに接続しました！利用可能な状態です。',
    'sp_ai_test_fail': 'AIサーバーに接続できません。通信環境をご確認ください ({err})。',
    'sp_ai_mnemonic_fallback':
        '💡 記憶のコツ: 「{answer}」の響きを「{question}」のユニークな場面と結びつけ、印象的でおもしろい映像を頭の中で思い浮かべてみましょう！',
    'sp_ai_parse_ok': '回答は本質的に正解です。',
    'sp_ai_parse_wrong': '回答はまだ正確ではありません。',
    'sp_ai_eval_unconfigured': 'AIが未設定です',
    'sp_ai_parse_err_fmt': 'AIレスポンス形式 ({model}) を読み取れませんでした。',
    'sp_ai_fb_quota_match':
        '本日のAI利用枠が上限に達しました（ローカル判定）：単語の一致により正解と見なされます。',
    'sp_ai_fb_quota_miss':
        '本日のAI利用枠が上限に達しました（ローカル判定）。正解例と比較してください。',
    'sp_ai_fb_unconf_match':
        'AI採点が未設定です：単語の一致により正解と見なされます。',
    'sp_ai_fb_unconf_miss':
        'AI採点が未設定です。正解例と比較してください。',
    'sp_ai_fb_err_match': '{reason}（ローカル判定：正解と見なされます）。',
    'sp_ai_fb_err_miss': '{reason} APIキーを確認するか手動で比較してください。',
    'sp_ai_fb_offline_match':
        'AI接続が利用できません：単語の一致により正解と見なされます。',
    'sp_ai_fb_offline_miss':
        'AI接続が利用できません。正解例と比較してください。',
    'sp_ai_exam_fb_empty':
        '未回答です。諦めずにこの内容を復習して来週に備えましょう！',
    'sp_ai_exam_fb_great':
        '素晴らしい！核心概念に非常に沿った回答です。その調子で続けましょう！',
    'sp_ai_exam_fb_good':
        'よくできました！重要なキーワードが押さえられています。もう少し詳しく書くとさらに完璧です！',
    'sp_ai_exam_fb_effort':
        '回答への取り組みが素晴らしいです！カードの要点を見直して理解を深めましょう。',
    'sp_ai_exam_fb_short':
        '回答が短すぎるか核心から外れています。このデッキをもう一度ゆっくり復習しましょう！',
    'sp_cloud_sync_pro_only':
        'クラウド同期は Recall Pro ご契約者様限定の機能です。',
  },
  'ko': {
    // Settings Screen
    'sp_algo_sm2_selected': 'SM-2 알고리즘이 선택되었습니다',
    'sp_algo_fsrs_selected': 'FSRS 알고리즘이 선택되었습니다',
    'sp_reminder_active_at': '매일 {time}에 알림',
    'sp_notif_perm_required': '알림을 받으려면 알림 권한이 필요합니다.',
    'sp_reminder_scheduled': '학습 알림이 {time}에 예약되었습니다',
    'sp_reminder_disabled': '학습 알림이 꺼졌습니다',
    'sp_reminder_time_label': '알림 시간: {time}',
    'sp_test_notif_btn': '지금 테스트 알림 보내기',
    'sp_notif_denied_settings':
        '알림 권한이 거부되었습니다. 기기 설정에서 권한을 허용해 주세요.',
    'sp_test_notif_sent': '테스트 알림을 보냈습니다! 기기 알림창을 확인해 주세요.',
    'sp_test_notif_failed': '알림 전송 실패: {err}',
    'sp_reminder_time_updated': '알림이 {time}로 설정되었습니다',
    'sp_locale_detected': '언어 및 국가가 자동 설정되었습니다: {flag} {name} ({country})',
    'sp_language_changed': '언어가 {lang}(으)로 변경되었습니다',
    'sp_ai_quota_added': 'AI 할당량 +{n}회가 추가되었습니다!',
    'sp_export_all_sub': '모든 덱을 .recall, .colpkg 또는 .apkg 파일로 저장',
    'sp_import_backup_sub': '덱, 카드, 태그 및 복습 기록 병합',
    'sp_delete_all_sub':
        '카드, 덱, 태그 및 복습 기록을 삭제합니다. 앱 설정은 유지됩니다.',
    'sp_delete_account_sub': '로그인 계정과 클라우드 프로필 데이터를 영구 삭제합니다.',
    'sp_privacy_sub': '데이터 보호 방식 알아보기',
    'sp_privacy_body':
        'Recall은 덱, 카드 및 학습 기록을 기기 내에 저장합니다. 백업은 내보내기를 선택할 때만 공유됩니다. 설정한 프록시를 통해 AI 채점을 활성화한 경우 질문, 모범 답안 및 입력한 답안만 채점을 위해 해당 프록시로 전송됩니다. 민감한 정보는 입력하지 마세요. Recall은 학습 데이터를 판매하지 않습니다.',
    'sp_terms_sub': '이용약관 읽기',
    'sp_terms_body':
        'Recall은 학습 보조 도구입니다. AI 채점 결과는 참고용이며 최종 복습 평가는 사용자가 결정합니다. 가져오거나 공유하거나 외부 서비스로 전송하는 학습 자료에 대한 책임은 사용자에게 있습니다. 기기 변경이나 앱 삭제 전에는 반드시 백업을 저장하세요.',
    'sp_contact_sub': '피드백 또는 버그 신고 보내기',
    'sp_contact_dialog_title': '의견 보내기',
    'sp_contact_body':
        'WeRavens에 버그 신고나 의견을 보내시려면 앱 버전, 기기 모델, 스크린샷을 포함해 dev.weravens@gmail.com으로 문의해 주세요.',
    'sp_fb_title': 'WeRavens 문의 / 피드백',
    'sp_fb_subtitle': '버그 신고, 기능 제안 또는 계정 문의를 WeRavens 팀에 바로 전달하세요.',
    'sp_fb_cat_label': '카테고리',
    'sp_fb_cat_bug': '버그 신고',
    'sp_fb_cat_feature': '기능 제안',
    'sp_fb_cat_billing': 'Recall Pro 및 결제',
    'sp_fb_cat_other': '기타',
    'sp_fb_msg_label': '메시지 / 상세 내용',
    'sp_fb_msg_hint': '문제 상황, 재현 방법 또는 제안을 입력해 주세요...',
    'sp_fb_msg_short': '최소 10자 이상 입력해 주세요.',
    'sp_fb_email_label': '회신 이메일 (선택)',
    'sp_fb_email_hint': 'name@email.com',
    'sp_fb_attach_btn': '스크린샷 첨부 (선택)',
    'sp_fb_remove_img': '사진 삭제',
    'sp_fb_send_btn': '피드백 보내기',
    'sp_fb_sending': '전송 중...',
    'sp_fb_sent_ok': '감사합니다! WeRavens 팀에 피드백이 전달되었습니다.',
    'sp_fb_cooldown': '다시 보내려면 {sec}초 기다려 주세요.',
    'sp_fb_send_failed': '전송에 실패했습니다 ({err}). 다시 시도하거나 지원 이메일을 복사해 주세요.',
    'sp_fb_not_configured':
        '서버의 피드백 서비스가 아직 설정되지 않았습니다. dev.weravens@gmail.com으로 문의해 주세요.',
    'sp_fb_or_email': '또는 WeRavens 공식 지원 이메일:',
    'sp_fb_copy_email': '이메일 복사',
    'sp_fb_email_copied': '지원 이메일이 복사되었습니다: dev.weravens@gmail.com',
    'sp_export_sheet_title': '모든 데이터 내보내기',
    'sp_export_sheet_sub':
        '모든 덱에 사용할 백업 형식 또는 Anki 컬렉션 패키지를 선택하세요.',
    'sp_export_recall_title': '전체 백업 (.recall)',
    'sp_export_recall_sub': '모든 덱, 카드, 학습 일정 및 Recall 설정',
    'sp_export_colpkg_title': 'Anki 컬렉션 (.colpkg)',
    'sp_export_colpkg_sub': 'Anki와 호환되는 전체 덱 컬렉션 및 미디어',
    'sp_export_apkg_title': 'Anki 패키지 (.apkg)',
    'sp_export_apkg_sub': '표준 Anki 패키지로 묶인 모든 덱 및 카드',
    'sp_export_failed': '백업 내보내기 실패: {err}',
    'sp_sync_pro_only_sub':
        'Recall Pro 전용 — 여러 기기 간 덱과 카드 동기화',
    'sp_sync_ready_sub': '여러 기기 간 덱/카드 백업 및 병합',
    'sp_sync_last_time': '마지막 동기화: {date}',
    'sp_sync_pro_only_snack':
        '클라우드 동기화는 Recall Pro 사용자만 이용할 수 있습니다.',
    'sp_sync_progress': '덱, 카드 및 학습 기록을 클라우드와 동기화 중...',
    'sp_sync_done_merged':
        '동기화 완료! 클라우드에서 {n}장의 카드를 병합했습니다.',
    'sp_sync_done_clean':
        '클라우드 동기화 완료! 기기 데이터가 안전하게 저장되었습니다.',
    'sp_sync_failed': '클라우드 동기화 실패: {err}',
    'sp_file_unreadable': '파일을 읽을 수 없습니다.',
    'sp_import_success': '{n}장의 카드를 가져왔습니다.',
    'sp_backup_unreadable': '백업 파일을 읽을 수 없습니다.',
    'sp_delete_all_confirm_title': '모든 덱과 카드를 삭제할까요?',
    'sp_delete_all_confirm_body':
        '모든 덱, 카드, 태그, 학습 세션 및 복습 기록이 영구적으로 삭제됩니다. 앱 설정과 계정은 유지됩니다. 데이터를 보관하려면 먼저 백업을 내보내세요.',
    'sp_delete_all_btn': '모두 삭제',
    'sp_delete_all_done': '모든 학습 데이터가 삭제되었습니다.',
    'sp_delete_all_failed': '학습 데이터 삭제 실패: {err}',
    'sp_delete_account_confirm_title': '계정을 영구 삭제할까요?',
    'sp_delete_account_confirm_body':
        '로그인 계정, 클라우드 구독 상태 및 이 기기의 모든 덱, 카드, 학습 기록이 영구적으로 삭제되며 복구할 수 없습니다.',
    'sp_delete_account_btn': '계정 삭제',
    'sp_delete_account_done': '계정과 모든 데이터가 삭제되었습니다.',
    'sp_delete_account_reauth':
        '보안을 위해 먼저 로그아웃한 뒤 다시 로그인한 다음 계정을 삭제해 주세요.',
    'sp_delete_account_failed': '계정 삭제 실패: {err}',
    'sp_daily_goal_per_day': '하루 {n}장',
    'sp_daily_goal_max_hint': '보유한 전체 카드 수에 맞춰 최대 {n}장까지 설정할 수 있습니다.',
    'sp_logout': '로그아웃',
    'sp_logout_confirm_title': '계정에서 로그아웃할까요?',
    'sp_logout_confirm_body': '로컬 데이터는 이 기기에 그대로 유지됩니다.',
    'sp_pro_features_active': 'Recall Pro 기능 활성화됨',
    'sp_pro_features_active_sub': '모든 무제한 Pro 혜택이 열렸습니다',

    // Premium Upgrade Dialog
    'sp_pro_unsafe_env':
        '안전하지 않은 결제 환경 또는 결제 변조 앱이 감지되어 거래가 취소되었습니다.',
    'sp_pro_verify_failed':
        'Google Play 영수증 확인에 실패했거나 유효하지 않은 거래입니다.',
    'sp_pro_activated': '🎉 Recall Pro가 성공적으로 활성화되었습니다!',
    'sp_pro_purchase_failed': '구매 실패: {err}',
    'sp_common_error_unknown': '오류가 발생했습니다',
    'sp_pro_blocked_patcher':
        '구매 차단됨: 기기에서 결제 변조/패처 앱이 감지되었습니다.',
    'sp_pro_billing_unavailable':
        '이 기기에서는 Google Play 결제를 사용할 수 없습니다.',
    'sp_pro_products_unavailable':
        'Recall Pro 월간/연간 구독 상품이 아직 Play 스토어에 준비되지 않았습니다. 라이선스 코드를 사용하거나 나중에 다시 시도해 주세요.',
    'sp_pro_start_failed': '구매 시작 실패: {err}',
    'sp_pro_restored': 'Recall Pro 라이선스를 복원했습니다!',
    'sp_pro_restore_not_found': '이전 Recall Pro 구매 내역을 찾을 수 없습니다.',
    'sp_pro_restore_failed': '구매 복원 실패: {err}',
    'sp_pro_enter_code': '라이선스 코드를 입력해 주세요',
    'sp_pro_code_activated': '🎉 유효한 코드입니다! Recall Pro 계정이 활성화되었습니다.',
    'sp_pro_code_invalid': '유효하지 않거나 만료된 코드입니다',
    'sp_pro_code_verify_failed': '코드 확인 실패: {err}',
    'sp_pro_subtitle': '기억력과 학습 생산성을 제한 없이 높여 보세요',
    'sp_pro_code_hint': '예: RECALLPRO2026',
    'sp_pro_code_label': 'Pro 라이선스 코드',
    'sp_pro_activate_code_btn': '코드 활성화',

    // Auth Bottom Sheet
    'sp_auth_welcome': '환영합니다, {name}님!',
    'sp_auth_default_user': '학습자',
    'sp_auth_google_failed': 'Google 로그인 실패: {err}',
    'sp_auth_register_success': '계정이 생성되었습니다! Recall에 오신 것을 환영합니다.',
    'sp_auth_login_success': '{name} 계정으로 로그인했습니다!',
    'sp_auth_error_generic': '인증 오류가 발생했습니다.',
    'sp_auth_error_invalid_cred': '이메일 또는 비밀번호가 올바르지 않습니다.',
    'sp_auth_error_email_in_use':
        '이미 등록된 이메일입니다. 로그인을 선택해 주세요.',
    'sp_auth_error_weak_password': '비밀번호는 최소 6자 이상이어야 합니다.',
    'sp_auth_name_required': '이름을 입력해 주세요',
    'sp_auth_email_required': '이메일을 입력해 주세요',
    'sp_auth_email_invalid': '올바른 이메일 형식이 아닙니다',
    'sp_auth_password_min': '비밀번호는 6자 이상이어야 합니다',

    // Streak Freeze Sheet
    'sp_sf_buy_success': '{cost} EXP를 연속 보호권 1개로 교환했습니다!',
    'sp_sf_buy_full': '연속 보호권이 이미 가득 찼습니다 ({max}/{max}).',
    'sp_sf_buy_not_enough_xp':
        'EXP가 부족합니다! {cost} EXP가 필요합니다 (보유: {xp} EXP).',
    'sp_sf_sheet_sub': '바쁜 날에도 연속 기록을 지키고 학습 EXP를 교환하세요',
    'sp_sf_how_it_works_title': '연속 보호권 작동 방식',
    'sp_sf_how_it_works_body':
        '• 하루 복습을 빠뜨려도 연속 보호권 1개가 자동 사용되어 연속 기록이 유지됩니다.\n• 정기 복습, 자유 연습의 입력 모드 또는 주간 리그 보상으로 EXP를 얻을 수 있습니다.\n• 최대 {max}개까지 보관할 수 있습니다.',
    'sp_sf_history_title': '보호권으로 지킨 날짜 기록',

    // App Tutorial Sheet
    'sp_tut_c1_tab': '덱 & 카드',
    'sp_tut_c1_title': '1. 유연한 덱 & 카드 만들기',
    'sp_tut_c1_summary': '덱과 하위 덱으로 학습 자료를 깔끔하게 정리하세요.',
    'sp_tut_c1_s1': '덱 탭에서 "+ 새 덱"을 눌러 학습 주제를 만듭니다.',
    'sp_tut_c1_s2': '앞면과 뒷면에 텍스트, 여러 이미지, 음성 클립을 추가할 수 있습니다.',
    'sp_tut_c1_s3':
        '긴 노트가 있나요? AI 스마트 생성기나 CSV / .apkg / .recall 가져오기를 활용해 보세요.',
    'sp_tut_c1_tip': '팁: 텍스트 없이 이미지나 오디오만 있는 카드도 완벽하게 지원됩니다!',
    'sp_tut_c2_tab': '학습 & AI',
    'sp_tut_c2_title': '2. 능동 학습 & AI 채점',
    'sp_tut_c2_summary': '간격 반복(Spaced Repetition) 시스템으로 장기 기억을 강화하세요.',
    'sp_tut_c2_s1':
        '카드를 탭해 뒤집거나 입력 모드를 켜서 AI에게 즉각적인 채점을 받아 보세요.',
    'sp_tut_c2_s2':
        '기억한 정도에 따라 스와이프하거나 다시, 어려움, 보통, 쉬움 중 하나를 선택합니다.',
    'sp_tut_c2_s3':
        '외우기 힘든 카드는 AI 암기 팁(Mnemonic) 버튼으로 연상 고리를 만들 수 있습니다.',
    'sp_tut_c2_tip': '팁: AI 설명 언어는 선택한 앱 언어에 맞춰 자동으로 제공됩니다.',
    'sp_tut_c3_tab': '연속 기록 & EXP',
    'sp_tut_c3_title': '3. 일일 목표, EXP & 연속 보호권',
    'sp_tut_c3_summary': '연속 학습 기록이 끊길 걱정 없이 매일 꾸준히 공부하세요.',
    'sp_tut_c3_s1': '홈에서 일일 목표를 완료해 연속 기록을 늘리고 EXP를 모으세요.',
    'sp_tut_c3_s2':
        '프로필이나 리그의 🧊 아이콘을 눌러 500 EXP로 보호권 1개를 교환할 수 있습니다.',
    'sp_tut_c3_s3': '하루를 쉬더라도 연속 보호권이 자동으로 연속 기록을 지켜 줍니다.',
    'sp_tut_c3_tip': '팁: 연속 보호권은 한 번에 최대 5개까지 보유할 수 있습니다.',
    'sp_tut_c4_tab': '주간 리그',
    'sp_tut_c4_title': '4. 주간 리그 & AI 시험',
    'sp_tut_c4_summary':
        '매주 전 세계 학습자들과 전체 덱 종합 이해도 시험을 겨뤄 보세요.',
    'sp_tut_c4_s1':
        '월~금: 리그에 참가해 꾸준히 복습하고 준비 점수(최대 500점)를 모으며 활성 카드 5장 이상을 유지하세요.',
    'sp_tut_c4_s2':
        '토~일 15:30: 학습 중인 카드에서 생성된 온라인 AI 시험 20문제를 풀어 보세요.',
    'sp_tut_c4_s3':
        '일요일 16:00: 최종 점수와 순위가 공개됩니다! 16:00 전까지는 순위가 무작위로 가려집니다.',
    'sp_tut_c4_tip':
        '팁: 리그에서 다른 참가자를 탭하면 배지, 맞대결 기록을 보고 응원을 보낼 수 있습니다!',
    'sp_tut_c5_tab': '프로필 & 언어',
    'sp_tut_c5_title': '5. 글로벌 프로필, 국기 & 8개 언어',
    'sp_tut_c5_summary': '나만의 학습 캐릭터, 국기, 인터페이스 언어를 설정하세요.',
    'sp_tut_c5_s1':
        '프로필 → 공개 프로필 수정에서 분야 캐릭터와 국가 국기를 선택할 수 있습니다.',
    'sp_tut_c5_s2':
        '설정 → 앱 언어에서 언제든 8개 지원 언어 중 하나로 전환할 수 있습니다.',
    'sp_tut_c5_s3':
        '"국가 및 언어 자동 감지"를 사용하면 기기 설정에 맞춰 한 번에 적용됩니다.',
    'sp_tut_c5_tip':
        '팁: 다른 기기에서 진행 상황을 이어가려면 설정의 클라우드 동기화를 활용하세요.',

    // Rewarded Ad Dialog
    'sp_ad_loading': '보상형 광고를 불러오는 중...',
    'sp_ad_dialog_title': '보상형 광고 (+{n} AI 할당량)',
    'sp_ad_promo_title': 'Recall Pro — 무제한 학습',
    'sp_ad_promo_body':
        'Recall Pro로 업그레이드하면 멀티 기기 클라우드 동기화, 하루 50회 AI 할당량, 광고 제거 혜택을 누릴 수 있습니다.',
    'sp_ad_done_hint':
        '광고 시청이 끝났습니다! 아래 버튼을 눌러 +{n} AI 할당량을 받으세요.',
    'sp_ad_wait_hint':
        '+{n} AI 할당량을 받으려면 {sec}초만 기다려 주세요 (건너뛸 수 없음)...',
    'sp_ad_claim_btn': '완료 및 +{n} AI 할당량 받기',
    'sp_ad_running_btn': '광고 재생 중... ({sec}초)',

    // Main Navigation Shell
    'sp_quick_notes_title': '빠른 메모',
    'sp_quick_notes_desc': '다른 앱에서 공유된 즉시 생성 카드',

    // Dashboard
    'sp_due_badge': '{n}개 예정',

    // Notifications, AI Service & Cloud Sync
    'sp_notif_daily_title': '플래시카드 복습 시간입니다',
    'sp_notif_daily_body': '몇 분만 투자해 기억을 선명하게 유지하세요.',
    'sp_notif_channel_name': '학습 알림',
    'sp_notif_channel_desc': 'Recall 플래시카드 복습 알림',
    'sp_notif_test_title': '🔔 Recall 알림이 정상 작동합니다!',
    'sp_notif_test_body': '학습 알림이 활성화되어 매일 복습 일정을 알려드립니다.',
    'sp_ai_err_401': '이 AI 기능을 사용하려면 먼저 로그인해 주세요! (401)',
    'sp_ai_err_403': 'AI 서버에서 접근을 거부했습니다 (403).',
    'sp_ai_err_404': 'AI 서비스를 찾을 수 없습니다 (404).',
    'sp_ai_err_429': 'AI 요청 한도(429)에 도달했습니다. 잠시 후 다시 시도하세요.',
    'sp_ai_err_400': 'AI 서버에서 요청을 거부했습니다 (400).',
    'sp_ai_err_code': 'AI 서버가 상태 코드 {code}을(를) 반환했습니다.',
    'sp_ai_err_not_configured':
        '서버/클라우드에 AI 서비스가 구성되지 않았습니다. 오프라인 카드 생성은 일반 생성기를 이용해 주세요.',
    'sp_ai_err_empty_extract':
        '텍스트에서 플래시카드를 생성하지 못했습니다. 내용을 더 명확히 하거나 일반 생성기를 사용해 보세요.',
    'sp_ai_err_connect':
        'AI 서비스에 연결하지 못했습니다. 인터넷 연결 또는 서버 설정을 확인하세요 ({err}).',
    'sp_ai_test_empty': '먼저 AI 자격 증명을 입력해 주세요.',
    'sp_ai_test_invalid': 'AI 자격 증명 형식이 올바르지 않습니다.',
    'sp_ai_test_ok': 'AI 서비스에 연결되었습니다! 사용할 준비가 되었습니다.',
    'sp_ai_test_fail': 'AI 서버에 연결하지 못했습니다. 인터넷 연결을 확인하세요 ({err}).',
    'sp_ai_mnemonic_fallback':
        '💡 연상 팁: "{answer}"의 발음을 "{question}"의 독특한 장면과 연결해 머릿속에 강렬하고 재미있는 이미지를 떠올려 보세요!',
    'sp_ai_parse_ok': '답변이 핵심적으로 올바릅니다.',
    'sp_ai_parse_wrong': '답변이 아직 정확하지 않습니다.',
    'sp_ai_eval_unconfigured': 'AI가 구성되지 않았습니다',
    'sp_ai_parse_err_fmt': 'AI 응답 형식({model})을 읽을 수 없습니다.',
    'sp_ai_fb_quota_match':
        '일일 AI 할당량이 소진되었습니다(로컬 모드). 단어 유사도를 기준으로 일치하는 것으로 보입니다.',
    'sp_ai_fb_quota_miss':
        '일일 AI 할당량이 소진되었습니다(로컬 모드). 정답과 비교해 보세요.',
    'sp_ai_fb_unconf_match':
        'AI 채점이 구성되지 않았습니다. 단어 유사도를 기준으로 일치하는 것으로 보입니다.',
    'sp_ai_fb_unconf_miss':
        'AI 채점이 구성되지 않았습니다. 정답과 비교해 보세요.',
    'sp_ai_fb_err_match': '{reason} (로컬 모드: 답변이 일치하는 것으로 보입니다).',
    'sp_ai_fb_err_miss': '{reason} API 키를 확인하거나 직접 비교해 보세요.',
    'sp_ai_fb_offline_match':
        'AI 연결을 사용할 수 없습니다. 단어 유사도를 기준으로 일치하는 것으로 보입니다.',
    'sp_ai_fb_offline_miss':
        'AI 연결을 사용할 수 없습니다. 정답과 비교해 보세요.',
    'sp_ai_exam_fb_empty':
        '답변이 비어 있습니다. 포기하지 말고 이 자료를 복습해 다음 주에는 더 잘 준비해 보세요!',
    'sp_ai_exam_fb_great':
        '훌륭합니다! 핵심 개념과 매우 잘 부합하는 답변입니다. 학습 열정을 계속 유지하세요!',
    'sp_ai_exam_fb_good':
        '좋습니다! 주요 키워드가 정확합니다. 세부 내용을 조금만 보완하면 완벽해집니다!',
    'sp_ai_exam_fb_effort':
        '답변하려는 노력이 좋습니다! 이 카드의 핵심 노트를 다시 확인해 개념을 다듬어 보세요.',
    'sp_ai_exam_fb_short':
        '답변이 너무 짧거나 핵심에서 벗어났습니다. 이 덱을 천천히 다시 복습해 보세요!',
    'sp_cloud_sync_pro_only':
        '클라우드 동기화는 Recall Pro 구독자 전용 기능입니다.',
  },
  'ar': {
    // Settings Screen
    'sp_algo_sm2_selected': 'تم اختيار خوارزمية SM-2',
    'sp_algo_fsrs_selected': 'تم اختيار خوارزمية FSRS',
    'sp_reminder_active_at': 'نشط يوميًا الساعة {time}',
    'sp_notif_perm_required': 'إذن الإشعارات مطلوب لتفعيل التذكير.',
    'sp_reminder_scheduled': 'تم جدولة تذكير الدراسة الساعة {time}',
    'sp_reminder_disabled': 'تم إيقاف تذكير الدراسة',
    'sp_reminder_time_label': 'وقت التذكير: {time}',
    'sp_test_notif_btn': 'تجربة الإشعار الآن',
    'sp_notif_denied_settings':
        'تم رفض إذن الإشعارات. يرجى تفعيله من إعدادات الجهاز.',
    'sp_test_notif_sent': 'تم إرسال إشعار تجريبي! تحقق من لوحة الإشعارات.',
    'sp_test_notif_failed': 'فشل إرسال الإشعار: {err}',
    'sp_reminder_time_updated': 'تم ضبط التذكير على الساعة {time}',
    'sp_locale_detected': 'تم ضبط اللغة والمنطقة: {flag} {name} ({country})',
    'sp_language_changed': 'تم تغيير اللغة إلى {lang}',
    'sp_ai_quota_added': 'تمت إضافة +{n} إلى حصة الذكاء الاصطناعي بنجاح!',
    'sp_export_all_sub':
        'احفظ جميع المجموعات في ملفات .recall أو .colpkg أو .apkg',
    'sp_import_backup_sub': 'دمج المجموعات والبطاقات والوسوم وسجل المراجعة',
    'sp_delete_all_sub':
        'حذف البطاقات والمجموعات والوسوم وسجل المراجعة. تبقى الإعدادات محفوظة.',
    'sp_delete_account_sub':
        'حذف حساب تسجيل الدخول وبيانات الملف السحابي نهائيًا.',
    'sp_privacy_sub': 'تعرّف على كيفية حمايتنا لبياناتك',
    'sp_privacy_body':
        'يحتفظ Recall بالمجموعات والبطاقات وسجل التعلم على جهازك. لا تتم مشاركة النسخ الاحتياطية إلا عند اختيار التصدير. عند تفعيل التقييم بالذكاء الاصطناعي عبر الوكيل الذي تضبطه، يُرسل السؤال والإجابة المرجعية وإجابتك المكتوبة للتقييم فقط. لا تدخل بيانات حساسة. لا يبيع Recall بيانات تعلمك.',
    'sp_terms_sub': 'اقرأ شروط الخدمة الخاصة بنا',
    'sp_terms_body':
        'Recall أداة مساعدة للتعلم. نتائج التقييم بالذكاء الاصطناعي استرشادية ويظل تقييم المراجعة النهائي قرارك. أنت مسؤول عن المواد التي تستوردها أو تشاركها أو ترسلها لخدمات خارجية. احرص دائمًا على أخذ نسخة احتياطية قبل تغيير الجهاز أو حذف التطبيق.',
    'sp_contact_sub': 'أرسل ملاحظاتك أو أبلغ عن خطأ',
    'sp_contact_dialog_title': 'إرسال ملاحظات',
    'sp_contact_body':
        'لإرسال تقارير الأخطاء أو الملاحظات إلى WeRavens، تواصل عبر dev.weravens@gmail.com مع إرفاق إصدار التطبيق ونوع الجهاز ولقطات الشاشة عند الحاجة.',
    'sp_fb_title': 'تواصل مع WeRavens / الملاحظات',
    'sp_fb_subtitle': 'أبلغ عن الأخطاء أو اقترح ميزات جديدة مباشرة إلى فريق WeRavens.',
    'sp_fb_cat_label': 'الفئة',
    'sp_fb_cat_bug': 'تقرير خطأ',
    'sp_fb_cat_feature': 'اقتراح ميزة',
    'sp_fb_cat_billing': 'Recall Pro والدفع',
    'sp_fb_cat_other': 'أخرى',
    'sp_fb_msg_label': 'الرسالة / تفاصيل الملاحظة',
    'sp_fb_msg_hint': 'اشرح المشكلة أو خطوات التكرار أو فكرتك...',
    'sp_fb_msg_short': 'يرجى كتابة 10 أحرف على الأقل.',
    'sp_fb_email_label': 'بريد الرد (اختياري)',
    'sp_fb_email_hint': 'name@email.com',
    'sp_fb_attach_btn': 'إرفاق لقطة شاشة (اختياري)',
    'sp_fb_remove_img': 'إزالة الصورة',
    'sp_fb_send_btn': 'إرسال الملاحظات',
    'sp_fb_sending': 'جارٍ الإرسال...',
    'sp_fb_sent_ok': 'شكرًا لك! تم إرسال ملاحظاتك إلى فريق WeRavens.',
    'sp_fb_cooldown': 'يرجى الانتظار {sec} ثانية قبل إرسال ملاحظة أخرى.',
    'sp_fb_send_failed': 'تعذر الإرسال ({err}). حاول مجددًا أو انسخ بريد الدعم.',
    'sp_fb_not_configured':
        'خدمة الملاحظات غير مفعّلة على الخادم بعد. يرجى التواصل عبر dev.weravens@gmail.com.',
    'sp_fb_or_email': 'أو تواصل عبر البريد الرسمي لـ WeRavens:',
    'sp_fb_copy_email': 'نسخ البريد',
    'sp_fb_email_copied': 'تم نسخ بريد الدعم: dev.weravens@gmail.com',
    'sp_export_sheet_title': 'تصدير جميع البيانات',
    'sp_export_sheet_sub':
        'اختر صيغة النسخ الاحتياطي أو حزمة Anki لجميع مجموعاتك.',
    'sp_export_recall_title': 'نسخة احتياطية كاملة (.recall)',
    'sp_export_recall_sub':
        'جميع المجموعات والبطاقات وجداول الدراسة وإعدادات Recall',
    'sp_export_colpkg_title': 'مجموعة Anki (.colpkg)',
    'sp_export_colpkg_sub': 'كامل المجموعات والوسائط المتوافقة مع Anki',
    'sp_export_apkg_title': 'حزمة Anki (.apkg)',
    'sp_export_apkg_sub': 'جميع المجموعات والبطاقات في حزمة Anki قياسية',
    'sp_export_failed': 'فشل تصدير النسخة الاحتياطية: {err}',
    'sp_sync_pro_only_sub':
        'حصري لمستخدمي Recall Pro — زامن المجموعات والبطاقات عبر الأجهزة',
    'sp_sync_ready_sub': 'نسخ احتياطي ودمج للمجموعات والبطاقات عبر الأجهزة',
    'sp_sync_last_time': 'آخر مزامنة: {date}',
    'sp_sync_pro_only_snack':
        'المزامنة السحابية متاحة فقط لمستخدمي Recall Pro.',
    'sp_sync_progress': 'جارٍ مزامنة المجموعات والبطاقات والسجل مع السحابة...',
    'sp_sync_done_merged': 'تمت المزامنة! تم دمج {n} بطاقة من السحابة.',
    'sp_sync_done_clean': 'اكتملت المزامنة السحابية! بيانات جهازك محدثة وآمنة.',
    'sp_sync_failed': 'فشلت المزامنة السحابية: {err}',
    'sp_file_unreadable': 'تعذر قراءة الملف.',
    'sp_import_success': 'تم استيراد {n} بطاقة بنجاح.',
    'sp_backup_unreadable': 'تعذر قراءة ملف النسخة الاحتياطية.',
    'sp_delete_all_confirm_title': 'حذف جميع المجموعات والبطاقات؟',
    'sp_delete_all_confirm_body':
        'سيتم حذف جميع المجموعات والبطاقات والوسوم وجلسات الدراسة وسجل المراجعة نهائيًا. ستظل إعدادات التطبيق وحسابك محفوظة. صدّر نسخة احتياطية أولاً إذا أردت الاحتفاظ ببياناتك.',
    'sp_delete_all_btn': 'حذف الكل',
    'sp_delete_all_done': 'تم حذف جميع بيانات التعلم.',
    'sp_delete_all_failed': 'فشل حذف بيانات التعلم: {err}',
    'sp_delete_account_confirm_title': 'حذف الحساب نهائيًا؟',
    'sp_delete_account_confirm_body':
        'سيتم حذف حساب الدخول وحالة الاشتراك السحابي وجميع المجموعات والبطاقات وسجل الدراسة على هذا الجهاز نهائيًا ولا يمكن استعادتها.',
    'sp_delete_account_btn': 'حذف الحساب',
    'sp_delete_account_done': 'تم حذف الحساب وجميع البيانات بنجاح.',
    'sp_delete_account_reauth':
        'لأغراض الأمان، يرجى تسجيل الخروج ثم تسجيل الدخول مجددًا قبل حذف الحساب.',
    'sp_delete_account_failed': 'فشل حذف الحساب: {err}',
    'sp_daily_goal_per_day': '{n} بطاقة يوميًا',
    'sp_daily_goal_max_hint':
        'الحد الأقصى {n} بطاقة وفقًا لإجمالي البطاقات المتاحة.',
    'sp_logout': 'تسجيل الخروج',
    'sp_logout_confirm_title': 'تسجيل الخروج من الحساب؟',
    'sp_logout_confirm_body': 'ستبقى بياناتك المحلية محفوظة على هذا الجهاز.',
    'sp_pro_features_active': 'مزايا Recall Pro مفعّلة',
    'sp_pro_features_active_sub': 'تم فتح جميع مزايا Pro بلا حدود',

    // Premium Upgrade Dialog
    'sp_pro_unsafe_env':
        'بيئة الشراء غير آمنة أو تم رصد أداة تعديل للفوترة. تم إلغاء المعاملة.',
    'sp_pro_verify_failed':
        'فشل التحقق من إيصال Google Play أو المعاملة غير صالحة.',
    'sp_pro_activated': '🎉 تم تفعيل Recall Pro بنجاح!',
    'sp_pro_purchase_failed': 'فشل الشراء: {err}',
    'sp_common_error_unknown': 'حدث خطأ',
    'sp_pro_blocked_patcher':
        'تم حظر الشراء: تم رصد تطبيق تعديل فوترة على هذا الجهاز.',
    'sp_pro_billing_unavailable':
        'خدمة الفوترة من Google Play غير متوفرة على هذا الجهاز.',
    'sp_pro_products_unavailable':
        'خطط اشتراك Recall Pro الشهرية/السنوية غير متوفرة حاليًا على Play Store. استخدم رمز الترخيص أو حاول لاحقًا.',
    'sp_pro_start_failed': 'فشل بدء عملية الشراء: {err}',
    'sp_pro_restored': 'تمت استعادة ترخيص Recall Pro بنجاح!',
    'sp_pro_restore_not_found': 'لم يتم العثور على مشتريات سابقة لـ Recall Pro.',
    'sp_pro_restore_failed': 'فشلت استعادة المشتريات: {err}',
    'sp_pro_enter_code': 'أدخل رمز الترخيص',
    'sp_pro_code_activated': '🎉 الرمز صالح! حساب Recall Pro الخاص بك مفعّل الآن.',
    'sp_pro_code_invalid': 'الرمز غير صالح أو منتهي الصلاحية',
    'sp_pro_code_verify_failed': 'فشل التحقق من الرمز: {err}',
    'sp_pro_subtitle': 'عزز قدرتك على الحفظ وإنتاجية التعلم بلا قيود',
    'sp_pro_code_hint': 'مثال: RECALLPRO2026',
    'sp_pro_code_label': 'رمز ترخيص Pro',
    'sp_pro_activate_code_btn': 'تفعيل الرمز',

    // Auth Bottom Sheet
    'sp_auth_welcome': 'مرحبًا، {name}!',
    'sp_auth_default_user': 'متعلم',
    'sp_auth_google_failed': 'فشل تسجيل الدخول عبر Google: {err}',
    'sp_auth_register_success': 'تم إنشاء الحساب بنجاح! مرحبًا بك في Recall.',
    'sp_auth_login_success': 'تم تسجيل الدخول باسم {name}!',
    'sp_auth_error_generic': 'حدث خطأ في المصادقة.',
    'sp_auth_error_invalid_cred': 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
    'sp_auth_error_email_in_use':
        'هذا البريد مسجل بالفعل. يرجى اختيار تسجيل الدخول.',
    'sp_auth_error_weak_password': 'كلمة المرور يجب أن تكون 6 أحرف على الأقل.',
    'sp_auth_name_required': 'الاسم لا يمكن أن يكون فارغًا',
    'sp_auth_email_required': 'البريد الإلكتروني مطلوب',
    'sp_auth_email_invalid': 'صيغة البريد الإلكتروني غير صالحة',
    'sp_auth_password_min': 'كلمة المرور يجب أن تكون 6 أحرف على الأقل',

    // Streak Freeze Sheet
    'sp_sf_buy_success': 'تم استبدال {cost} EXP بدرع تجميد سلسلة واحد بنجاح!',
    'sp_sf_buy_full': 'سعة تجميد السلسلة ممتلئة بالفعل ({max}/{max}).',
    'sp_sf_buy_not_enough_xp':
        'نقاط EXP غير كافية! تحتاج إلى {cost} EXP (المتوفر: {xp} EXP).',
    'sp_sf_sheet_sub': 'احمِ سلسلتك في الأيام المزدحمة أو استبدل نقاط EXP',
    'sp_sf_how_it_works_title': 'كيف يعمل تجميد السلسلة',
    'sp_sf_how_it_works_body':
        '• إذا فاتك يوم واحد دون مراجعة، يُستخدم تجميد سلسلة واحد تلقائيًا للحفاظ على سلسلتك.\n• اكسب نقاط EXP من جلسات المراجعة المجدولة، أو وضع الكتابة في التدريب الحر، أو جوائز الدوري الأسبوعي.\n• الحد الأقصى للتخزين هو {max} تجميدات.',
    'sp_sf_history_title': 'الأيام التي أنقذها تجميد السلسلة',

    // App Tutorial Sheet
    'sp_tut_c1_tab': 'المجموعات والبطاقات',
    'sp_tut_c1_title': '1. أنشئ مجموعات وبطاقات مرنة',
    'sp_tut_c1_summary':
        'نظّم موادك الدراسية في مجموعات ومجموعات فرعية مرتبة.',
    'sp_tut_c1_s1':
        'افتح تبويب المجموعات واضغط على "+ مجموعة جديدة" لإنشاء موضوع دراسة.',
    'sp_tut_c1_s2':
        'أضف البطاقات في الوجه الأمامي والخلفي باستخدام النصوص أو عدة صور أو مقاطع صوتية.',
    'sp_tut_c1_s3':
        'هل لديك ملاحظات طويلة؟ استخدم المولّد الذكي AI أو استورد ملفات CSV / .apkg / .recall.',
    'sp_tut_c1_tip':
        'نصيحة: البطاقات التي تحتوي على صور أو صوت فقط مدعومة بالكامل دون نص!',
    'sp_tut_c2_tab': 'الدراسة وAI',
    'sp_tut_c2_title': '2. الدراسة النشطة والتقييم بالذكاء الاصطناعي',
    'sp_tut_c2_summary':
        'قوِّ ذاكرتك طويلة المدى بنظام التكرار المتباعد المجدول.',
    'sp_tut_c2_s1':
        'اضغط على البطاقة لقلبها أو فعّل وضع كتابة الإجابة للحصول على تقييم فوري من AI.',
    'sp_tut_c2_s2':
        'اسحب أو قيّم إجابتك بـ إعادة أو صعب أو جيد أو سهل حسب درجة تذكرك.',
    'sp_tut_c2_s3':
        'تحتاج مساعدة في الحفظ؟ اضغط على حيلة التذكر (Mnemonic AI) لابتكار رابط ذهني.',
    'sp_tut_c2_tip':
        'نصيحة: يتكيّف الذكاء الاصطناعي تلقائيًا مع لغة التطبيق التي تختارها.',
    'sp_tut_c3_tab': 'السلسلة وEXP',
    'sp_tut_c3_title': '3. الهدف اليومي، EXP ودرع السلسلة',
    'sp_tut_c3_summary':
        'حافظ على استمرارية التعلم يوميًا دون قلق من انقطاع السلسلة.',
    'sp_tut_c3_s1':
        'أكمل هدف البطاقات اليومي في الرئيسية لزيادة السلسلة وجمع نقاط EXP.',
    'sp_tut_c3_s2':
        'افتح أيقونة 🧊 درع السلسلة في الملف الشخصي أو الدوري لاستبدال 500 EXP بدرع واحد.',
    'sp_tut_c3_s3':
        'يحمي الدرع سلسلتك تلقائيًا إذا تغيبت عن الدراسة ليوم واحد.',
    'sp_tut_c3_tip':
        'نصيحة: يمكنك الاحتفاظ بحد أقصى 5 دروع سلسلة في نفس الوقت.',
    'sp_tut_c4_tab': 'الدوري الأسبوعي',
    'sp_tut_c4_title': '4. الدوري الأسبوعي واختبار AI',
    'sp_tut_c4_summary':
        'تحدَّ فهمك عبر المجموعات مع متعلمين من مختلف الدول كل أسبوع.',
    'sp_tut_c4_s1':
        'الإثنين–الجمعة: انضم للدوري واجمع حتى 500 نقطة تحضير بالمراجعة المنتظمة مع وجود 5 بطاقات نشطة على الأقل.',
    'sp_tut_c4_s2':
        'السبت–الأحد 15:30: خض اختبار AI من 20 سؤالاً عبر الإنترنت من بطاقاتك النشطة.',
    'sp_tut_c4_s3':
        'الأحد 16:00: تُكشف النتائج والترتيب النهائي! قبل 16:00 يبقى الترتيب عشوائيًا ومخفيًا.',
    'sp_tut_c4_tip':
        'نصيحة: اضغط على ملف أي مشارك في الدوري لعرض الشارات والمقارنة وإرسال التشجيع!',
    'sp_tut_c5_tab': 'الملف واللغات',
    'sp_tut_c5_title': '5. الملف العالمي، الأعلام و8 لغات',
    'sp_tut_c5_summary':
        'خصّص شخصيتك الدراسية وعلم بلدك واستخدم Recall بـ 8 لغات.',
    'sp_tut_c5_s1':
        'انتقل إلى الملف الشخصي ← تعديل الملف العام لاختيار شخصية مجالك وعلم الدولة.',
    'sp_tut_c5_s2':
        'انتقل إلى الإعدادات ← لغة التطبيق للتبديل بين 8 لغات في أي وقت.',
    'sp_tut_c5_s3':
        'استخدم "تحديد الدولة واللغة تلقائيًا" للمطابقة مع إعدادات جهازك بنقرة واحدة.',
    'sp_tut_c5_tip':
        'نصيحة: استخدم المزامنة السحابية في الإعدادات للنسخ الاحتياطي والاستعادة عبر الأجهزة.',

    // Rewarded Ad Dialog
    'sp_ad_loading': 'جارٍ تحميل إعلان المكافأة...',
    'sp_ad_dialog_title': 'إعلان مكافأة (+{n} حصة AI)',
    'sp_ad_promo_title': 'Recall Pro — تعلّم بلا حدود',
    'sp_ad_promo_body':
        'قم بالترقية إلى Recall Pro للحصول على المزامنة السحابية عبر الأجهزة، وحصة AI يومية أكبر (50 مرة/يوم)، وتجربة خالية من الإعلانات.',
    'sp_ad_done_hint':
        'انتهى الإعلان! اضغط على الزر أدناه للمطالبة بـ +{n} حصة AI.',
    'sp_ad_wait_hint':
        'انتظر {sec} ثانية أخرى (لا يمكن التخطي) للحصول على +{n} حصة AI...',
    'sp_ad_claim_btn': 'إنهاء والمطالبة بـ +{n} حصة AI',
    'sp_ad_running_btn': 'الإعلان قيد التشغيل... ({sec} ث)',

    // Main Navigation Shell
    'sp_quick_notes_title': 'ملاحظات سريعة',
    'sp_quick_notes_desc': 'بطاقات فورية تم التقاطها من تطبيقات أخرى',

    // Dashboard
    'sp_due_badge': '{n} مستحقة',

    // Notifications, AI Service & Cloud Sync
    'sp_notif_daily_title': 'حان وقت مراجعة البطاقات',
    'sp_notif_daily_body': 'خصص بضع دقائق للحفاظ على قوة ذاكرتك.',
    'sp_notif_channel_name': 'تذكيرات الدراسة',
    'sp_notif_channel_desc': 'تذكيرات مراجعة بطاقات Recall',
    'sp_notif_test_title': '🔔 إشعارات Recall تعمل بنجاح!',
    'sp_notif_test_body': 'تذكيرات الدراسة نشطة وجاهزة لتنبيهك بموعد المراجعة اليومي.',
    'sp_ai_err_401': 'يرجى تسجيل الدخول أولًا لاستخدام ميزة الذكاء الاصطناعي! (401)',
    'sp_ai_err_403': 'تم رفض الوصول من خادم الذكاء الاصطناعي (403).',
    'sp_ai_err_404': 'لم يتم العثور على خدمة الذكاء الاصطناعي (404).',
    'sp_ai_err_429': 'تم بلوغ حد طلبات الذكاء الاصطناعي (429). انتظر قليلًا ثم أعد المحاولة.',
    'sp_ai_err_400': 'رفض خادم الذكاء الاصطناعي الطلب (400).',
    'sp_ai_err_code': 'أعاد خادم الذكاء الاصطناعي الرمز {code}.',
    'sp_ai_err_not_configured':
        'خدمة الذكاء الاصطناعي غير مهيأة على الخادم/السحابة. يرجى استخدام المولّد العادي لإنشاء البطاقات دون إنترنت.',
    'sp_ai_err_empty_extract':
        'لم ينتج الذكاء الاصطناعي بطاقات من هذا النص. حاول توضيح المادة أو استخدام المولّد العادي.',
    'sp_ai_err_connect':
        'تعذر الاتصال بخدمة الذكاء الاصطناعي. تحقق من الإنترنت أو إعدادات الخادم ({err}).',
    'sp_ai_test_empty': 'يرجى إدخال بيانات اعتماد الذكاء الاصطناعي أولًا.',
    'sp_ai_test_invalid': 'تنسيق بيانات اعتماد الذكاء الاصطناعي غير صالح.',
    'sp_ai_test_ok': 'تم الاتصال بخدمة الذكاء الاصطناعي! الاتصال نشط وجاهز للاستخدام.',
    'sp_ai_test_fail': 'تعذر الاتصال بخادم الذكاء الاصطناعي. تحقق من اتصالك بالإنترنت ({err}).',
    'sp_ai_mnemonic_fallback':
        '💡 حيلة ربط ذهنية: اربط نطق "{answer}" بموقف طريف أو لافت في "{question}". تخيّل صورة بصرية واضحة لتثبيتها بسهولة في ذاكرتك!',
    'sp_ai_parse_ok': 'إجابتك صحيحة من حيث الجوهر.',
    'sp_ai_parse_wrong': 'الإجابة غير دقيقة بعد.',
    'sp_ai_eval_unconfigured': 'الذكاء الاصطناعي غير مهيأ',
    'sp_ai_parse_err_fmt': 'تعذرت قراءة تنسيق استجابة الذكاء الاصطناعي ({model}).',
    'sp_ai_fb_quota_match':
        'انتهت حصة الذكاء الاصطناعي اليومية (الوضع المحلي)؛ تبدو الإجابة متطابقة بناءً على تشابه الكلمات.',
    'sp_ai_fb_quota_miss':
        'انتهت حصة الذكاء الاصطناعي اليومية (الوضع المحلي). يرجى المقارنة مع الإجابة النموذجية.',
    'sp_ai_fb_unconf_match':
        'تقييم الذكاء الاصطناعي غير مهيأ؛ تبدو الإجابة متطابقة بناءً على تشابه الكلمات.',
    'sp_ai_fb_unconf_miss':
        'تقييم الذكاء الاصطناعي غير مهيأ. يرجى المقارنة مع الإجابة النموذجية.',
    'sp_ai_fb_err_match': '{reason} (الوضع المحلي: تبدو الإجابة متطابقة).',
    'sp_ai_fb_err_miss': '{reason} يرجى التحقق من مفتاح API أو المقارنة يدويًا.',
    'sp_ai_fb_offline_match':
        'اتصال الذكاء الاصطناعي غير متاح؛ تبدو الإجابة متطابقة بناءً على تشابه الكلمات.',
    'sp_ai_fb_offline_miss':
        'اتصال الذكاء الاصطناعي غير متاح. يرجى المقارنة مع الإجابة النموذجية.',
    'sp_ai_exam_fb_empty':
        'لم يتم إدخال إجابة. لا تستسلم، راجع هذه المادة لتكون أكثر استعدادًا الأسبوع القادم!',
    'sp_ai_exam_fb_great':
        'رائع! إجابتك دقيقة ووثيقة الصلة بالمفهوم الأساسي. واصل هذا الحماس!',
    'sp_ai_exam_fb_good':
        'أحسنت! بعض الكلمات المفتاحية صحيحة. أضف قليلًا من التفاصيل لتصبح إجابتك مثالية!',
    'sp_ai_exam_fb_effort':
        'جهدك في الإجابة يستحق التقدير! راجع الملاحظات الأساسية لهذه البطاقة لصقل المفهوم.',
    'sp_ai_exam_fb_short':
        'الإجابة قصيرة جدًا أو غير دقيقة. هيا نراجع هذه المجموعة بهدوء!',
    'sp_cloud_sync_pro_only':
        'المزامنة السحابية متاحة فقط لمشتركي Recall Pro.',
  },
  'zh': {
    // Settings Screen
    'sp_algo_sm2_selected': '已选择 SM-2 算法',
    'sp_algo_fsrs_selected': '已选择 FSRS 算法',
    'sp_reminder_active_at': '每天 {time} 开启提醒',
    'sp_notif_perm_required': '开启学习提醒需要通知权限。',
    'sp_reminder_scheduled': '已安排每天 {time} 发送学习提醒',
    'sp_reminder_disabled': '已关闭学习提醒',
    'sp_reminder_time_label': '提醒时间: {time}',
    'sp_test_notif_btn': '立即测试通知',
    'sp_notif_denied_settings': '通知权限已被拒绝，请在设备系统设置中开启权限。',
    'sp_test_notif_sent': '测试通知已发送！请查看手机通知栏。',
    'sp_test_notif_failed': '发送通知失败: {err}',
    'sp_reminder_time_updated': '提醒已设于 {time}',
    'sp_locale_detected': '已同步语言与地区: {flag} {name} ({country})',
    'sp_language_changed': '界面语言已切换为 {lang}',
    'sp_ai_quota_added': '已成功增加 +{n} 次 AI 额度！',
    'sp_export_all_sub': '将所有牌组保存为 .recall、.colpkg 或 .apkg 文件',
    'sp_import_backup_sub': '合并牌组、卡片、标签与复习记录',
    'sp_delete_all_sub': '删除卡片、牌组、标签与复习记录，应用设置将保留。',
    'sp_delete_account_sub': '永久删除登录账号及云端个人资料数据。',
    'sp_privacy_sub': '了解我们如何保护你的数据',
    'sp_privacy_body':
        'Recall 将你的牌组、卡片和学习记录保存在本地设备中。仅当你主动选择导出时才会分享备份。如果你通过自行配置的代理启用了 AI 评分，问题、参考答案和你的作答将仅用于评分并发送至该代理。请勿输入敏感隐私信息。Recall 不会出售你的学习数据。',
    'sp_terms_sub': '阅读服务条款',
    'sp_terms_body':
        'Recall 是一款辅助学习工具。AI 评分结果仅供参考，最终复习评级由用户自行决定。你需对导入、分享或发送至第三方服务的内容负责。更换设备或卸载应用前，请务必先导出备份。',
    'sp_contact_sub': '发送反馈或错误报告',
    'sp_contact_dialog_title': '发送反馈',
    'sp_contact_body':
        '如需向 WeRavens 反馈问题或建议，请联系 dev.weravens@gmail.com，并附上应用版本、设备型号及必要截图。',
    'sp_fb_title': '联系 WeRavens / 意见反馈',
    'sp_fb_subtitle': '直接向 WeRavens 团队报告漏洞、提交功能建议或账户问题。',
    'sp_fb_cat_label': '反馈类型',
    'sp_fb_cat_bug': '错误报告',
    'sp_fb_cat_feature': '功能建议',
    'sp_fb_cat_billing': 'Recall Pro 与购买',
    'sp_fb_cat_other': '其他',
    'sp_fb_msg_label': '反馈内容 / 详情',
    'sp_fb_msg_hint': '请描述遇到的问题、复现步骤或您的建议...',
    'sp_fb_msg_short': '请至少输入 10 个字符。',
    'sp_fb_email_label': '回复邮箱（可选）',
    'sp_fb_email_hint': 'name@email.com',
    'sp_fb_attach_btn': '添加截图（可选）',
    'sp_fb_remove_img': '移除图片',
    'sp_fb_send_btn': '发送反馈',
    'sp_fb_sending': '正在发送...',
    'sp_fb_sent_ok': '感谢您！您的反馈已发送至 WeRavens 团队。',
    'sp_fb_cooldown': '请等待 {sec} 秒后再发送下一条反馈。',
    'sp_fb_send_failed': '发送失败 ({err})，请重试或复制支持邮箱联系我们。',
    'sp_fb_not_configured': '服务器尚未启用反馈接口，请联系 dev.weravens@gmail.com。',
    'sp_fb_or_email': '或联系 WeRavens 官方支持邮箱：',
    'sp_fb_copy_email': '复制邮箱',
    'sp_fb_email_copied': '已复制支持邮箱：dev.weravens@gmail.com',
    'sp_export_sheet_title': '导出所有数据',
    'sp_export_sheet_sub': '为所有牌组选择备份格式或 Anki 合集包。',
    'sp_export_recall_title': '完整备份 (.recall)',
    'sp_export_recall_sub': '包含所有牌组、卡片、学习计划与 Recall 设置',
    'sp_export_colpkg_title': 'Anki 合集 (.colpkg)',
    'sp_export_colpkg_sub': '与 Anki 兼容的完整牌组集合与媒体文件',
    'sp_export_apkg_title': 'Anki 牌组包 (.apkg)',
    'sp_export_apkg_sub': '打包为标准 Anki 格式的所有牌组与卡片',
    'sp_export_failed': '导出备份失败: {err}',
    'sp_sync_pro_only_sub': 'Recall Pro 专享 — 跨设备同步牌组与卡片',
    'sp_sync_ready_sub': '跨设备备份并合并牌组与卡片',
    'sp_sync_last_time': '上次同步: {date}',
    'sp_sync_pro_only_snack': '云端同步仅限 Recall Pro 用户使用。',
    'sp_sync_progress': '正在将牌组、卡片与学习记录同步至云端...',
    'sp_sync_done_merged': '同步成功！已从云端合并 {n} 张卡片。',
    'sp_sync_done_clean': '云端同步完成！设备数据已安全保存。',
    'sp_sync_failed': '云端同步失败: {err}',
    'sp_file_unreadable': '无法读取该文件。',
    'sp_import_success': '成功导入 {n} 张卡片。',
    'sp_backup_unreadable': '无法读取备份文件。',
    'sp_delete_all_confirm_title': '删除所有牌组和卡片？',
    'sp_delete_all_confirm_body':
        '所有牌组、卡片、标签、学习会话和复习记录都将被永久删除。你的应用设置和账号将保留。如需保留数据，请先导出备份。',
    'sp_delete_all_btn': '全部删除',
    'sp_delete_all_done': '已删除所有学习数据。',
    'sp_delete_all_failed': '删除学习数据失败: {err}',
    'sp_delete_account_confirm_title': '永久删除账号？',
    'sp_delete_account_confirm_body':
        '你的登录账号、云端订阅状态以及此设备上的所有牌组、卡片和学习记录都将被永久删除且无法恢复。',
    'sp_delete_account_btn': '删除账号',
    'sp_delete_account_done': '账号及所有数据已成功删除。',
    'sp_delete_account_reauth':
        '为了账号安全，请先退出登录并重新登录后，再执行删除账号操作。',
    'sp_delete_account_failed': '删除账号失败: {err}',
    'sp_daily_goal_per_day': '每天 {n} 张卡片',
    'sp_daily_goal_max_hint': '上限为 {n} 张卡片，与当前可用卡片总数一致。',
    'sp_logout': '退出登录',
    'sp_logout_confirm_title': '确定退出当前账号？',
    'sp_logout_confirm_body': '你的本地数据仍会安全保存在此设备上。',
    'sp_pro_features_active': 'Recall Pro 功能已激活',
    'sp_pro_features_active_sub': '所有无限制 Pro 权益已解锁',

    // Premium Upgrade Dialog
    'sp_pro_unsafe_env': '检测到不安全的购买环境或内购破解应用，交易已取消。',
    'sp_pro_verify_failed': 'Google Play 收据验证失败或交易无效。',
    'sp_pro_activated': '🎉 Recall Pro 已成功激活！',
    'sp_pro_purchase_failed': '购买失败: {err}',
    'sp_common_error_unknown': '发生未知错误',
    'sp_pro_blocked_patcher': '购买被阻止：设备中检测到计费修改/破解工具。',
    'sp_pro_billing_unavailable': '此设备暂不支持 Google Play 结算服务。',
    'sp_pro_products_unavailable':
        'Recall Pro 月度/年度订阅方案暂未在 Play 商店上架。请使用激活码或稍后再试。',
    'sp_pro_start_failed': '无法发起购买: {err}',
    'sp_pro_restored': 'Recall Pro 授权已成功恢复！',
    'sp_pro_restore_not_found': '未找到之前的 Recall Pro 购买记录。',
    'sp_pro_restore_failed': '恢复购买失败: {err}',
    'sp_pro_enter_code': '请输入激活码',
    'sp_pro_code_activated': '🎉 激活码有效！你的 Recall Pro 账号已开启。',
    'sp_pro_code_invalid': '激活码无效或已过期',
    'sp_pro_code_verify_failed': '验证激活码失败: {err}',
    'sp_pro_subtitle': '无限制提升记忆力与学习效率',
    'sp_pro_code_hint': '示例: RECALLPRO2026',
    'sp_pro_code_label': 'Pro 激活码',
    'sp_pro_activate_code_btn': '激活代码',

    // Auth Bottom Sheet
    'sp_auth_welcome': '欢迎回来，{name}！',
    'sp_auth_default_user': '学习者',
    'sp_auth_google_failed': 'Google 登录失败: {err}',
    'sp_auth_register_success': '账号创建成功！欢迎来到 Recall。',
    'sp_auth_login_success': '已作为 {name} 登录！',
    'sp_auth_error_generic': '身份验证出错，请重试。',
    'sp_auth_error_invalid_cred': '邮箱或密码不正确。',
    'sp_auth_error_email_in_use': '该邮箱已注册，请直接选择登录。',
    'sp_auth_error_weak_password': '密码长度至少需要 6 位。',
    'sp_auth_name_required': '姓名不能为空',
    'sp_auth_email_required': '请输入邮箱地址',
    'sp_auth_email_invalid': '邮箱格式无效',
    'sp_auth_password_min': '密码至少需要 6 个字符',

    // Streak Freeze Sheet
    'sp_sf_buy_success': '已成功用 {cost} EXP 兑换 1 个连胜护盾！',
    'sp_sf_buy_full': '连胜护盾数量已达上限 ({max}/{max})。',
    'sp_sf_buy_not_enough_xp':
        'EXP 不足！需要 {cost} EXP（当前可用 {xp} EXP）。',
    'sp_sf_sheet_sub': '在忙碌的日子保护你的连胜，或用学习 EXP 兑换',
    'sp_sf_how_it_works_title': '连胜护盾如何工作',
    'sp_sf_how_it_works_body':
        '• 如果某天忘记复习，系统会自动消耗 1 个连胜护盾来保住你的连胜天数。\n• 可通过日常计划复习、自由练习打字模式或每周联赛奖励获得 EXP。\n• 最多可储存 {max} 个护盾。',
    'sp_sf_history_title': '护盾已保护的日期记录',

    // App Tutorial Sheet
    'sp_tut_c1_tab': '牌组与卡片',
    'sp_tut_c1_title': '1. 创建灵活的牌组与卡片',
    'sp_tut_c1_summary': '用牌组与子牌组清晰管理你的学习资料。',
    'sp_tut_c1_s1': '打开“牌组”标签页，点击“+ 新建牌组”创建学习主题。',
    'sp_tut_c1_s2': '在卡片正面与背面添加文字、多张图片或录音音频。',
    'sp_tut_c1_s3':
        '笔记太长？试试 AI 智能生成器，或导入 CSV / .apkg / .recall 文件。',
    'sp_tut_c1_tip': '提示：仅包含图片或音频、不填文字的卡片也能正常学习！',
    'sp_tut_c2_tab': '学习与 AI',
    'sp_tut_c2_title': '2. 主动回忆与 AI 评分',
    'sp_tut_c2_summary': '结合间隔重复（Spaced Repetition）科学巩固长期记忆。',
    'sp_tut_c2_s1': '点击卡片翻面，或开启打字作答模式由 AI 实时批改理解度。',
    'sp_tut_c2_s2': '根据记忆掌握程度滑动或选择“重来、困难、一般、简单”。',
    'sp_tut_c2_s3': '记不住？点击“记忆技巧 (AI 助记)”生成创意联想桥段。',
    'sp_tut_c2_tip': '提示：AI 会自动使用你当前选择的界面语言进行讲解。',
    'sp_tut_c3_tab': '连胜与 EXP',
    'sp_tut_c3_title': '3. 每日目标、EXP 与连胜护盾',
    'sp_tut_c3_summary': '每天稳步推进学习习惯，不必担心意外中断连胜。',
    'sp_tut_c3_s1': '在首页完成每日卡片目标，提升连胜天数并赚取 EXP。',
    'sp_tut_c3_s2': '在个人资料或联赛中点击 🧊 护盾图标，可用 500 EXP 兑换 1 个护盾。',
    'sp_tut_c3_s3': '如果漏学 1 天，护盾会自动生效保住你的连胜记录。',
    'sp_tut_c3_tip': '提示：最多可同时持有 5 个连胜护盾。',
    'sp_tut_c4_tab': '每周联赛',
    'sp_tut_c4_title': '4. 每周联赛与 AI 考试',
    'sp_tut_c4_summary': '每周与全球学习者同台竞技跨牌组综合理解测试。',
    'sp_tut_c4_s1':
        '周一至周五：加入联赛，通过规律复习积攒备赛分（上限 500 分），并保持至少 5 张有效卡片。',
    'sp_tut_c4_s2':
        '周六至周日 15:30：参加由你近期学习卡片生成的 20 道在线 AI 考试。',
    'sp_tut_c4_s3':
        '周日 16:00：揭晓最终成绩与真实排名！16:00 前榜单会保持随机隐藏。',
    'sp_tut_c4_tip': '提示：点击联赛中的其他参赛者，可查看徽章、战绩对比并送上鼓励！',
    'sp_tut_c5_tab': '资料与语言',
    'sp_tut_c5_title': '5. 全球资料、国旗与 8 种语言',
    'sp_tut_c5_summary': '自定义你的学习身份、国旗与界面语言。',
    'sp_tut_c5_s1':
        '前往 个人资料 → 编辑公开资料，选择领域角色与国家/地区旗帜。',
    'sp_tut_c5_s2': '前往 设置 → 应用语言，随时切换 8 种支持的语言。',
    'sp_tut_c5_s3': '使用“自动检测国家与语言”可一键匹配设备地区。',
    'sp_tut_c5_tip': '提示：如需跨设备同步学习进度，请记得在设置中使用云端同步。',

    // Rewarded Ad Dialog
    'sp_ad_loading': '正在加载激励广告...',
    'sp_ad_dialog_title': '激励广告 (+{n} AI 额度)',
    'sp_ad_promo_title': 'Recall Pro — 无限制学习',
    'sp_ad_promo_body':
        '升级 Recall Pro 即可解锁多设备云同步、每日 50 次 AI 额度以及纯净无广告体验。',
    'sp_ad_done_hint': '广告已播放完毕！点击下方按钮领取 +{n} AI 额度。',
    'sp_ad_wait_hint': '请再等待 {sec} 秒（不可跳过）即可获得 +{n} AI 额度...',
    'sp_ad_claim_btn': '完成并领取 +{n} AI 额度',
    'sp_ad_running_btn': '广告播放中... ({sec}秒)',

    // Main Navigation Shell
    'sp_quick_notes_title': '快速笔记',
    'sp_quick_notes_desc': '从其他应用快速捕获的闪卡',

    // Dashboard
    'sp_due_badge': '{n} 待复习',

    // Notifications, AI Service & Cloud Sync
    'sp_notif_daily_title': '该复习闪卡啦',
    'sp_notif_daily_body': '花几分钟巩固记忆，保持最佳状态。',
    'sp_notif_channel_name': '学习提醒',
    'sp_notif_channel_desc': 'Recall 闪卡复习提醒',
    'sp_notif_test_title': '🔔 Recall 通知功能正常！',
    'sp_notif_test_body': '学习提醒已启用，将准时提醒您每日复习。',
    'sp_ai_err_401': '请先登录后再使用此 AI 功能！(401)',
    'sp_ai_err_403': 'AI 服务器拒绝访问 (403)。',
    'sp_ai_err_404': '未找到 AI 服务 (404)。',
    'sp_ai_err_429': '已达到 AI 请求上限 (429)，请稍后再试。',
    'sp_ai_err_400': 'AI 服务器拒绝了该请求 (400)。',
    'sp_ai_err_code': 'AI 服务器返回状态码 {code}。',
    'sp_ai_err_not_configured': '服务器或云端尚未配置 AI 服务，请使用常规生成器离线制作闪卡。',
    'sp_ai_err_empty_extract': 'AI 未能从该文本生成闪卡，请尝试补充说明或使用常规生成器。',
    'sp_ai_err_connect': '无法连接到 AI 服务，请检查网络或服务器配置 ({err})。',
    'sp_ai_test_empty': '请先输入 AI 凭据。',
    'sp_ai_test_invalid': 'AI 凭据格式无效。',
    'sp_ai_test_ok': '已连接到 AI 服务！连接正常，可立即使用。',
    'sp_ai_test_fail': '无法连接 AI 服务器，请检查您的网络连接 ({err})。',
    'sp_ai_mnemonic_fallback':
        '💡 记忆技巧：将「{answer}」的读音与「{question}」中的独特场景联系起来，在脑海中想象一个鲜明有趣的画面，记忆会更牢固！',
    'sp_ai_parse_ok': '您的回答在核心内容上正确。',
    'sp_ai_parse_wrong': '回答还不够准确。',
    'sp_ai_eval_unconfigured': 'AI 尚未配置',
    'sp_ai_parse_err_fmt': '无法读取 AI 响应格式 ({model})。',
    'sp_ai_fb_quota_match': '今日 AI 额度已用完（本地模式）；根据关键词匹配，您的回答看似正确。',
    'sp_ai_fb_quota_miss': '今日 AI 额度已用完（本地模式），请对照参考答案。',
    'sp_ai_fb_unconf_match': 'AI 评分尚未配置；根据关键词匹配，您的回答看似正确。',
    'sp_ai_fb_unconf_miss': 'AI 评分尚未配置，请对照参考答案。',
    'sp_ai_fb_err_match': '{reason}（本地模式：回答看似匹配）。',
    'sp_ai_fb_err_miss': '{reason} 请检查 API 密钥或手动核对答案。',
    'sp_ai_fb_offline_match': 'AI 连接不可用；根据关键词匹配，您的回答看似正确。',
    'sp_ai_fb_offline_miss': 'AI 连接不可用，请对照参考答案。',
    'sp_ai_exam_fb_empty': '尚未填写答案。不要灰心，复习这部分内容，下周会更有把握！',
    'sp_ai_exam_fb_great': '太棒了！你的回答紧扣核心概念，请继续保持这份学习热情！',
    'sp_ai_exam_fb_good': '不错！几个关键要点都很准确，再补充一点细节会更完美！',
    'sp_ai_exam_fb_effort': '认真作答值得肯定！可以回顾该卡片的核心笔记以巩固概念。',
    'sp_ai_exam_fb_short': '回答过短或不够准确，慢慢再复习一下这个卡组吧！',
    'sp_cloud_sync_pro_only': '云端同步仅向 Recall Pro 订阅用户开放。',
  },
  'es': {
    // Settings Screen
    'sp_algo_sm2_selected': 'Algoritmo SM-2 seleccionado',
    'sp_algo_fsrs_selected': 'Algoritmo FSRS seleccionado',
    'sp_reminder_active_at': 'Activo todos los días a las {time}',
    'sp_notif_perm_required':
        'Se requiere permiso de notificaciones para los recordatorios.',
    'sp_reminder_scheduled': 'Recordatorio programado a las {time}',
    'sp_reminder_disabled': 'Recordatorio de estudio desactivado',
    'sp_reminder_time_label': 'Hora del recordatorio: {time}',
    'sp_test_notif_btn': 'Probar notificación ahora',
    'sp_notif_denied_settings':
        'Permiso de notificaciones denegado. Actívalo en los ajustes de Android.',
    'sp_test_notif_sent':
        '¡Notificación de prueba enviada! Revisa el panel de notificaciones.',
    'sp_test_notif_failed': 'Error al enviar notificación: {err}',
    'sp_reminder_time_updated': 'Recordatorio programado para las {time}',
    'sp_locale_detected':
        'Idioma y región ajustados: {flag} {name} ({country})',
    'sp_language_changed': 'Idioma cambiado a {lang}',
    'sp_ai_quota_added': '¡+{n} de cuota de IA añadida correctamente!',
    'sp_export_all_sub':
        'Guarda todos tus mazos en archivos .recall, .colpkg o .apkg',
    'sp_import_backup_sub':
        'Combina mazos, tarjetas, etiquetas e historial de repaso',
    'sp_delete_all_sub':
        'Elimina tarjetas, mazos, etiquetas e historial. Tus ajustes se conservarán.',
    'sp_delete_account_sub':
        'Elimina permanentemente tu cuenta y los datos del perfil en la nube.',
    'sp_privacy_sub': 'Descubre cómo protegemos tus datos',
    'sp_privacy_body':
        'Recall guarda tus mazos, tarjetas e historial de estudio en tu dispositivo. Las copias solo se comparten cuando eliges Exportar. Si activas la evaluación por IA con el proxy que configures, solo la pregunta, respuesta de referencia y tu respuesta escrita se envían a ese proxy para calificar. No ingreses datos sensibles. Recall no vende tus datos de aprendizaje.',
    'sp_terms_sub': 'Lee nuestros términos de servicio',
    'sp_terms_body':
        'Recall es una herramienta de estudio. Las calificaciones de IA son orientativas y tú decides siempre la valoración final del repaso. Eres responsable del material importado, compartido o enviado a terceros. Guarda siempre una copia de seguridad antes de cambiar de dispositivo o desinstalar la app.',
    'sp_contact_sub': 'Envía comentarios o reportes de errores',
    'sp_contact_dialog_title': 'Enviar comentarios',
    'sp_contact_body':
        'Para reportar errores o enviar sugerencias a WeRavens, escribe a dev.weravens@gmail.com incluyendo la versión de la app, tu dispositivo y capturas si es necesario.',
    'sp_fb_title': 'Contactar a WeRavens / Comentarios',
    'sp_fb_subtitle':
        'Reporta errores, sugiere funciones o consulta dudas directamente al equipo de WeRavens.',
    'sp_fb_cat_label': 'Categoría',
    'sp_fb_cat_bug': 'Reporte de error',
    'sp_fb_cat_feature': 'Sugerencia de función',
    'sp_fb_cat_billing': 'Recall Pro y pagos',
    'sp_fb_cat_other': 'Otro',
    'sp_fb_msg_label': 'Mensaje / Detalles',
    'sp_fb_msg_hint': 'Describe el problema, los pasos o tu idea...',
    'sp_fb_msg_short': 'Escribe al menos 10 caracteres.',
    'sp_fb_email_label': 'Correo de respuesta (Opcional)',
    'sp_fb_email_hint': 'nombre@correo.com',
    'sp_fb_attach_btn': 'Adjuntar captura (Opcional)',
    'sp_fb_remove_img': 'Quitar imagen',
    'sp_fb_send_btn': 'Enviar comentarios',
    'sp_fb_sending': 'Enviando...',
    'sp_fb_sent_ok': '¡Gracias! Tus comentarios fueron enviados a WeRavens.',
    'sp_fb_cooldown': 'Espera {sec} segundos antes de enviar otro mensaje.',
    'sp_fb_send_failed':
        'No se pudo enviar ({err}). Inténtalo de nuevo o copia el correo de soporte.',
    'sp_fb_not_configured':
        'El servicio de comentarios aún no está activo en el servidor. Escribe a dev.weravens@gmail.com.',
    'sp_fb_or_email': 'O escribe al correo oficial de WeRavens:',
    'sp_fb_copy_email': 'Copiar correo',
    'sp_fb_email_copied': 'Correo copiado: dev.weravens@gmail.com',
    'sp_export_sheet_title': 'Exportar todos los datos',
    'sp_export_sheet_sub':
        'Elige un formato de respaldo o paquete Anki para todos tus mazos.',
    'sp_export_recall_title': 'Respaldo completo (.recall)',
    'sp_export_recall_sub':
        'Todos los mazos, tarjetas, horarios de estudio y ajustes de Recall',
    'sp_export_colpkg_title': 'Colección Anki (.colpkg)',
    'sp_export_colpkg_sub':
        'Colección completa de mazos y medios compatible con Anki',
    'sp_export_apkg_title': 'Paquete Anki (.apkg)',
    'sp_export_apkg_sub': 'Todos los mazos y tarjetas en un paquete Anki estándar',
    'sp_export_failed': 'Error al exportar respaldo: {err}',
    'sp_sync_pro_only_sub':
        'Exclusivo de Recall Pro — sincroniza mazos y tarjetas entre dispositivos',
    'sp_sync_ready_sub': 'Respalda y combina mazos/tarjetas entre dispositivos',
    'sp_sync_last_time': 'Última sincronización: {date}',
    'sp_sync_pro_only_snack':
        'La sincronización en la nube solo está disponible para Recall Pro.',
    'sp_sync_progress': 'Sincronizando mazos, tarjetas e historial con la nube...',
    'sp_sync_done_merged':
        '¡Sincronización completa! Se fusionaron {n} tarjetas de la nube.',
    'sp_sync_done_clean':
        '¡Sincronización en la nube completa! Tus datos están al día y seguros.',
    'sp_sync_failed': 'Error en la sincronización en la nube: {err}',
    'sp_file_unreadable': 'No se puede leer el archivo.',
    'sp_import_success': 'Se importaron {n} tarjetas correctamente.',
    'sp_backup_unreadable': 'No se puede leer el archivo de respaldo.',
    'sp_delete_all_confirm_title': '¿Eliminar todos los mazos y tarjetas?',
    'sp_delete_all_confirm_body':
        'Todos los mazos, tarjetas, etiquetas, sesiones e historial de repaso se eliminarán permanentemente. Los ajustes y tu cuenta seguirán intactos. Exporta un respaldo antes si deseas conservarlos.',
    'sp_delete_all_btn': 'Eliminar todo',
    'sp_delete_all_done': 'Se eliminaron todos los datos de aprendizaje.',
    'sp_delete_all_failed': 'Error al eliminar datos de aprendizaje: {err}',
    'sp_delete_account_confirm_title': '¿Eliminar cuenta permanentemente?',
    'sp_delete_account_confirm_body':
        'Tu cuenta, estado de suscripción en la nube y todos los mazos, tarjetas e historial en este dispositivo se eliminarán permanentemente y no podrán recuperarse.',
    'sp_delete_account_btn': 'Eliminar cuenta',
    'sp_delete_account_done': 'Cuenta y todos los datos eliminados con éxito.',
    'sp_delete_account_reauth':
        'Por seguridad, cierra sesión e inicia sesión de nuevo antes de eliminar tu cuenta.',
    'sp_delete_account_failed': 'Error al eliminar cuenta: {err}',
    'sp_daily_goal_per_day': '{n} tarjetas por día',
    'sp_daily_goal_max_hint':
        'Máximo {n} tarjetas, según el total de tarjetas disponibles.',
    'sp_logout': 'Cerrar sesión',
    'sp_logout_confirm_title': '¿Cerrar sesión de tu cuenta?',
    'sp_logout_confirm_body':
        'Tus datos locales seguirán guardados en este dispositivo.',
    'sp_pro_features_active': 'Funciones de Recall Pro activas',
    'sp_pro_features_active_sub':
        'Todas las ventajas ilimitadas de Pro están desbloqueadas',

    // Premium Upgrade Dialog
    'sp_pro_unsafe_env':
        'Entorno de compra inseguro o parcheador de pagos detectado. Transacción cancelada.',
    'sp_pro_verify_failed':
        'La verificación del recibo de Google Play falló o la transacción no es válida.',
    'sp_pro_activated': '🎉 ¡Recall Pro activado con éxito!',
    'sp_pro_purchase_failed': 'Compra fallida: {err}',
    'sp_common_error_unknown': 'Ocurrió un error',
    'sp_pro_blocked_patcher':
        'Compra bloqueada: se detectó una app modificadora de pagos en este dispositivo.',
    'sp_pro_billing_unavailable':
        'Google Play Billing no está disponible en este dispositivo.',
    'sp_pro_products_unavailable':
        'Los planes mensual/anual de Recall Pro aún no están disponibles en Play Store. Usa un código de licencia o inténtalo más tarde.',
    'sp_pro_start_failed': 'No se pudo iniciar la compra: {err}',
    'sp_pro_restored': '¡Licencia de Recall Pro restaurada!',
    'sp_pro_restore_not_found':
        'No se encontraron compras anteriores de Recall Pro.',
    'sp_pro_restore_failed': 'Error al restaurar compras: {err}',
    'sp_pro_enter_code': 'Ingresa un código de licencia',
    'sp_pro_code_activated':
        '🎉 ¡Código válido! Tu cuenta de Recall Pro ya está activa.',
    'sp_pro_code_invalid': 'Código inválido o caducado',
    'sp_pro_code_verify_failed': 'Error al verificar código: {err}',
    'sp_pro_subtitle':
        'Mejora tu retención y productividad de estudio sin límites',
    'sp_pro_code_hint': 'Ejemplo: RECALLPRO2026',
    'sp_pro_code_label': 'Código de licencia Pro',
    'sp_pro_activate_code_btn': 'Activar código',

    // Auth Bottom Sheet
    'sp_auth_welcome': '¡Bienvenido, {name}!',
    'sp_auth_default_user': 'Estudiante',
    'sp_auth_google_failed': 'Error al iniciar sesión con Google: {err}',
    'sp_auth_register_success':
        '¡Cuenta creada con éxito! Bienvenido a Recall.',
    'sp_auth_login_success': '¡Sesión iniciada como {name}!',
    'sp_auth_error_generic': 'Ocurrió un error de autenticación.',
    'sp_auth_error_invalid_cred': 'Correo o contraseña incorrectos.',
    'sp_auth_error_email_in_use':
        'Este correo ya está registrado. Por favor inicia sesión.',
    'sp_auth_error_weak_password':
        'La contraseña debe tener al menos 6 caracteres.',
    'sp_auth_name_required': 'El nombre no puede estar vacío',
    'sp_auth_email_required': 'El correo es obligatorio',
    'sp_auth_email_invalid': 'Formato de correo no válido',
    'sp_auth_password_min': 'La contraseña debe tener al menos 6 caracteres',

    // Streak Freeze Sheet
    'sp_sf_buy_success':
        '¡Canjeaste {cost} EXP por 1 Protector de Racha con éxito!',
    'sp_sf_buy_full':
        'Capacidad de Protectores de Racha llena ({max}/{max}).',
    'sp_sf_buy_not_enough_xp':
        '¡EXP insuficiente! Necesitas {cost} EXP ({xp} EXP disponibles).',
    'sp_sf_sheet_sub':
        'Protege tu racha en días ocupados o canjea tu EXP de estudio',
    'sp_sf_how_it_works_title': 'Cómo funciona el Protector de Racha',
    'sp_sf_how_it_works_body':
        '• Si pierdes 1 día sin repasar, se usa automáticamente 1 Protector para mantener tu racha intacta.\n• Gana EXP en sesiones programadas, Modo Escritura en Práctica Libre o recompensas de la Liga Semanal.\n• El límite máximo es de {max} Protectores.',
    'sp_sf_history_title': 'Días salvados por Protector',

    // App Tutorial Sheet
    'sp_tut_c1_tab': 'Mazos y tarjetas',
    'sp_tut_c1_title': '1. Crea mazos y tarjetas flexibles',
    'sp_tut_c1_summary':
        'Organiza tus temas de estudio en Mazos y Submazos ordenados.',
    'sp_tut_c1_s1':
        'Abre la pestaña Mazos y toca "+ Nuevo mazo" para crear una materia.',
    'sp_tut_c1_s2':
        'Completa el ANVERSO y REVERSO con texto, varias imágenes o clips de audio.',
    'sp_tut_c1_s3':
        '¿Tienes apuntes largos? Usa el Generador Inteligente IA o importa archivos CSV / .apkg / .recall.',
    'sp_tut_c1_tip':
        'Consejo: ¡Las tarjetas solo con imagen o audio también son válidas sin texto!',
    'sp_tut_c2_tab': 'Estudio e IA',
    'sp_tut_c2_title': '2. Estudio activo y evaluador IA',
    'sp_tut_c2_summary':
        'Refuerza tu memoria a largo plazo con repetición espaciada adaptativa.',
    'sp_tut_c2_s1':
        'Toca una tarjeta para voltearla o activa el Modo Escritura para recibir evaluación inmediata de IA.',
    'sp_tut_c2_s2':
        'Desliza o califica Otra vez, Difícil, Bien o Fácil según qué tan bien lo recordaste.',
    'sp_tut_c2_s3':
        '¿Necesitas un truco para memorizar? Pulsa Mnemotecnia IA para crear una asociación creativa.',
    'sp_tut_c2_tip':
        'Consejo: Las respuestas de la IA se adaptan automáticamente al idioma elegido.',
    'sp_tut_c3_tab': 'Racha y EXP',
    'sp_tut_c3_title': '3. Metas diarias, EXP y Protector de racha',
    'sp_tut_c3_summary':
        'Mantén tu constancia diaria y protege tu racha en días ocupados.',
    'sp_tut_c3_s1':
        'Completa tu meta diaria en Inicio para aumentar tu racha y ganar EXP.',
    'sp_tut_c3_s2':
        'Toca el icono 🧊 en Perfil o Liga para canjear 500 EXP por 1 Protector.',
    'sp_tut_c3_s3':
        'El Protector resguarda tu racha automáticamente si faltas 1 día.',
    'sp_tut_c3_tip':
        'Consejo: Puedes guardar hasta 5 Protectores de racha al mismo tiempo.',
    'sp_tut_c4_tab': 'Liga semanal',
    'sp_tut_c4_title': '4. Liga semanal y examen IA',
    'sp_tut_c4_summary':
        'Compite cada semana en exámenes de comprensión entre mazos con estudiantes de todo el mundo.',
    'sp_tut_c4_s1':
        'Lun–Vie: Únete a la Liga, consigue hasta 500 pts repasando y mantén al menos 5 tarjetas activas.',
    'sp_tut_c4_s2':
        'Sáb–Dom 15:30: Realiza el examen IA online de 20 preguntas basado en tus tarjetas activas.',
    'sp_tut_c4_s3':
        'Dom 16:00: ¡Se revelan puntajes y puestos finales! Antes de las 16:00 el orden permanece oculto.',
    'sp_tut_c4_tip':
        'Consejo: ¡Toca cualquier participante en la Liga para ver insignias, duelos y enviar ánimos!',
    'sp_tut_c5_tab': 'Perfil e idioma',
    'sp_tut_c5_title': '5. Perfil global, banderas y 8 idiomas',
    'sp_tut_c5_summary':
        'Personaliza tu perfil de estudio, bandera e idioma de interfaz.',
    'sp_tut_c5_s1':
        'Ve a Perfil → Editar perfil público para elegir tu personaje y bandera.',
    'sp_tut_c5_s2':
        'Ve a Ajustes → Idioma de la app para cambiar entre 8 idiomas en cualquier momento.',
    'sp_tut_c5_s3':
        'Usa "Detectar país e idioma automáticamente" para ajustarlo al dispositivo con un toque.',
    'sp_tut_c5_tip':
        'Consejo: Usa la Sincronización en la nube en Ajustes para respaldar y restaurar tu progreso.',

    // Rewarded Ad Dialog
    'sp_ad_loading': 'Cargando anuncio con recompensa...',
    'sp_ad_dialog_title': 'Anuncio con recompensa (+{n} cuota IA)',
    'sp_ad_promo_title': 'Recall Pro — Aprende sin límites',
    'sp_ad_promo_body':
        'Mejora a Recall Pro para sincronización en la nube multidispositivo, cuota IA diaria mayor (50/día) y cero anuncios.',
    'sp_ad_done_hint':
        '¡Anuncio terminado! Pulsa el botón de abajo para reclamar +{n} de cuota IA.',
    'sp_ad_wait_hint':
        'Espera {sec} segundos más (no se puede omitir) para obtener +{n} de cuota IA...',
    'sp_ad_claim_btn': 'Finalizar y reclamar +{n} cuota IA',
    'sp_ad_running_btn': 'Anuncio en curso... ({sec} s)',

    // Main Navigation Shell
    'sp_quick_notes_title': 'Notas rápidas',
    'sp_quick_notes_desc': 'Tarjetas instantáneas capturadas desde otras apps',

    // Dashboard
    'sp_due_badge': '{n} Pendientes',

    // Notifications, AI Service & Cloud Sync
    'sp_notif_daily_title': 'Hora de repasar tarjetas',
    'sp_notif_daily_body':
        'Dedica unos minutos para mantener tu memoria en forma.',
    'sp_notif_channel_name': 'Recordatorios de estudio',
    'sp_notif_channel_desc': 'Recordatorios de repaso de tarjetas Recall',
    'sp_notif_test_title': '🔔 ¡Las notificaciones de Recall funcionan!',
    'sp_notif_test_body':
        'Los recordatorios de estudio están activos y listos para avisarte cada día.',
    'sp_ai_err_401':
        '¡Inicia sesión primero para usar esta función de IA! (401)',
    'sp_ai_err_403': 'Acceso denegado por el servidor de IA (403).',
    'sp_ai_err_404': 'Servicio de IA no encontrado (404).',
    'sp_ai_err_429':
        'Se alcanzó el límite de solicitudes de IA (429). Espera un momento e inténtalo de nuevo.',
    'sp_ai_err_400': 'Solicitud rechazada por el servidor de IA (400).',
    'sp_ai_err_code': 'El servidor de IA devolvió el código {code}.',
    'sp_ai_err_not_configured':
        'El servicio de IA no está configurado en el servidor/nube. Usa el Generador Estándar para crear tarjetas sin conexión.',
    'sp_ai_err_empty_extract':
        'La IA no generó tarjetas a partir de ese texto. Aclara las notas o usa el Generador Estándar.',
    'sp_ai_err_connect':
        'No se pudo conectar con el servicio de IA. Revisa tu conexión o la configuración del servidor ({err}).',
    'sp_ai_test_empty': 'Introduce primero las credenciales de IA.',
    'sp_ai_test_invalid': 'Formato de credenciales de IA no válido.',
    'sp_ai_test_ok':
        '¡Conectado al servicio de IA! La conexión está activa y lista.',
    'sp_ai_test_fail':
        'Error al contactar con el servidor de IA. Revisa tu conexión a internet ({err}).',
    'sp_ai_mnemonic_fallback':
        '💡 Truco mnemotécnico: Asocia el sonido de "{answer}" con una escena llamativa de "{question}". ¡Imagina algo divertido o visual para recordarlo al instante!',
    'sp_ai_parse_ok': 'Tu respuesta es correcta en lo esencial.',
    'sp_ai_parse_wrong': 'La respuesta aún no es precisa.',
    'sp_ai_eval_unconfigured': 'IA no configurada',
    'sp_ai_parse_err_fmt':
        'No se pudo leer el formato de respuesta de la IA ({model}).',
    'sp_ai_fb_quota_match':
        'Cuota diaria de IA agotada (modo local); la respuesta parece coincidir por palabras clave.',
    'sp_ai_fb_quota_miss':
        'Cuota diaria de IA agotada (modo local). Compárala con la respuesta correcta.',
    'sp_ai_fb_unconf_match':
        'Evaluación de IA no configurada; la respuesta parece coincidir por palabras clave.',
    'sp_ai_fb_unconf_miss':
        'Evaluación de IA no configurada. Compárala con la respuesta correcta.',
    'sp_ai_fb_err_match':
        '{reason} (Modo local: la respuesta parece coincidir).',
    'sp_ai_fb_err_miss':
        '{reason} Revisa tu clave API o compárala manualmente.',
    'sp_ai_fb_offline_match':
        'Conexión de IA no disponible; la respuesta parece coincidir por palabras clave.',
    'sp_ai_fb_offline_miss':
        'Conexión de IA no disponible. Compárala con la respuesta correcta.',
    'sp_ai_exam_fb_empty':
        'No ingresaste una respuesta. ¡No te rindas, repasa este tema para estar más preparado la próxima semana!',
    'sp_ai_exam_fb_great':
        '¡Genial! Tu respuesta da en el clavo con el concepto central. ¡Sigue así!',
    'sp_ai_exam_fb_good':
        '¡Bien hecho! Varias palabras clave son correctas. ¡Agrega un poco más de detalle para perfeccionarla!',
    'sp_ai_exam_fb_effort':
        '¡Se valora tu esfuerzo al responder! Revisa las notas principales de esta tarjeta para afinar el concepto.',
    'sp_ai_exam_fb_short':
        'La respuesta es demasiado breve o imprecisa. ¡Repasemos este mazo poco a poco!',
    'sp_cloud_sync_pro_only':
        'La sincronización en la nube solo está disponible para suscriptores de Recall Pro.',
  },
  'de': {
    // Settings Screen
    'sp_algo_sm2_selected': 'SM-2-Algorithmus ausgewählt',
    'sp_algo_fsrs_selected': 'FSRS-Algorithmus ausgewählt',
    'sp_reminder_active_at': 'Täglich aktiv um {time} Uhr',
    'sp_notif_perm_required':
        'Für Erinnerungen ist eine Benachrichtigungsberechtigung erforderlich.',
    'sp_reminder_scheduled': 'Lernerinnerung für {time} Uhr geplant',
    'sp_reminder_disabled': 'Lernerinnerung deaktiviert',
    'sp_reminder_time_label': 'Erinnerungszeit: {time}',
    'sp_test_notif_btn': 'Testbenachrichtigung jetzt senden',
    'sp_notif_denied_settings':
        'Benachrichtigungsberechtigung verweigert. Aktiviere sie in den Geräteeinstellungen.',
    'sp_test_notif_sent':
        'Testbenachrichtigung gesendet! Prüfe deine Benachrichtigungsleiste.',
    'sp_test_notif_failed': 'Benachrichtigung konnte nicht gesendet werden: {err}',
    'sp_reminder_time_updated': 'Erinnerung für {time} Uhr geplant',
    'sp_locale_detected':
        'Sprache & Region angepasst: {flag} {name} ({country})',
    'sp_language_changed': 'Sprache geändert zu {lang}',
    'sp_ai_quota_added': '+{n} KI-Kontingent erfolgreich hinzugefügt!',
    'sp_export_all_sub':
        'Alle Stapel als .recall-, .colpkg- oder .apkg-Datei sichern',
    'sp_import_backup_sub':
        'Stapel, Karten, Tags und Wiederholungsverlauf zusammenführen',
    'sp_delete_all_sub':
        'Karten, Stapel, Tags und Verlauf löschen. Einstellungen bleiben erhalten.',
    'sp_delete_account_sub':
        'Anmeldekonto und Cloud-Profildaten dauerhaft löschen.',
    'sp_privacy_sub': 'Erfahre, wie wir deine Daten schützen',
    'sp_privacy_body':
        'Recall speichert Stapel, Karten und Lernverlauf lokal auf deinem Gerät. Backups werden nur geteilt, wenn du Exportieren wählst. Wenn die KI-Bewertung über deinen konfigurierten Proxy aktiviert ist, werden nur Frage, Musterantwort und deine Eingabe zur Bewertung dorthin gesendet. Gib keine sensiblen Daten ein. Recall verkauft keine Lerndaten.',
    'sp_terms_sub': 'Unsere Nutzungsbedingungen lesen',
    'sp_terms_body':
        'Recall ist eine Lernhilfe. KI-Bewertungen sind unverbindliche Empfehlungen – die endgültige Bewertung legst immer du fest. Du bist für Inhalte verantwortlich, die du importierst, teilst oder an Drittanbieter sendest. Erstelle vor einem Gerätewechsel oder der Deinstallation stets ein Backup.',
    'sp_contact_sub': 'Feedback oder Fehlerbericht senden',
    'sp_contact_dialog_title': 'Feedback senden',
    'sp_contact_body':
        'Für Fehlerberichte oder Feedback an WeRavens wende dich an dev.weravens@gmail.com und gib App-Version, Gerätemodell sowie bei Bedarf Screenshots an.',
    'sp_fb_title': 'WeRavens kontaktieren / Feedback',
    'sp_fb_subtitle':
        'Melde Fehler, schlage Funktionen vor oder sende Kontofragen direkt an WeRavens.',
    'sp_fb_cat_label': 'Kategorie',
    'sp_fb_cat_bug': 'Fehlerbericht',
    'sp_fb_cat_feature': 'Funktionswunsch',
    'sp_fb_cat_billing': 'Recall Pro & Zahlung',
    'sp_fb_cat_other': 'Sonstiges',
    'sp_fb_msg_label': 'Nachricht / Details',
    'sp_fb_msg_hint': 'Beschreibe das Problem, die Schritte oder deine Idee...',
    'sp_fb_msg_short': 'Bitte mindestens 10 Zeichen eingeben.',
    'sp_fb_email_label': 'Antwort-E-Mail (Optional)',
    'sp_fb_email_hint': 'name@email.com',
    'sp_fb_attach_btn': 'Screenshot anhängen (Optional)',
    'sp_fb_remove_img': 'Foto entfernen',
    'sp_fb_send_btn': 'Feedback senden',
    'sp_fb_sending': 'Wird gesendet...',
    'sp_fb_sent_ok': 'Danke! Dein Feedback wurde an WeRavens gesendet.',
    'sp_fb_cooldown': 'Bitte warte {sec} Sekunden bis zum nächsten Feedback.',
    'sp_fb_send_failed':
        'Senden fehlgeschlagen ({err}). Bitte erneut versuchen oder Support-E-Mail kopieren.',
    'sp_fb_not_configured':
        'Der Feedback-Dienst ist serverseitig noch nicht aktiv. Kontaktiere dev.weravens@gmail.com.',
    'sp_fb_or_email': 'Oder direkt an den offiziellen WeRavens-Support:',
    'sp_fb_copy_email': 'E-Mail kopieren',
    'sp_fb_email_copied': 'Support-E-Mail kopiert: dev.weravens@gmail.com',
    'sp_export_sheet_title': 'Alle Daten exportieren',
    'sp_export_sheet_sub':
        'Wähle ein Backup-Format oder Anki-Sammlungspaket für alle deine Stapel.',
    'sp_export_recall_title': 'Vollständiges Backup (.recall)',
    'sp_export_recall_sub':
        'Alle Stapel, Karten, Lernpläne & Recall-Einstellungen',
    'sp_export_colpkg_title': 'Anki-Sammlung (.colpkg)',
    'sp_export_colpkg_sub':
        'Komplette Stapelsammlung & Medien, kompatibel mit Anki',
    'sp_export_apkg_title': 'Anki-Paket (.apkg)',
    'sp_export_apkg_sub': 'Alle Stapel & Karten in einem Standard-Anki-Paket',
    'sp_export_failed': 'Backup-Export fehlgeschlagen: {err}',
    'sp_sync_pro_only_sub':
        'Nur für Recall Pro — Stapel & Karten geräteübergreifend synchronisieren',
    'sp_sync_ready_sub':
        'Stapel und Karten geräteübergreifend sichern & zusammenführen',
    'sp_sync_last_time': 'Zuletzt synchronisiert: {date}',
    'sp_sync_pro_only_snack':
        'Die Cloud-Synchronisierung ist nur für Recall Pro-Nutzer verfügbar.',
    'sp_sync_progress':
        'Stapel, Karten & Verlauf werden mit der Cloud synchronisiert...',
    'sp_sync_done_merged':
        'Synchronisierung abgeschlossen! {n} Karten aus der Cloud zusammengeführt.',
    'sp_sync_done_clean':
        'Cloud-Synchronisierung fertig! Deine Gerätedaten sind sicher aktuell.',
    'sp_sync_failed': 'Cloud-Synchronisierung fehlgeschlagen: {err}',
    'sp_file_unreadable': 'Datei konnte nicht gelesen werden.',
    'sp_import_success': '{n} Karten erfolgreich importiert.',
    'sp_backup_unreadable': 'Backup-Datei konnte nicht gelesen werden.',
    'sp_delete_all_confirm_title': 'Alle Stapel und Karten löschen?',
    'sp_delete_all_confirm_body':
        'Alle Stapel, Karten, Tags, Lernsitzungen und der Wiederholungsverlauf werden dauerhaft gelöscht. App-Einstellungen und dein Konto bleiben erhalten. Exportiere vorher ein Backup, falls du Daten sichern möchtest.',
    'sp_delete_all_btn': 'Alle löschen',
    'sp_delete_all_done': 'Alle Lerndaten wurden gelöscht.',
    'sp_delete_all_failed': 'Löschen der Lerndaten fehlgeschlagen: {err}',
    'sp_delete_account_confirm_title': 'Konto dauerhaft löschen?',
    'sp_delete_account_confirm_body':
        'Dein Anmeldekonto, der Cloud-Abostatus sowie alle Stapel, Karten und der Lernverlauf auf diesem Gerät werden unwiderruflich gelöscht.',
    'sp_delete_account_btn': 'Konto löschen',
    'sp_delete_account_done': 'Konto und alle Daten wurden erfolgreich gelöscht.',
    'sp_delete_account_reauth':
        'Melde dich aus Sicherheitsgründen bitte ab und erneut an, bevor du dein Konto löschst.',
    'sp_delete_account_failed': 'Kontolöschung fehlgeschlagen: {err}',
    'sp_daily_goal_per_day': '{n} Karten pro Tag',
    'sp_daily_goal_max_hint':
        'Maximal {n} Karten, entsprechend allen verfügbaren Karten.',
    'sp_logout': 'Abmelden',
    'sp_logout_confirm_title': 'Vom Konto abmelden?',
    'sp_logout_confirm_body':
        'Deine lokalen Daten bleiben auf diesem Gerät gespeichert.',
    'sp_pro_features_active': 'Recall Pro-Funktionen aktiv',
    'sp_pro_features_active_sub':
        'Alle unbegrenzten Pro-Vorteile sind freigeschaltet',

    // Premium Upgrade Dialog
    'sp_pro_unsafe_env':
        'Unsichere Kaufumgebung oder Billing-Patcher erkannt. Transaktion abgebrochen.',
    'sp_pro_verify_failed':
        'Google Play-Belegprüfung fehlgeschlagen oder Transaktion ungültig.',
    'sp_pro_activated': '🎉 Recall Pro erfolgreich aktiviert!',
    'sp_pro_purchase_failed': 'Kauf fehlgeschlagen: {err}',
    'sp_common_error_unknown': 'Ein Fehler ist aufgetreten',
    'sp_pro_blocked_patcher':
        'Kauf blockiert: Eine Billing-Modifikations-/Patcher-App wurde auf diesem Gerät erkannt.',
    'sp_pro_billing_unavailable':
        'Google Play Billing ist auf diesem Gerät nicht verfügbar.',
    'sp_pro_products_unavailable':
        'Recall Pro Monats-/Jahresabos sind im Play Store noch nicht verfügbar. Nutze einen Lizenzcode oder versuche es später erneut.',
    'sp_pro_start_failed': 'Kauf konnte nicht gestartet werden: {err}',
    'sp_pro_restored': 'Recall Pro-Lizenz erfolgreich wiederhergestellt!',
    'sp_pro_restore_not_found': 'Keine früheren Recall Pro-Käufe gefunden.',
    'sp_pro_restore_failed': 'Wiederherstellung fehlgeschlagen: {err}',
    'sp_pro_enter_code': 'Lizenzcode eingeben',
    'sp_pro_code_activated':
        '🎉 Gültiger Code! Dein Recall Pro-Konto ist jetzt aktiv.',
    'sp_pro_code_invalid': 'Ungültiger oder abgelaufener Code',
    'sp_pro_code_verify_failed': 'Codeprüfung fehlgeschlagen: {err}',
    'sp_pro_subtitle':
        'Steigere Merkfähigkeit und Lernproduktivität ohne Grenzen',
    'sp_pro_code_hint': 'Beispiel: RECALLPRO2026',
    'sp_pro_code_label': 'Pro-Lizenzcode',
    'sp_pro_activate_code_btn': 'Code aktivieren',

    // Auth Bottom Sheet
    'sp_auth_welcome': 'Willkommen, {name}!',
    'sp_auth_default_user': 'Lernender',
    'sp_auth_google_failed': 'Google-Anmeldung fehlgeschlagen: {err}',
    'sp_auth_register_success': 'Konto erstellt! Willkommen bei Recall.',
    'sp_auth_login_success': 'Angemeldet als {name}!',
    'sp_auth_error_generic': 'Ein Authentifizierungsfehler ist aufgetreten.',
    'sp_auth_error_invalid_cred': 'E-Mail oder Passwort ist falsch.',
    'sp_auth_error_email_in_use':
        'Diese E-Mail ist bereits registriert. Bitte melde dich an.',
    'sp_auth_error_weak_password':
        'Das Passwort muss mindestens 6 Zeichen lang sein.',
    'sp_auth_name_required': 'Name darf nicht leer sein',
    'sp_auth_email_required': 'E-Mail ist erforderlich',
    'sp_auth_email_invalid': 'Ungültiges E-Mail-Format',
    'sp_auth_password_min': 'Passwort muss mindestens 6 Zeichen lang sein',

    // Streak Freeze Sheet
    'sp_sf_buy_success':
        '{cost} EXP erfolgreich gegen 1 Frostschutz eingetauscht!',
    'sp_sf_buy_full': 'Frostschutz-Kapazität ist bereits voll ({max}/{max}).',
    'sp_sf_buy_not_enough_xp':
        'Nicht genug EXP! Du benötigst {cost} EXP ({xp} EXP verfügbar).',
    'sp_sf_sheet_sub':
        'Schütze deine Serie an vollen Tagen oder tausche Lern-EXP ein',
    'sp_sf_how_it_works_title': 'So funktioniert der Frostschutz',
    'sp_sf_how_it_works_body':
        '• Wenn du 1 Tag ohne Wiederholung auslässt, wird automatisch 1 Frostschutz eingesetzt, damit deine Serie nicht reißt.\n• Sammle EXP in geplanten Lernsitzungen, im Tipp-Modus beim freien Üben oder über Wochenliga-Belohnungen.\n• Maximaler Vorrat: {max} Frostschutz-Einheiten.',
    'sp_sf_history_title': 'Durch Frostschutz gerettete Tage',

    // App Tutorial Sheet
    'sp_tut_c1_tab': 'Stapel & Karten',
    'sp_tut_c1_title': '1. Flexible Stapel & Karten erstellen',
    'sp_tut_c1_summary':
        'Ordne deine Lerninhalte übersichtlich in Stapeln und Unterstapeln.',
    'sp_tut_c1_s1':
        'Öffne den Tab Stapel und tippe auf „+ Neuer Stapel“, um ein Thema anzulegen.',
    'sp_tut_c1_s2':
        'Fülle VORDER- und RÜCKSEITE mit Text, mehreren Bildern oder Audioclips.',
    'sp_tut_c1_s3':
        'Lange Notizen? Nutze den KI Smart Generator oder importiere CSV- / .apkg- / .recall-Dateien.',
    'sp_tut_c1_tip':
        'Tipp: Reine Medienkarten (nur Bilder oder Audio ohne Text) werden voll unterstützt!',
    'sp_tut_c2_tab': 'Lernen & KI',
    'sp_tut_c2_title': '2. Aktives Lernen & KI-Prüfer',
    'sp_tut_c2_summary':
        'Stärke dein Langzeitgedächtnis mit adaptiver verteilter Wiederholung.',
    'sp_tut_c2_s1':
        'Tippe zum Umdrehen auf die Karte oder aktiviere den Tipp-Modus für direktes KI-Feedback.',
    'sp_tut_c2_s2':
        'Wische oder bewerte mit Nochmal, Schwer, Gut oder Einfach – passend zu deiner Erinnerung.',
    'sp_tut_c2_s3':
        'Brauchst du eine Eselsbrücke? Tippe auf KI-Eselsbrücke für kreative Lernhilfen.',
    'sp_tut_c2_tip':
        'Tipp: KI-Antworten passen sich automatisch an deine gewählte App-Sprache an.',
    'sp_tut_c3_tab': 'Serie & EXP',
    'sp_tut_c3_title': '3. Tagesziele, EXP & Frostschutz',
    'sp_tut_c3_summary':
        'Bleib jeden Tag am Ball und schütze deine Serie, wenn es mal stressig wird.',
    'sp_tut_c3_s1':
        'Erfülle dein tägliches Kartenziel auf der Startseite, um Serie und EXP auszubauen.',
    'sp_tut_c3_s2':
        'Tippe im Profil oder in der Liga auf 🧊, um 500 EXP gegen 1 Frostschutz einzutauschen.',
    'sp_tut_c3_s3':
        'Der Frostschutz bewahrt deine Serie automatisch, falls du 1 Tag aussetzt.',
    'sp_tut_c3_tip':
        'Tipp: Du kannst bis zu 5 Frostschutz-Einheiten gleichzeitig speichern.',
    'sp_tut_c4_tab': 'Wochenliga',
    'sp_tut_c4_title': '4. Wöchentliche Liga & KI-Prüfung',
    'sp_tut_c4_summary':
        'Miss dich jede Woche weltweit in stapelübergreifenden Verständnistests.',
    'sp_tut_c4_s1':
        'Mo–Fr: Tritt der Liga bei, sammle bis zu 500 Vorbereitungspunkte durch regelmäßiges Lernen und halte mindestens 5 aktive Karten bereit.',
    'sp_tut_c4_s2':
        'Sa–So 15:30: Absolviere die 20 Online-KI-Prüfungsfragen aus deinen aktiven Karten.',
    'sp_tut_c4_s3':
        'So 16:00: Endstand & Platzierungen werden enthüllt! Bis 16:00 bleibt die Reihenfolge geheim.',
    'sp_tut_c4_tip':
        'Tipp: Tippe auf einen Teilnehmer in der Liga, um Abzeichen & Direktvergleiche anzusehen und Grüße zu senden!',
    'sp_tut_c5_tab': 'Profil & Global',
    'sp_tut_c5_title': '5. Globales Profil, Flaggen & 8 Sprachen',
    'sp_tut_c5_summary':
        'Passe Lerncharakter, Länderflagge und Oberflächensprache individuell an.',
    'sp_tut_c5_s1':
        'Öffne Profil → Öffentliches Profil bearbeiten, um Bereichs-Avatar und Flagge zu wählen.',
    'sp_tut_c5_s2':
        'Wechsle unter Einstellungen → App-Sprache jederzeit zwischen 8 Sprachen.',
    'sp_tut_c5_s3':
        'Mit „Land & Sprache automatisch erkennen“ übernimmst du deine Geräteeinstellung per Fingertipp.',
    'sp_tut_c5_tip':
        'Tipp: Nutze die Cloud-Synchronisierung in den Einstellungen zum Sichern und Wiederherstellen.',

    // Rewarded Ad Dialog
    'sp_ad_loading': 'Belohnungsanzeige wird geladen...',
    'sp_ad_dialog_title': 'Belohnungsanzeige (+{n} KI-Kontingent)',
    'sp_ad_promo_title': 'Recall Pro — Grenzenlos lernen',
    'sp_ad_promo_body':
        'Upgrade auf Recall Pro für geräteübergreifende Cloud-Synchronisierung, größeres Tageskontingent (50x/Tag) und werbefreies Lernen.',
    'sp_ad_done_hint':
        'Anzeige beendet! Tippe unten, um +{n} KI-Kontingent einzulösen.',
    'sp_ad_wait_hint':
        'Bitte noch {sec} Sekunden warten (nicht überspringbar), um +{n} KI-Kontingent zu erhalten...',
    'sp_ad_claim_btn': 'Fertig & +{n} KI-Kontingent einlösen',
    'sp_ad_running_btn': 'Anzeige läuft... ({sec} s)',

    // Main Navigation Shell
    'sp_quick_notes_title': 'Schnellnotizen',
    'sp_quick_notes_desc': 'Sofortkarten aus anderen Apps übernommen',

    // Dashboard
    'sp_due_badge': '{n} fällig',

    // Notifications, AI Service & Cloud Sync
    'sp_notif_daily_title': 'Zeit zum Karteikarten-Lernen',
    'sp_notif_daily_body':
        'Nimm dir ein paar Minuten Zeit, um dein Gedächtnis fit zu halten.',
    'sp_notif_channel_name': 'Lernerinnerungen',
    'sp_notif_channel_desc': 'Recall Erinnerungen für Karteikarten',
    'sp_notif_test_title': '🔔 Recall-Benachrichtigungen funktionieren!',
    'sp_notif_test_body':
        'Die Lernerinnerung ist aktiv und erinnert dich täglich an deine Wiederholung.',
    'sp_ai_err_401':
        'Bitte melde dich zuerst an, um diese KI-Funktion zu nutzen! (401)',
    'sp_ai_err_403': 'Zugriff vom KI-Server verweigert (403).',
    'sp_ai_err_404': 'KI-Dienst nicht gefunden (404).',
    'sp_ai_err_429':
        'KI-Anfragelimit erreicht (429). Bitte kurz warten und erneut versuchen.',
    'sp_ai_err_400': 'Anfrage vom KI-Server abgelehnt (400).',
    'sp_ai_err_code': 'Der KI-Server hat Statuscode {code} zurückgegeben.',
    'sp_ai_err_not_configured':
        'Der KI-Dienst ist auf dem Server/in der Cloud nicht konfiguriert. Nutze den Standard-Generator für Offline-Karten.',
    'sp_ai_err_empty_extract':
        'Die KI hat aus diesem Text keine Karten erstellt. Präzisiere die Notizen oder nutze den Standard-Generator.',
    'sp_ai_err_connect':
        'Verbindung zum KI-Dienst fehlgeschlagen. Prüfe Internetverbindung oder Serverkonfiguration ({err}).',
    'sp_ai_test_empty': 'Bitte gib zuerst KI-Zugangsdaten ein.',
    'sp_ai_test_invalid': 'Ungültiges Format der KI-Zugangsdaten.',
    'sp_ai_test_ok':
        'Mit dem KI-Dienst verbunden! Die Verbindung ist aktiv und einsatzbereit.',
    'sp_ai_test_fail':
        'KI-Server nicht erreichbar. Bitte prüfe deine Internetverbindung ({err}).',
    'sp_ai_mnemonic_fallback':
        '💡 Eselsbrücke: Verknüpfe den Klang von „{answer}“ mit einer markanten Szene zu „{question}“. Stell dir ein lustiges oder auffälliges Bild vor, damit es sofort hängenbleibt!',
    'sp_ai_parse_ok': 'Deine Antwort ist im Kern richtig.',
    'sp_ai_parse_wrong': 'Die Antwort ist noch nicht ganz richtig.',
    'sp_ai_eval_unconfigured': 'KI ist nicht konfiguriert',
    'sp_ai_parse_err_fmt':
        'Antwortformat der KI ({model}) konnte nicht gelesen werden.',
    'sp_ai_fb_quota_match':
        'Tägliches KI-Kontingent erreicht (lokaler Modus); die Antwort stimmt anhand von Schlüsselwörtern offenbar überein.',
    'sp_ai_fb_quota_miss':
        'Tägliches KI-Kontingent erreicht (lokaler Modus). Bitte mit der Musterlösung vergleichen.',
    'sp_ai_fb_unconf_match':
        'KI-Bewertung nicht konfiguriert; die Antwort stimmt anhand von Schlüsselwörtern offenbar überein.',
    'sp_ai_fb_unconf_miss':
        'KI-Bewertung nicht konfiguriert. Bitte mit der Musterlösung vergleichen.',
    'sp_ai_fb_err_match':
        '{reason} (Lokaler Modus: Antwort stimmt offenbar überein).',
    'sp_ai_fb_err_miss':
        '{reason} Bitte API-Schlüssel prüfen oder manuell vergleichen.',
    'sp_ai_fb_offline_match':
        'KI-Verbindung nicht verfügbar; die Antwort stimmt anhand von Schlüsselwörtern offenbar überein.',
    'sp_ai_fb_offline_miss':
        'KI-Verbindung nicht verfügbar. Bitte mit der Musterlösung vergleichen.',
    'sp_ai_exam_fb_empty':
        'Keine Antwort eingegeben. Nicht aufgeben – wiederhole diesen Stoff, damit du nächste Woche noch besser vorbereitet bist!',
    'sp_ai_exam_fb_great':
        'Stark! Deine Antwort trifft das Kernkonzept sehr genau. Weiter so!',
    'sp_ai_exam_fb_good':
        'Gut gemacht! Einige Schlüsselbegriffe stimmen schon. Ergänze noch ein paar Details!',
    'sp_ai_exam_fb_effort':
        'Dein Einsatz zählt! Sieh dir die Hauptnotizen dieser Karte noch einmal an, um das Konzept zu schärfen.',
    'sp_ai_exam_fb_short':
        'Die Antwort ist noch zu kurz oder ungenau. Lass uns dieses Deck Schritt für Schritt wiederholen!',
    'sp_cloud_sync_pro_only':
        'Cloud-Synchronisierung ist nur für Recall Pro-Abonnenten verfügbar.',
  },
};
