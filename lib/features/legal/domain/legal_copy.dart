enum LegalLanguage { english, indonesian }

enum LegalDocumentKind { privacy, terms }

class LegalSection {
  const LegalSection({required this.heading, required this.paragraphs});

  final String heading;
  final List<String> paragraphs;
}

class LegalDocument {
  const LegalDocument({
    required this.kind,
    required this.language,
    required this.title,
    required this.sections,
  });

  final LegalDocumentKind kind;
  final LegalLanguage language;
  final String title;
  final List<LegalSection> sections;
}

LegalDocument legalDocument(LegalDocumentKind kind, LegalLanguage language) {
  final documents = language == LegalLanguage.english ? _english : _indonesian;
  return documents[kind]!;
}

const _english = <LegalDocumentKind, LegalDocument>{
  LegalDocumentKind.privacy: LegalDocument(
    kind: LegalDocumentKind.privacy,
    language: LegalLanguage.english,
    title: 'Privacy Policy',
    sections: [
      LegalSection(
        heading: 'Who controls the data',
        paragraphs: [
          'The organization that issues your Manufex username is the controller of personal data processed in this app. Manufex is workplace software for production counting, quality checks, warehouse receipt, and label printing.',
          'Before a public store listing, that organization publishes its legal name, address, and a privacy contact in this policy. Until then, use the administrator who issued your username.',
        ],
      ),
      LegalSection(
        heading: 'This policy',
        paragraphs: [
          'Version 2026-10-17. The policy is stored in the app and can be read without a network connection. Settings records when you confirm that you have read this version. That acknowledgement is not the legal basis for processing. The bases are in the next sections.',
          'The same version should be hosted at a stable HTTPS address for Google Play and the App Store. Those stores require a URL even when the policy is also inside the app.',
        ],
      ),
      LegalSection(
        heading: 'Who this covers',
        paragraphs: [
          'The app is for workforce users: production operators, quality staff, warehouse staff, and administrators. It is not directed at children. Do not use it if you are under 18.',
        ],
      ),
      LegalSection(
        heading: 'Data the app processes',
        paragraphs: [
          'Account profile issued to you: display name, username, and role. The app does not let you create an account.',
          'A session token in encrypted device storage, and a local copy of that profile.',
          'Operational records you enter or scan: work orders, packaging, box counts, barcodes, QR payloads, quality reject scans, warehouse receipts, invoices, and returns. These codes identify products and boxes. They are not biometric identifiers.',
          'The Bluetooth name and address of a paired thermal printer, used only to print a label.',
          'Connectivity status, used to decide when a local change can sync.',
          'A photo you explicitly pick so a code can be read. The picture is not stored in Manufex and is not uploaded as a photo.',
          'The app does not collect an advertising identifier, contacts, precise location, or microphone audio. On Android 11 and earlier, the system may ask for location only because that version required it for Bluetooth scanning. Android 12 and later are not asked, and scan results are not used to locate you.',
        ],
      ),
      LegalSection(
        heading: 'Purposes and legal bases',
        paragraphs: [
          'The app authenticates your role, counts production, checks quality, receives and ships warehouse goods, prints labels, and keeps an offline copy that can sync to the organization database.',
          'Under the GDPR and UK GDPR, processing relies on Article 6(1)(b) where it is needed for the employment or service relationship under which the account was issued, Article 6(1)(f) for the organization\'s legitimate interest in manufacturing traceability, inventory accuracy, and quality records, and Article 6(1)(c) where a record must be kept for a legal obligation.',
          'Under Indonesia\'s Law No. 27 of 2022 on Personal Data Protection (UU PDP), processing relies on performance of a contract or the organization\'s legitimate interest for workplace operations (Article 20), and on a legal obligation where one applies. Consent is not the basis. Workplace access is not a free choice, so a consent checkbox would not be valid.',
        ],
      ),
      LegalSection(
        heading: 'Sensors and permissions',
        paragraphs: [
          'Camera: read a code on the line. The operating system asks the first time you open a scanner.',
          'Photos: one image you choose, through the system photo picker. The app does not request broad access to the gallery. This follows the Google Play Photo and Video Permissions policy and Apple\'s photo-library rules.',
          'Bluetooth: connect a paired printer and print a box label. Bluetooth is not used to track location.',
          'Internet: sync with the organization server over TLS. Cleartext traffic is disabled.',
        ],
      ),
      LegalSection(
        heading: 'Where data is stored',
        paragraphs: [
          'On the device, in application storage. The session token uses encrypted storage. Android cloud backup and device-to-device transfer of this app\'s data are turned off so credentials and floor records are not copied into a backup.',
          'If the organization has connected a server, operational records sync there over HTTPS. The organization chooses the region. A transfer outside your country is that organization\'s responsibility. Under GDPR Chapter V the transfer needs an adequacy decision, standard contractual clauses, or another lawful tool. Under UU PDP Article 56, a cross-border transfer follows the rules set by the Indonesian authority.',
        ],
      ),
      LegalSection(
        heading: 'How long data is kept',
        paragraphs: [
          'On this device, until you clear the local cache, uninstall the app, or an administrator clears it. Clearing the cache removes local operational copies; the next sync can refill them. The signed-in session stays until you sign out or uninstall.',
          'Records already stored on the organization server remain until that organization deletes them. There is no self-service account registration, so there is no in-app account to delete. Ask the administrator to close an issued account. Google Play and Apple require in-app account deletion only for apps that let people create accounts.',
        ],
      ),
      LegalSection(
        heading: 'Your rights',
        paragraphs: [
          'Where the GDPR, UK GDPR, or UU PDP applies, you can ask the controller for access, correction, deletion, restriction, objection, and a copy of data you provided. You can lodge a complaint with a supervisory authority: a data protection authority in the EEA, the ICO in the UK, or the institution designated under the UU PDP in Indonesia.',
          'In the app, the profile sheet shows the name, username, and role of the session. Reports can be shared from the device as a copy of operational data. Clear cache in Settings removes the local operational cache and keeps you signed in. It does not delete server records or the issued account.',
        ],
      ),
      LegalSection(
        heading: 'Security and sharing',
        paragraphs: [
          'Release builds are code-shrunk. Traffic uses TLS. Access inside the app is limited by role. There is no advertising SDK and no cross-app tracking.',
          'Data is not sold and is not shared with advertisers or data brokers. It is processed by the organization that issued the account and by infrastructure that organization configures, including its database host and a Bluetooth printer on the floor. A printed label contains the work-order id, box number, quantity, and QR payload.',
        ],
      ),
      LegalSection(
        heading: 'Changes',
        paragraphs: [
          'When this policy changes in a way that affects what the app does, the version date changes and Settings asks you to confirm it again.',
        ],
      ),
    ],
  ),
  LegalDocumentKind.terms: LegalDocument(
    kind: LegalDocumentKind.terms,
    language: LegalLanguage.english,
    title: 'Terms of Use',
    sections: [
      LegalSection(
        heading: 'Workplace use',
        paragraphs: [
          'Manufex is provided to people whose username was issued by the deploying organization. Do not share that username or password. These terms do not replace an employment contract or another agreement you have with that organization.',
        ],
      ),
      LegalSection(
        heading: 'Acceptable use',
        paragraphs: [
          'Use the app for the production, quality, and warehouse work you were assigned. Do not bypass role limits, interfere with scanning, or submit a record you know is false. Operational records may be used for traceability and quality. You are responsible for the scans and quantities you confirm.',
        ],
      ),
      LegalSection(
        heading: 'Availability',
        paragraphs: [
          'The floor can keep working offline. Sync depends on the organization server and the network. Treat a failed print as an unprinted label until a successful print is confirmed.',
        ],
      ),
      LegalSection(
        heading: 'Device data',
        paragraphs: [
          'You can clear the local operational cache from Settings → Storage. Server records and issued accounts are administered by the organization. Read the Privacy Policy for what is stored and which rights apply.',
        ],
      ),
      LegalSection(
        heading: 'Google Play Protect and device safety',
        paragraphs: [
          'Manufex requests only the runtime permissions required for floor operations: Camera to scan production and warehouse barcodes, and Bluetooth to connect to a paired thermal label printer. Permission prompts appear only when you initiate a scan or printer connection.',
          'The app does not use Accessibility Services, Device Administrator privileges, background location, SMS or call log access, screen overlays, or silent package installation. Release builds are digitally signed with the publisher\'s release certificate, enforce HTTPS/TLS via Android Network Security Config, and disable cleartext traffic.',
          'If you install an APK outside Google Play, verify that the package comes directly from your organization administrator and leave Google Play Protect enabled on the device.',
        ],
      ),
      LegalSection(
        heading: 'Liability',
        paragraphs: [
          'To the extent the law allows, the publisher does not warrant uninterrupted service. Nothing in these terms limits liability that cannot legally be limited, including liability for fraud or for death or personal injury caused by negligence.',
        ],
      ),
    ],
  ),
};

