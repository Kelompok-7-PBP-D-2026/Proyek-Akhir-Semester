/// Data Donasi yang diterima dari endpoint Django REST Framework.
class Donation {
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
  });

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
  final int? totalPortions;
  final int? claimedPortions;
  final String? donorName;
  final String? donorType;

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
  };

  factory Donation.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(String key) {
      final value = DateTime.tryParse(json[key]?.toString() ?? '');
      if (value == null) {
        throw FormatException('Waktu donasi tidak valid: $key');
      }
      return value;
    }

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
    );
  }
}
