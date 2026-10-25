import 'package:flutter/widgets.dart';
import 'package:manufex/app/locale/app_strings.dart';
import 'package:manufex/features/bom/domain/bom_models.dart';

class BomCopy {
  const BomCopy(this.indonesian);

  final bool indonesian;

  static BomCopy of(BuildContext context) {
    return BomCopy(AppStrings.of(context).indonesian);
  }

  String get intro => indonesian
      ? 'Jumlah tiap bahan dihitung untuk kuantitas dasar, lalu susut menaikkan kebutuhan secara otomatis.'
      : 'Each material quantity is for the base quantity, then scrap raises the requirement automatically.';
  String get productionField => indonesian
      ? 'Bidang produksi perusahaan'
      : 'Company production field';
  String get productionFieldHelp => indonesian
      ? 'Pilih bidang tempat perusahaan berproduksi. Formula memakai basis dan susut yang sesuai bidang produk itu.'
      : 'Choose the field this company produces in. Formulas use the base quantity and scrap that fit that product field.';

  String get formulas => indonesian ? 'Formula' : 'Formulas';
  String get materials => indonesian ? 'Material' : 'Materials';
  String get units => indonesian ? 'Satuan' : 'Units';
  String get emptyFormulas => indonesian
      ? 'Belum ada formula. Inventory mendaftarkan produk jadi, lalu resepnya disusun di sini.'
      : 'No formulas yet. Inventory registers the finished good, then the recipe is written here.';
  String get emptyMaterials => indonesian
      ? 'Belum ada material. Produk jadi dan bahan baku didaftarkan di sini sebelum dipakai resep.'
      : 'No materials yet. Register finished goods and raw materials here before a recipe can use them.';
  String get addFormula => indonesian ? 'Formula baru' : 'New formula';
  String get formulaAssist => indonesian ? 'Susun dengan bantuan' : 'Draft with help';
  String get formulaAssistHint => indonesian
      ? 'Sebut produk katalog dan target produksi. Contoh: work order sepatu 10 pcs.'
      : 'Name the catalog product and the production target. Example: work order for 10 shoes.';
  String get formulaAssistNoRecipe => indonesian
      ? 'Produk katalog ini belum punya formula. Buat resepnya dulu, lalu hitung targetnya.'
      : 'This catalog product has no formula yet. Create the recipe, then calculate the target.';
  String get formulaAssistCovered => indonesian
      ? 'Stok bahan mencukupi target ini.'
      : 'Material stock covers this target.';
  String get formulaAssistMissing => indonesian
      ? 'Kunci Gemini belum diatur. Salin gemini.env.example.json menjadi gemini.env.json, isi kuncinya, lalu jalankan aplikasi dengan berkas itu.'
      : 'The Gemini key is not set. Copy gemini.env.example.json to gemini.env.json, add the key, then run the app with that file.';
  String get formulaAssistSend => indonesian ? 'Kirim' : 'Send';
  String get formulaAssistWaiting => indonesian
      ? 'Menyusun tampilan formula...'
      : 'Drafting the formula...';
  String get formulaAssistInvalid => indonesian
      ? 'Kode atau satuan di draf ini tidak ada di stok.'
      : 'A code or unit in this draft is not in stock.';

