// MODEL DATA DONASI
// Mewakili satu donasi hasil API; tidak menggambar UI dan tidak mengirim HTTP.
// Alur masuk: DonationService membaca JSON -> fromJson membentuk objek ini.
// Alur cache: toJson mengubah objek kembali menjadi data yang dapat disimpan.

/// Data Donasi yang diterima dari endpoint Django REST Framework.
class Donation {
  // Constructor mengumpulkan nilai satu donasi. required wajib diisi; field opsional
  // boleh null jika server belum menyediakan informasinya.
  const Donation({
    required this.id,
    required this.name,
    required this.portionCount,
    required this.location,
    required this.availableAt,
    required this.pickupEndsAt,
    required this.status,
    required this.statusLabel,
    this.note = '',
    this.photoUrl,
    this.canEdit = false,
    this.totalPortions,
    this.claimedPortions,
    this.donorName,
    this.donorType,
    this.activeClaimCount,
  });

  // final berarti nilai objek tidak diubah setelah dibuat. portionCount adalah STOK
  // TERSISA, bukan total awal. canEdit berasal dari server; izin tetap dicek backend.
  final int id;
  final String name;
  final int portionCount;
  final String location;
  final DateTime availableAt;
  final DateTime pickupEndsAt;
  final String status;
  final String statusLabel;
  final String note;
  final String? photoUrl;
  final bool canEdit;
  // Tanda ? berarti data boleh belum tersedia. Total saat ini = sisa + porsi
  // pending/picked_up. activeClaimCount menghitung banyak klaim pending, bukan porsi.
  final int? totalPortions;
  final int? claimedPortions;
  final String? donorName;
  final String? donorType;
  final int? activeClaimCount;

  // Simpan nama field sesuai kontrak Django. Ini dipakai cache daftar publik;
  // input POST/PATCH disusun oleh DonationFormInput, bukan dengan menyalin objek ini.
  Map<String, dynamic> toJson() => {
    'id': id,
    'nama': name,
    'jumlah_porsi': portionCount,
    'lokasi': location,
    'waktu_tersedia': availableAt.toIso8601String(),
    'waktu_akhir_pengambilan': pickupEndsAt.toIso8601String(),
    'status': status,
    'status_tampilan': statusLabel,
    'catatan': note,
    'foto_url': photoUrl,
    'total_porsi': totalPortions,
    'porsi_diklaim': claimedPortions,
    'nama_donor': donorName,
    'jenis_donor': donorType,
    'jumlah_klaim_aktif': activeClaimCount,
  };

  // Kontrak DRF memakai nama field bahasa Indonesia; model memberi nama Dart.
  factory Donation.fromJson(Map<String, dynamic> json) {
    // Fungsi lokal membaca tanggal ISO 8601. Tanggal rusak menghasilkan error agar
    // aplikasi tidak diam-diam memakai waktu palsu.
    DateTime parseDate(String key) {
      final value = DateTime.tryParse(json[key]?.toString() ?? '');
      if (value == null) {
        throw FormatException('Waktu donasi tidak valid: $key');
      }
      return value;
    }

    // Peta nama JSON Indonesia ke nama properti Dart. Angka diubah ke int;
    // field opsional tetap null supaya UI bisa membedakan tidak ada data dan angka 0.
    return Donation(
      id: json['id'] as int,
      name: json['nama']?.toString() ?? 'Donasi tanpa nama',
      portionCount: (json['jumlah_porsi'] as num?)?.toInt() ?? 0,
      location: json['lokasi']?.toString() ?? 'Lokasi belum tersedia',
      availableAt: parseDate('waktu_tersedia'),
      pickupEndsAt: parseDate('waktu_akhir_pengambilan'),
      status: json['status']?.toString() ?? '',
      statusLabel: json['status_tampilan']?.toString() ?? 'Tidak diketahui',
      note: json['catatan']?.toString() ?? '',
      photoUrl: json['foto_url']?.toString(),
      canEdit: json['can_edit'] == true,
      totalPortions: (json['total_porsi'] as num?)?.toInt(),
      claimedPortions: (json['porsi_diklaim'] as num?)?.toInt(),
      donorName: json['nama_donor'] as String?,
      donorType: json['jenis_donor'] as String?,
      activeClaimCount: (json['jumlah_klaim_aktif'] as num?)?.toInt(),
    );
  }
}