const _indonesian = <LegalDocumentKind, LegalDocument>{
  LegalDocumentKind.privacy: LegalDocument(
    kind: LegalDocumentKind.privacy,
    language: LegalLanguage.indonesian,
    title: 'Kebijakan Privasi',
    sections: [
      LegalSection(
        heading: 'Pengendali data',
        paragraphs: [
          'Organisasi yang menerbitkan nama pengguna Manufex Anda adalah pengendali data pribadi yang diproses di aplikasi ini. Manufex adalah perangkat lunak tempat kerja untuk hitung produksi, pemeriksaan mutu, penerimaan gudang, dan pencetakan label.',
          'Sebelum aplikasi ditayangkan di toko publik, organisasi itu mencantumkan nama hukum, alamat, dan kontak privasi pada kebijakan ini. Sampai saat itu, hubungi administrator yang menerbitkan nama pengguna Anda.',
        ],
      ),
      LegalSection(
        heading: 'Kebijakan ini',
        paragraphs: [
          'Versi 2026-10-17. Teks ini tersimpan di aplikasi dan dapat dibaca tanpa jaringan. Layar Pengaturan mencatat ketika Anda mengonfirmasi bahwa versi ini telah dibaca. Pengakuan itu bukan dasar hukum pemrosesan. Dasar hukumnya ada di bagian berikut.',
          'Versi yang sama perlu dihosting pada alamat HTTPS yang tetap untuk Google Play dan App Store. Kedua toko meminta URL meskipun kebijakan juga ada di dalam aplikasi.',
        ],
      ),
      LegalSection(
        heading: 'Siapa yang tercakup',
        paragraphs: [
          'Aplikasi ini untuk pengguna tenaga kerja: operator produksi, staf mutu, staf gudang, dan administrator. Aplikasi tidak ditujukan kepada anak. Jangan gunakan jika Anda berusia di bawah 18 tahun.',
        ],
      ),
      LegalSection(
        heading: 'Data yang diproses',
        paragraphs: [
          'Profil akun yang diterbitkan untuk Anda: nama tampilan, nama pengguna, dan peran. Aplikasi tidak menyediakan pembuatan akun sendiri.',
          'Token sesi di penyimpanan perangkat yang dienkripsi, serta salinan lokal profil tersebut.',
          'Catatan operasional yang Anda masukkan atau pindai: perintah kerja, kemasan, isi box, barcode, muatan QR, pemindaian tolak mutu, penerimaan gudang, faktur, dan retur. Kode ini mengidentifikasi produk dan box, bukan biometrik.',
          'Nama dan alamat Bluetooth printer thermal yang sudah dipasangkan, hanya untuk mencetak label.',
          'Status koneksi jaringan, untuk memutuskan kapan perubahan lokal dapat disinkronkan.',
          'Foto yang Anda pilih sendiri agar sebuah kode dapat dibaca. Gambar itu tidak disimpan di Manufex dan tidak diunggah sebagai foto.',
          'Aplikasi tidak mengumpulkan ID iklan, kontak, lokasi presisi, atau audio mikrofon. Di Android 11 dan yang lebih lama, sistem dapat meminta lokasi hanya karena versi itu mensyaratkannya untuk pemindaian Bluetooth. Android 12 dan yang lebih baru tidak diminta, dan hasil pindaian tidak dipakai untuk melacak lokasi Anda.',
        ],
      ),
      LegalSection(
        heading: 'Tujuan dan dasar hukum',
        paragraphs: [
          'Aplikasi mengautentikasi peran, menghitung produksi, memeriksa mutu, menerima dan mengeluarkan barang gudang, mencetak label, serta menyimpan salinan luring yang dapat disinkronkan ke basis data organisasi.',
          'Berdasarkan GDPR dan UK GDPR, pemrosesan bersandar pada Pasal 6(1)(b) bila diperlukan untuk hubungan kerja atau jasa yang mendasari penerbitan akun, Pasal 6(1)(f) untuk kepentingan yang sah organisasi dalam ketertelusuran produksi, akurasi persediaan, dan catatan mutu, serta Pasal 6(1)(c) bila suatu catatan wajib disimpan karena kewajiban hukum.',
          'Berdasarkan Undang-Undang Nomor 27 Tahun 2022 tentang Pelindungan Data Pribadi (UU PDP), pemrosesan bersandar pada pelaksanaan kontrak atau kepentingan yang sah organisasi untuk operasi tempat kerja (Pasal 20), dan pada kewajiban hukum bila ada. Persetujuan tidak dijadikan dasar. Akses di tempat kerja bukan pilihan yang bebas, sehingga kotak persetujuan tidak sah sebagai dasar.',
        ],
      ),
      LegalSection(
        heading: 'Sensor dan izin',
        paragraphs: [
          'Kamera: membaca kode di lini. Sistem operasi meminta izin saat pemindai pertama kali dibuka.',
          'Foto: satu gambar yang Anda pilih lewat pemilih foto sistem. Aplikasi tidak meminta akses luas ke galeri. Ini mengikuti kebijakan Izin Foto dan Video Google Play serta aturan pustaka foto Apple.',
          'Bluetooth: menghubungkan printer yang sudah dipasangkan dan mencetak label box. Bluetooth tidak dipakai untuk melacak lokasi.',
          'Internet: sinkronisasi ke server organisasi melalui TLS. Lalu lintas cleartext dimatikan.',
        ],
      ),
      LegalSection(
        heading: 'Tempat penyimpanan',
        paragraphs: [
          'Di perangkat, dalam penyimpanan aplikasi. Token sesi memakai penyimpanan terenkripsi. Cadangan awan Android dan pemindahan data aplikasi antarperangkat dimatikan agar kredensial dan catatan lini produksi tidak ikut tercadangkan.',
          'Jika organisasi menghubungkan server, catatan operasional disinkronkan ke sana melalui HTTPS. Organisasi memilih wilayah server. Transfer ke luar negeri menjadi tanggung jawab organisasi itu. Berdasarkan Bab V GDPR, transfer memerlukan keputusan kecukupan, klausul kontrak standar, atau alat hukum lain. Berdasarkan Pasal 56 UU PDP, transfer lintas batas mengikuti ketentuan lembaga yang berwenang di Indonesia.',
        ],
      ),
      LegalSection(
        heading: 'Jangka waktu',
        paragraphs: [
          'Di perangkat ini, sampai Anda menghapus cache lokal, menghapus pemasangan aplikasi, atau administrator membersihkannya. Menghapus cache menghilangkan salinan operasional lokal; sinkron berikutnya dapat mengisinya lagi. Sesi masuk tetap aktif sampai Anda keluar atau menghapus pemasangan.',
          'Catatan yang sudah tersimpan di server organisasi tetap ada sampai organisasi itu menghapusnya. Tidak ada pendaftaran akun mandiri, jadi tidak ada akun di dalam aplikasi yang dapat dihapus sendiri. Minta administrator untuk menutup akun yang diterbitkan. Google Play dan Apple mewajibkan penghapusan akun di dalam aplikasi hanya bila aplikasi mengizinkan orang membuat akun.',
        ],
      ),
      LegalSection(
        heading: 'Hak Anda',
        paragraphs: [
          'Bila GDPR, UK GDPR, atau UU PDP berlaku, Anda dapat meminta pengendali untuk akses, perbaikan, penghapusan, pembatasan, keberatan, dan salinan data yang Anda berikan. Anda dapat mengajukan keluhan kepada otoritas pengawas: otoritas pelindungan data di EEA, ICO di Britania Raya, atau lembaga yang ditunjuk berdasarkan UU PDP di Indonesia.',
          'Di aplikasi, lembar profil menampilkan nama, nama pengguna, dan peran sesi. Laporan dapat dibagikan dari perangkat sebagai salinan data operasional. Hapus cache di Pengaturan menghapus cache operasional lokal dan tetap membuat Anda masuk. Tindakan itu tidak menghapus catatan server atau akun yang diterbitkan.',
        ],
      ),
      LegalSection(
        heading: 'Keamanan dan pembagian',
        paragraphs: [
          'Build rilis dikecilkan kodenya. Lalu lintas memakai TLS. Akses di dalam aplikasi dibatasi menurut peran. Tidak ada SDK iklan dan tidak ada pelacakan lintas aplikasi.',
          'Data tidak dijual dan tidak dibagikan kepada pengiklan atau broker data. Data diproses oleh organisasi yang menerbitkan akun dan oleh infrastruktur yang organisasi itu atur, termasuk host basis data dan printer Bluetooth di lantai. Label yang dicetak memuat id perintah kerja, nomor box, jumlah, dan muatan QR.',
        ],
      ),
      LegalSection(
        heading: 'Perubahan',
        paragraphs: [
          'Bila kebijakan ini berubah dengan cara yang memengaruhi apa yang dilakukan aplikasi, tanggal versi berubah dan layar Pengaturan meminta konfirmasi lagi.',
        ],
      ),
    ],
  ),
  LegalDocumentKind.terms: LegalDocument(
    kind: LegalDocumentKind.terms,
    language: LegalLanguage.indonesian,
    title: 'Ketentuan Penggunaan',
    sections: [
      LegalSection(
        heading: 'Penggunaan tempat kerja',
        paragraphs: [
          'Manufex disediakan bagi orang yang nama penggunanya diterbitkan oleh organisasi yang memasang aplikasi. Jangan membagikan nama pengguna atau kata sandi itu. Ketentuan ini tidak menggantikan kontrak kerja atau perjanjian lain Anda dengan organisasi tersebut.',
        ],
      ),
      LegalSection(
        heading: 'Penggunaan yang diizinkan',
        paragraphs: [
          'Gunakan aplikasi untuk pekerjaan produksi, mutu, dan gudang yang ditugaskan kepada Anda. Jangan melewati batas peran, mengganggu pemindaian, atau mengirim catatan yang Anda ketahui salah. Catatan operasional dapat dipakai untuk ketertelusuran dan mutu. Anda bertanggung jawab atas pindaian dan jumlah yang Anda konfirmasi.',
        ],
      ),
      LegalSection(
        heading: 'Ketersediaan',
        paragraphs: [
          'Lini produksi dapat terus bekerja secara luring. Sinkronisasi bergantung pada server organisasi dan jaringan. Anggap pencetakan yang gagal sebagai label yang belum tercetak sampai pencetakan berhasil dikonfirmasi.',
        ],
      ),
      LegalSection(
        heading: 'Data perangkat',
        paragraphs: [
          'Anda dapat menghapus cache operasional lokal dari Pengaturan → Penyimpanan. Catatan server dan akun yang diterbitkan dikelola oleh organisasi. Baca Kebijakan Privasi untuk mengetahui data yang disimpan dan hak yang berlaku.',
        ],
      ),
      LegalSection(
        heading: 'Google Play Protect dan keamanan perangkat',
        paragraphs: [
          'Manufex hanya meminta izin waktu jalan (runtime) yang dibutuhkan untuk operasi lini: Kamera untuk memindai barcode produksi dan gudang, serta Bluetooth untuk terhubung ke printer label thermal yang sudah dipasangkan. Permintaan izin hanya muncul saat Anda memulai pemindaian atau menghubungkan printer.',
          'Aplikasi ini tidak menggunakan Layanan Aksesibilitas (Accessibility Service), hak Administrator Perangkat, lokasi latar belakang, akses SMS atau log panggilan, hamparan layar (overlay), maupun pemasangan paket diam-diam. Build rilis ditandatangani secara digital dengan sertifikat rilis resmi penerbit, mewajibkan HTTPS/TLS melalui konfigurasi keamanan jaringan Android, dan mematikan lalu lintas cleartext.',
          'Jika Anda memasang berkas APK di luar Google Play, pastikan paket tersebut diperoleh langsung dari administrator organisasi Anda dan tetap aktifkan Google Play Protect di perangkat.',
        ],
      ),
      LegalSection(
        heading: 'Tanggung jawab',
        paragraphs: [
          'Sepanjang hukum mengizinkan, penerbit tidak menjamin layanan tanpa gangguan. Tidak ada ketentuan di sini yang membatasi tanggung jawab yang tidak boleh dibatasi oleh hukum, termasuk tanggung jawab atas penipuan atau atas kematian maupun cedera akibat kelalaian.',
        ],
      ),
    ],
  ),
};