  String formulaAssistSaved(String code) {
    return indonesian ? 'Draf $code tersimpan.' : 'Draft $code is saved.';
  }
  String get addMaterial => indonesian ? 'Tambah stok' : 'Add stock';
  String get editStock => indonesian ? 'Ubah stok' : 'Edit stock';
  String get addUnit => indonesian ? 'Satuan khusus' : 'Custom unit';
  String get code => indonesian ? 'Kode' : 'Code';
  String get name => indonesian ? 'Nama' : 'Name';
  String get version => indonesian ? 'Versi' : 'Version';
  String get baseQuantity => indonesian ? 'Kuantitas dasar' : 'Base quantity';
  String get notes => indonesian ? 'Catatan' : 'Notes';
  String get parent => indonesian ? 'Produk induk' : 'Parent product';
  String get chooseParent => indonesian
      ? 'Pilih produk katalog'
      : 'Choose a catalog product';
  String get component => indonesian ? 'Bahan' : 'Material';
  String get chooseComponent => indonesian ? 'Pilih bahan' : 'Choose a material';
  String get quantity => indonesian ? 'Kuantitas' : 'Quantity';
  String get unit => indonesian ? 'Satuan' : 'Unit';
  String get scrap => indonesian ? 'Susut %' : 'Scrap %';
  String get level => indonesian ? 'Level' : 'Level';
  String get phase => indonesian ? 'Fase' : 'Phase';
  String get phaseHint => indonesian
      ? 'Opsional, misalnya Potong atau Campur'
      : 'Optional, for example Cut or Mix';
  String get addLine => indonesian ? 'Tambah bahan' : 'Add material';
  String get saveLine => indonesian ? 'Simpan bahan' : 'Save material';
  String get save => indonesian ? 'Simpan' : 'Save';
  String get delete => indonesian ? 'Hapus' : 'Delete';
  String get revise => indonesian ? 'Revisi baru' : 'New revision';
  String get deprecate => indonesian ? 'Tidak dipakai' : 'Deprecate';
  String get cancel => indonesian ? 'Batal' : 'Cancel';
  String get close => indonesian ? 'Tutup' : 'Close';
  String get search => indonesian ? 'Cari' : 'Search';
  String get noMatch => indonesian ? 'Tidak ada yang cocok.' : 'Nothing matches.';
  String get lines => indonesian ? 'Bahan resep' : 'Recipe lines';
  String get needsTitle => indonesian
      ? 'Kebutuhan yang harus disediakan'
      : 'Materials to issue';
  String get needsEmpty => indonesian
      ? 'Belum ada bahan yang dihitung.'
      : 'No materials calculated yet.';
  String get orderQuantity => indonesian ? 'Jumlah produksi' : 'Production quantity';
  String get scrapIncluded => indonesian
      ? 'Angka ini sudah termasuk susut.'
      : 'This figure already includes scrap.';
  String get quantityBasis => indonesian
      ? 'Tiap jumlah berlaku untuk kuantitas dasar. Bahan pada level berikutnya tetap dihitung ke produk induk, bukan dikali lagi dengan rakitan di atasnya. Jika sub-assembly punya formula sendiri, jangan tulis ulang bahan penyusunnya di sini.'
      : 'Each quantity is for the base quantity. A lower level is still counted against the parent product, not multiplied again by the assembly above it. If a sub-assembly has its own formula, do not repeat its components here.';
  String get lineBasis => indonesian
      ? 'Jumlah untuk kuantitas dasar.'
      : 'Quantity for the base quantity.';
  String get decimalHint => indonesian
      ? 'Ketik 1000 atau 1,5. Titik ribuan tidak dipakai: 1.000 dibaca sebagai 1.'
      : 'Type 1000 or 1.5. Thousand separators are not used.';
  String get lockedNote => indonesian
      ? 'Versi yang sudah aktif atau ditutup tidak diubah. Buat revisi baru untuk resep yang berbeda.'
      : 'An active or deprecated version stays unchanged. Create a new revision for a different recipe.';
  String get systemUnit => indonesian
      ? 'Satuan standar tidak diubah.'
      : 'A standard unit stays unchanged.';
  String get factor => indonesian ? 'Faktor ke satuan dasar' : 'Factor to the base unit';
  String get activeItem => indonesian ? 'Aktif di stok' : 'Active in stock';
  String get description => indonesian ? 'Deskripsi' : 'Description';
  String get readAs => indonesian ? 'Dibaca' : 'Read as';
  String get invalidNumber => indonesian ? 'Angka tidak valid.' : 'Not a valid number.';
  String get grossForBase => indonesian ? 'Kotor untuk basis' : 'Gross for the base';
  String get itemKind => indonesian ? 'Jenis' : 'Kind';
  String get noParentYet => indonesian
      ? 'Nama produk induk diambil dari katalog admin, bukan dari stok inventory.'
      : 'The parent name comes from the admin catalog, not from inventory stock.';
  String get parentListEmpty => indonesian
      ? 'Belum ada produk di katalog admin. Daftarkan produk di sana, lalu pilih lagi.'
      : 'The admin catalog has no product yet. Register it there, then choose it here.';
  String get stockCovers => indonesian
      ? 'Kebutuhan ini tidak melebihi stok.'
      : 'This requirement does not exceed stock.';
  String get saveShortageNote => indonesian
      ? 'Simpan kekurangan ke catatan'
      : 'Save the shortage to notes';
  String shortageLine(String code, String short, String unit) {
    return indonesian
        ? '$code kurang $short $unit'
        : '$code is short $short $unit';
  }

