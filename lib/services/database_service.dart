import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/movie.dart';
import '../models/media_source.dart';

class DatabaseService {
  static final DatabaseService _instance = DatabaseService._internal();
  factory DatabaseService() => _instance;
  DatabaseService._internal();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'xplayer.db');
    return await openDatabase(
      path,
      version: 4,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE media_sources (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              name TEXT,
              category INTEGER,
              type INTEGER,
              address TEXT,
              username TEXT,
              password TEXT,
              share_name TEXT,
              mount_path TEXT,
              extra_config TEXT
            )
          ''');
        } else {
          if (oldVersion < 3) {
            await db.execute('ALTER TABLE media_sources ADD COLUMN share_name TEXT');
          }
          if (oldVersion < 4) {
            await db.execute('ALTER TABLE media_sources ADD COLUMN category INTEGER DEFAULT 0');
          }
        }
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE movies (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT,
            original_title TEXT,
            year TEXT,
            poster_path TEXT,
            backdrop_path TEXT,
            overview TEXT,
            vote_average REAL,
            file_path TEXT UNIQUE,
            last_played TEXT,
            playback_position REAL,
            is_watched INTEGER,
            tmdb_id TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE media_sources (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT,
            category INTEGER,
            type INTEGER,
            address TEXT,
            username TEXT,
            password TEXT,
            share_name TEXT,
            mount_path TEXT,
            extra_config TEXT
          )
        ''');
      },
    );
  }

  // --- Movie Methods ---
  Future<int> insertMovie(Movie movie) async {
    final client = await db;
    return await client.insert('movies', movie.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Movie>> getMovies() async {
    final client = await db;
    final List<Map<String, dynamic>> maps = await client.query('movies');
    return List.generate(maps.length, (i) => Movie.fromMap(maps[i]));
  }

  // --- Source Methods ---
  Future<int> insertSource(MediaSource source) async {
    final client = await db;
    return await client.insert('media_sources', source.toMap());
  }

  Future<List<MediaSource>> getSources() async {
    final client = await db;
    final List<Map<String, dynamic>> maps = await client.query('media_sources');
    return List.generate(maps.length, (i) => MediaSource.fromMap(maps[i]));
  }

  Future<int> deleteSource(int id) async {
    final client = await db;
    return await client.delete('media_sources', where: 'id = ?', whereArgs: [id]);
  }
}
