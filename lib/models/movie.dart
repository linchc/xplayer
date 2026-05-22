class Movie {
  final int? id;
  final String title;
  final String? originalTitle;
  final String? year;
  final String? posterPath;
  final String? backdropPath;
  final String? overview;
  final double? voteAverage;
  final String filePath;
  final DateTime? lastPlayed;
  final double? playbackPosition;
  final bool isWatched;
  final String? tmdbId;

  Movie({
    this.id,
    required this.title,
    this.originalTitle,
    this.year,
    this.posterPath,
    this.backdropPath,
    this.overview,
    this.voteAverage,
    required this.filePath,
    this.lastPlayed,
    this.playbackPosition,
    this.isWatched = false,
    this.tmdbId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'original_title': originalTitle,
      'year': year,
      'poster_path': posterPath,
      'backdrop_path': backdropPath,
      'overview': overview,
      'vote_average': voteAverage,
      'file_path': filePath,
      'last_played': lastPlayed?.toIso8601String(),
      'playback_position': playbackPosition,
      'is_watched': isWatched ? 1 : 0,
      'tmdb_id': tmdbId,
    };
  }

  factory Movie.fromMap(Map<String, dynamic> map) {
    return Movie(
      id: map['id'],
      title: map['title'],
      originalTitle: map['original_title'],
      year: map['year'],
      posterPath: map['poster_path'],
      backdropPath: map['backdrop_path'],
      overview: map['overview'],
      voteAverage: map['vote_average'],
      filePath: map['file_path'],
      lastPlayed: map['last_played'] != null ? DateTime.parse(map['last_played']) : null,
      playbackPosition: map['playback_position'],
      isWatched: map['is_watched'] == 1,
      tmdbId: map['tmdb_id'],
    );
  }
}