  String demandNote({
    required String product,
    required String quantity,
    required String unit,
    required String demand,
    required List<String> shortages,
  }) {
    final target = indonesian
        ? 'Target $quantity $unit untuk $demand $product.'
        : 'Target $quantity $unit for $demand $product.';
    if (shortages.isEmpty) {
      return indonesian
          ? '$target Stok bahan mencukupi.'
          : '$target Material stock covers it.';
    }
    final gap = shortages.join('; ');
    return indonesian ? '$target Kekurangan: $gap.' : '$target Shortage: $gap.';
  }
  String get stock => indonesian ? 'Stok' : 'Stock';
  String get category => indonesian ? 'Kategori' : 'Category';
  String get lastChanged => indonesian ? 'Terakhir diubah' : 'Last changed';
  String get inventoryTitle => indonesian
      ? 'Stok bahan dan barang perlengkapan'
      : 'Materials and supplies stock';
  String get emptyStock => indonesian
      ? 'Belum ada stok. Tambahkan nama, kategori, jumlah, dan satuan.'
      : 'Nothing in stock yet. Add a name, a category, a quantity, and a unit.';
  String get emptyCategory => indonesian
      ? 'Tidak ada di kategori ini.'
      : 'Nothing in this category.';
  String get homeTab => indonesian ? 'Beranda' : 'Home';
  String get catalogTab => indonesian ? 'Katalog' : 'Catalog';
  String get historyTab => indonesian ? 'Riwayat' : 'History';
  String get inventoryLead => indonesian
      ? 'Catat bahan dan barang perlengkapan yang ada di tangan.'
      : 'Keep materials and supplies on hand in one place.';
  String get itemCount => indonesian ? 'Jumlah' : 'Items';
  String get outOfStock => indonesian ? 'Habis' : 'Out';
  String get needsAttention => indonesian ? 'Perlu diisi' : 'Needs restock';
  String get stockHealthy => indonesian
      ? 'Semua stok masih ada.'
      : 'Every item still has stock.';
  String get searchStock => indonesian ? 'Cari nama atau kode' : 'Search name or code';
  String get noStockMatch => indonesian
      ? 'Tidak ada yang cocok.'
      : 'Nothing matches that filter.';
  String get onHand => indonesian ? 'Di tangan' : 'On hand';
  String get inStock => indonesian ? 'Tersedia' : 'In stock';
  String get stockDetail => indonesian ? 'Rincian stok' : 'Stock details';
  String get historyEmpty => indonesian
      ? 'Belum ada perubahan. Stok yang diubah muncul di sini.'
      : 'No changes yet. Updated stock shows up here.';
  String get openCatalog => indonesian ? 'Buka katalog' : 'Open catalog';
  String get missingStock => indonesian
      ? 'Stok ini tidak ada lagi.'
      : 'This stock item is gone.';

  String greeting(int hour) {
    if (hour < 12) return indonesian ? 'Selamat pagi' : 'Good morning';
    if (hour < 18) return indonesian ? 'Selamat siang' : 'Good afternoon';
    return indonesian ? 'Selamat malam' : 'Good evening';
  }

  String stockLine(String quantity, String unit) {
    final amount = unit.isEmpty ? quantity : '$quantity $unit';
    return indonesian ? 'Stok $amount' : 'Stock $amount';
  }
  String get newUnit => indonesian ? 'Satuan baru' : 'New unit';
  String get all => indonesian ? 'Semua' : 'All';
  String get missingFormula => indonesian
      ? 'Formula ini tidak ada lagi.'
      : 'This formula is no longer here.';
  String get back => indonesian ? 'Kembali' : 'Back';
  String get deleteFormula => indonesian ? 'Hapus formula draf?' : 'Delete this draft?';
  String get deleteMaterial => indonesian ? 'Hapus dari stok?' : 'Remove from stock?';
  String get deleteUnit => indonesian ? 'Hapus satuan khusus?' : 'Delete this custom unit?';

  String recipeSentence(String quantity, String unit, String product) {
    return indonesian
        ? 'Resep ini membuat $quantity $unit $product.'
        : 'This recipe makes $quantity $unit of $product.';
  }

  String factorHelp(String code, String base) {
    return indonesian
        ? '1 $code sama dengan berapa $base.'
        : 'How many $base are in 1 $code.';
  }

  String scrapSuggestion(String percent) {
    return indonesian ? 'Pakai susut $percent%' : 'Use $percent% scrap';
  }

