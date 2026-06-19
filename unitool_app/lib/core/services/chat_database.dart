import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../../features/chat/data/ai_chat_message.dart';

class ChatDatabase {
  static final ChatDatabase instance = ChatDatabase._init();
  static Database? _database;

  ChatDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('chat_history.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE messages (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        text TEXT NOT NULL,
        isUser INTEGER NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');
  }

  Future<void> saveMessage(AiChatMessage message) async {
    final db = await instance.database;
    await db.insert('messages', {
      'text': message.text,
      'isUser': message.isUser ? 1 : 0,
      'timestamp': message.timestamp.toIso8601String(),
    });
  }

  Future<List<AiChatMessage>> getAllMessages() async {
    final db = await instance.database;
    final result = await db.query('messages', orderBy: 'timestamp ASC');

    return result.map((json) => AiChatMessage(
      text: json['text'] as String,
      isUser: json['isUser'] == 1,
      timestamp: DateTime.parse(json['timestamp'] as String),
    )).toList();
  }

  Future<void> clearHistory() async {
    final db = await instance.database;
    await db.delete('messages');
  }
}