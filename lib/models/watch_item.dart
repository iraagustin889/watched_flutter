class WatchItem {
  static const List<String> mediaTypes = ['film', 'serial'];
  static const List<String> origins = [
    'Indonesia',
    'Korea',
    'Jepang',
    'Barat',
    'Animasi/Kartun',
    'Lainnya',
  ];
  static const List<String> statuses = [
    'Sedang Ditonton',
    'Selesai',
    'Ingin Ditonton',
    'Ditunda',
  ];

  final int? id;
  final String judul;
  final String mediaType;
  final String origin;
  final String genres;
  final String status;
  final int? season;
  final int? epsSekarang;
  final int? epsTotal;
  final int? durasiMenit;
  final double rating;
  final String catatan;
  final bool isFavorite;
  final String? posterPath;
  final String? completedAt; // Format: yyyy-MM-dd
  final DateTime createdAt;
  final DateTime updatedAt;

  const WatchItem({
    this.id,
    required this.judul,
    required this.mediaType,
    required this.origin,
    this.genres = '',
    required this.status,
    this.season,
    this.epsSekarang,
    this.epsTotal,
    this.durasiMenit,
    this.rating = 0.0,
    this.catatan = '',
    this.isFavorite = false,
    this.posterPath,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isFilm => mediaType == 'film';
  bool get isSerial => mediaType == 'serial';

  /// Memecah teks genre ("Horor, Thriller") menjadi list rapi.
  List<String> get genreList {
    if (genres.trim().isEmpty) return [];
    return genres
        .split(',')
        .map((g) => g.trim())
        .where((g) => g.isNotEmpty)
        .toList();
  }

  /// Rasio progres tontonan (0.0 - 1.0) untuk progress bar di UI.
  double get progressRatio {
    if (isSerial && epsTotal != null && epsTotal! > 0) {
      return ((epsSekarang ?? 0) / epsTotal!).clamp(0.0, 1.0);
    }
    return status == 'Selesai' ? 1.0 : 0.0;
  }

  /// Konversi objek Dart -> Map agar bisa disimpan ke SQLite.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'judul': judul,
      'media_type': mediaType,
      'origin': origin,
      'genres': genres,
      'status': status,
      'season': isSerial ? season : null,
      'eps_sekarang': isSerial ? epsSekarang : null,
      'eps_total': isSerial ? epsTotal : null,
      'durasi_menit': isFilm ? durasiMenit : null,
      'rating': rating,
      'catatan': catatan,
      'is_favorite': isFavorite ? 1 : 0,
      'poster_path': posterPath,
      'completed_at': completedAt,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  /// Konversi Map dari SQLite -> objek Dart.
  factory WatchItem.fromMap(Map<String, dynamic> map) {
    return WatchItem(
      id: map['id'] as int?,
      judul: map['judul'] as String,
      mediaType: map['media_type'] as String,
      origin: map['origin'] as String,
      genres: map['genres'] as String? ?? '',
      status: map['status'] as String,
      season: map['season'] as int?,
      epsSekarang: map['eps_sekarang'] as int?,
      epsTotal: map['eps_total'] as int?,
      durasiMenit: map['durasi_menit'] as int?,
      rating: (map['rating'] as num?)?.toDouble() ?? 0.0,
      catatan: map['catatan'] as String? ?? '',
      isFavorite: (map['is_favorite'] as int? ?? 0) == 1,
      posterPath: map['poster_path'] as String?,
      completedAt: map['completed_at'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
      updatedAt: DateTime.parse(map['updated_at'] as String),
    );
  }

  /// Membuat salinan objek dengan sebagian field yang diubah.
  WatchItem copyWith({
    int? id,
    String? judul,
    String? mediaType,
    String? origin,
    String? genres,
    String? status,
    int? season,
    int? epsSekarang,
    int? epsTotal,
    int? durasiMenit,
    double? rating,
    String? catatan,
    bool? isFavorite,
    String? posterPath,
    bool clearPosterPath = false,
    String? completedAt,
    bool clearCompletedAt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return WatchItem(
      id: id ?? this.id,
      judul: judul ?? this.judul,
      mediaType: mediaType ?? this.mediaType,
      origin: origin ?? this.origin,
      genres: genres ?? this.genres,
      status: status ?? this.status,
      season: season ?? this.season,
      epsSekarang: epsSekarang ?? this.epsSekarang,
      epsTotal: epsTotal ?? this.epsTotal,
      durasiMenit: durasiMenit ?? this.durasiMenit,
      rating: rating ?? this.rating,
      catatan: catatan ?? this.catatan,
      isFavorite: isFavorite ?? this.isFavorite,
      posterPath: clearPosterPath ? null : (posterPath ?? this.posterPath),
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