  String sectorHint(ManufacturingSector sector) {
    return switch (sector) {
      ManufacturingSector.food => indonesian
          ? 'Makanan: basis 1 kg atau 100 kg membuat bahan mikro seperti pewarna tetap presisi. Susut proses sering sekitar 2%.'
          : 'Food: a base of 1 kg or 100 kg keeps micro ingredients such as color precise. Process scrap is often about 2%.',
      ManufacturingSector.beverage => indonesian
          ? 'Minuman: basis 1 L, 100 L, atau 1.000 L. Pewarna dan perisa tetap dalam mililiter atau gram, satu dimensi dengan stoknya.'
          : 'Beverage: a base of 1 L, 100 L, or 1,000 L. Color and flavor stay in milliliters or grams, the same dimension as their stock unit.',
      ManufacturingSector.automotive => indonesian
          ? 'Otomotif: basis 1 pcs. Level 1 untuk sub-assembly. Beri formula sendiri pada setengah jadi agar komponen di bawahnya terurai.'
          : 'Automotive: a base of 1 pcs. Level 1 is the sub-assembly. Give the semi-finished item its own formula so its parts explode.',
      ManufacturingSector.textile => indonesian
          ? 'Tekstil: kain dalam meter atau m². Susut potong sering 5%. Isi persen susut agar kebutuhan naik sendiri.'
          : 'Textile: fabric in meters or m². Cutting scrap is often 5%. Enter the scrap percent so the requirement rises on its own.',
      ManufacturingSector.garment => indonesian
          ? 'Garmen: basis 1 pcs. Kain dalam meter, aksesoris dalam pcs. Susut pola sering sekitar 5%.'
          : 'Garment: a base of 1 pcs. Fabric in meters, trims in pieces. Pattern scrap is often about 5%.',
      ManufacturingSector.footwear => indonesian
          ? 'Alas kaki: basis 1 pcs atau 1 pasang. Sol dan aksesori dalam pcs, kulit atau kain dalam meter. Susut potong sering sekitar 5%.'
          : 'Footwear: a base of 1 pcs or 1 pair. Soles and trims in pieces, leather or fabric in meters. Cutting scrap is often about 5%.',
      ManufacturingSector.furniture => indonesian
          ? 'Furnitur: basis 1 pcs. Papan dalam m², kayu dalam meter, hardware dalam pcs. Susut potong sering sekitar 3%.'
          : 'Furniture: a base of 1 pcs. Board in m², timber in meters, hardware in pieces. Cutting scrap is often about 3%.',
      ManufacturingSector.electronics => indonesian
          ? 'Elektronik: basis 1 pcs. Komponen dalam pcs. Modul dan PCB yang dirakit sendiri memakai formula terpisah.'
          : 'Electronics: a base of 1 pcs. Components are in pieces. Modules and boards you assemble use a separate formula.',
      ManufacturingSector.general => indonesian
          ? 'Satuan bahan harus satu dimensi dengan satuan stoknya. Pcs, kg, liter, meter, dan m² tidak saling dikonversi.'
          : 'A material unit must share a dimension with its stock unit. Pieces, kilograms, liters, meters, and m² do not convert into each other.',
    };
  }

  String statusLabel(BomStatus status) {
    return switch (status) {
      BomStatus.draft => indonesian ? 'Draf' : 'Draft',
      BomStatus.active => indonesian ? 'Aktif' : 'Active',
      BomStatus.deprecated => indonesian ? 'Tidak dipakai' : 'Deprecated',
    };
  }

  String categoryLabel(StockCategory category) {
    return switch (category) {
      StockCategory.material => indonesian ? 'Bahan' : 'Materials',
      StockCategory.supplies => indonesian
          ? 'Barang perlengkapan'
          : 'Supplies',
    };
  }

  String kindLabel(ItemKind kind) {
    return switch (kind) {
      ItemKind.finished => indonesian ? 'Produk jadi' : 'Finished good',
      ItemKind.semiFinished => indonesian ? 'Setengah jadi' : 'Semi-finished',
      ItemKind.raw => indonesian ? 'Bahan baku' : 'Raw material',
      ItemKind.packaging => indonesian ? 'Kemasan' : 'Packaging',
    };
  }

  String sectorLabel(ManufacturingSector sector) {
    return switch (sector) {
      ManufacturingSector.food => indonesian ? 'Makanan' : 'Food',
      ManufacturingSector.beverage => indonesian ? 'Minuman' : 'Beverage',
      ManufacturingSector.automotive => indonesian ? 'Otomotif' : 'Automotive',
      ManufacturingSector.textile => indonesian ? 'Tekstil' : 'Textile',
      ManufacturingSector.garment => indonesian ? 'Garmen' : 'Garment',
      ManufacturingSector.footwear => indonesian ? 'Alas kaki' : 'Footwear',
      ManufacturingSector.furniture => indonesian ? 'Furnitur' : 'Furniture',
      ManufacturingSector.electronics => indonesian ? 'Elektronik' : 'Electronics',
      ManufacturingSector.general => indonesian ? 'Umum' : 'General',
    };
  }

  String dimensionLabel(MeasureDimension dimension) {
    return switch (dimension) {
      MeasureDimension.count => indonesian ? 'Jumlah' : 'Count',
      MeasureDimension.mass => indonesian ? 'Massa' : 'Mass',
      MeasureDimension.volume => indonesian ? 'Volume' : 'Volume',
      MeasureDimension.length => indonesian ? 'Panjang' : 'Length',
      MeasureDimension.area => indonesian ? 'Luas' : 'Area',
    };
  }

  String roleLabel(String role) {
    return switch (role) {
      'exploded' => indonesian ? 'Diurai dari formulanya' : 'Exploded from its formula',
      'phantom' => indonesian ? 'Tidak dibeli, diurai di resep ini' : 'Not issued, exploded in this recipe',
      _ => indonesian ? 'Disediakan' : 'Issued',
    };
  }

  String issue(BomIssue issue) {
    final subject = issue.subject;
    final named = subject.isEmpty ? '' : ' $subject';
    return switch (issue.code) {
      'code_required' => indonesian ? 'Kode wajib diisi.' : 'Code is required.',
      'code_invalid' => indonesian
          ? 'Kode hanya huruf, angka, dan tanda hubung.'
          : 'Use letters, digits, and hyphens in the code.',
      'code_taken' => indonesian
          ? 'Kode itu sudah dipakai.'
          : 'That code is already used.',
      'name_required' => indonesian ? 'Nama wajib diisi.' : 'Name is required.',
      'name_too_long' => indonesian ? 'Nama terlalu panjang.' : 'Name is too long.',
      'description_too_long' => indonesian
          ? 'Deskripsi terlalu panjang.'
          : 'Description is too long.',
      'parent_required' => indonesian
          ? 'Pilih produk induk.'
          : 'Choose the parent product.',
      'parent_missing' => indonesian
          ? 'Produk induk tidak ditemukan.'
          : 'The parent product was not found.',
      'parent_inactive' => indonesian
          ? 'Produk$parent tidak aktif.'
          : 'Product$named is inactive.',
      'parent_not_makeable' => indonesian
          ? 'Produk$parent harus produk jadi atau setengah jadi.'
          : 'Product$named must be finished or semi-finished.',
      'version_required' => indonesian ? 'Versi wajib diisi.' : 'Version is required.',
      'version_invalid' => indonesian
          ? 'Versi seperti 1.0 atau 1.1.'
          : 'Use a version such as 1.0 or 1.1.',
      'version_taken' => indonesian
          ? 'Versi ini sudah ada untuk produk yang sama.'
          : 'This version already exists for the same product.',
      'base_quantity_invalid' => indonesian
          ? 'Kuantitas dasar harus lebih dari nol.'
          : 'Base quantity has to be greater than zero.',
      'base_uom_missing' => indonesian
          ? 'Pilih satuan kuantitas dasar.'
          : 'Choose the base quantity unit.',
      'base_uom_mismatch' => indonesian
          ? 'Satuan dasar harus satu dimensi dengan satuan stok produk.'
          : 'The base unit must share a dimension with the product stock unit.',
      'lines_required' => indonesian
          ? 'Formula aktif membutuhkan sedikitnya satu bahan.'
          : 'An active formula needs at least one material.',
      'line_item_missing' => indonesian
          ? 'Bahan$named tidak ditemukan.'
          : 'Material$named was not found.',
      'line_item_inactive' => indonesian
          ? 'Bahan$named tidak aktif.'
          : 'Material$named is inactive.',
      'line_item_is_parent' => indonesian
          ? 'Bahan$named tidak boleh sama dengan produk induk.'
          : 'Material$named cannot be the parent product.',
      'line_quantity_invalid' => indonesian
          ? 'Kuantitas$named harus lebih dari nol.'
          : 'Quantity for$named has to be greater than zero.',
      'line_uom_missing' => indonesian
          ? 'Satuan$named belum dipilih.'
          : 'Choose a unit for$named.',
      'line_uom_mismatch' => indonesian
          ? 'Satuan$named beda dimensi dengan satuan stoknya.'
          : 'The unit for$named is a different dimension from its stock unit.',
      'line_level_invalid' => indonesian
          ? 'Level$named di antara 1 dan 20.'
          : 'Level for$named is between 1 and 20.',
      'line_scrap_invalid' => indonesian
          ? 'Susut$named di antara 0 dan 100%.'
          : 'Scrap for$named is between 0 and 100%.',
      'line_phase_too_long' => indonesian
          ? 'Nama fase$named terlalu panjang.'
          : 'The phase name for$named is too long.',
      'inline_and_nested' => indonesian
          ? '$subject sudah punya formula sendiri. Hapus bahan di bawahnya dari resep ini, atau tutup formula itu.'
          : '$subject already has its own formula. Remove the lines under it here, or close that formula.',
      'cycle' => indonesian
          ? 'Resep$named berputar ke dirinya sendiri.'
          : 'Recipe$named loops back to itself.',
      'locked' => indonesian
          ? 'Versi ini terkunci. Buat revisi baru.'
          : 'This version is locked. Create a new revision.',
      'order_quantity_invalid' => indonesian
          ? 'Jumlah produksi tidak valid.'
          : 'Production quantity is not valid.',
      'order_uom_missing' => indonesian
          ? 'Pilih satuan jumlah produksi.'
          : 'Choose the production quantity unit.',
      'order_uom_mismatch' => indonesian
          ? 'Satuan produksi beda dimensi dengan resep.'
          : 'The production unit is a different dimension from the recipe.',
      'quantity_overflow' => indonesian
          ? 'Angka terlalu besar untuk dihitung.'
          : 'The number is too large to calculate.',
      'unit_dimension_required' => indonesian
          ? 'Pilih dimensi satuan.'
          : 'Choose the unit dimension.',
      'unit_factor_invalid' => indonesian
          ? 'Faktor harus lebih dari nol.'
          : 'The factor has to be greater than zero.',
      'unit_in_use' => indonesian
          ? 'Satuan ini sedang dipakai, dimensinya tidak diubah.'
          : 'This unit is in use, so its dimension stays.',
      'unit_system' => indonesian
          ? 'Satuan standar tidak diubah.'
          : 'A standard unit stays unchanged.',
      'item_uom_missing' => indonesian
          ? 'Pilih satuan stok.'
          : 'Choose the stock unit.',
      'stock_invalid' => indonesian
          ? 'Stok tidak boleh kurang dari nol.'
          : 'Stock cannot be below zero.',
      'item_in_use' => indonesian
          ? 'Material ini dipakai resep, jadi tidak dinonaktifkan atau dihapus.'
          : 'A recipe uses this material, so it stays active and cannot be deleted.',
      'item_kind_blocked' => indonesian
          ? 'Material ini punya formula, jadi tetap produk jadi atau setengah jadi.'
          : 'This material has a formula, so it stays finished or semi-finished.',
      _ => issue.code,
    };
  }
}

String formatChangedAt(DateTime value, bool indonesian) {
  final local = value.toLocal();
  const idMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  const enMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final month = (indonesian ? idMonths : enMonths)[local.month - 1];
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$month ${local.day}, ${local.year} · $hour:$minute';
}

String? suggestedScrap(ManufacturingSector sector) {
  return switch (sector) {
    ManufacturingSector.food || ManufacturingSector.beverage => '2',
    ManufacturingSector.textile ||
    ManufacturingSector.garment ||
    ManufacturingSector.footwear => '5',
    ManufacturingSector.furniture => '3',
    ManufacturingSector.automotive ||
    ManufacturingSector.electronics ||
    ManufacturingSector.general => null,
  };
}

List<String> basePresets(ManufacturingSector sector) {
  return switch (sector) {
    ManufacturingSector.food => const ['1', '10', '100'],
    ManufacturingSector.beverage => const ['1', '100', '1000'],
    ManufacturingSector.textile => const ['1', '100'],
    _ => const ['1'],
  };
}

String dimensionBaseCode(MeasureDimension dimension) {
  return switch (dimension) {
    MeasureDimension.count => 'PCS',
    MeasureDimension.mass => 'KG',
    MeasureDimension.volume => 'L',
    MeasureDimension.length => 'M',
    MeasureDimension.area => 'M2',
  };
}
