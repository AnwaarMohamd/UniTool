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
        id TEXT PRIMARY KEY,
        text TEXT NOT NULL,
        role TEXT NOT NULL,
        timestamp TEXT NOT NULL,
        suggestions TEXT,
        action TEXT,
        actionData TEXT
      )
    ''');
  }

  Future<void> saveMessage(AiChatMessage message) async {
    final db = await instance.database;
    await db.insert('messages', {
      'id': message.id,
      'text': message.text,
      'role': message.role.displayName,
      'timestamp': message.timestamp.toIso8601String(),
      'suggestions': message.suggestions?.join(','),
      'action': message.action?.displayName,
      'actionData': message.actionData != null ? message.actionData.toString() : null,
    });
  }

  Future<List<AiChatMessage>> getAllMessages() async {
    final db = await instance.database;
    final result = await db.query('messages', orderBy: 'timestamp ASC');

    return result.map((json) {
      final roleStr = json['role'] as String;
      final role = roleStr == 'user' ? MessageRole.user : MessageRole.assistant;
      
      return AiChatMessage(
        id: json['id'] as String,
        text: json['text'] as String,
        role: role,
        timestamp: DateTime.parse(json['timestamp'] as String),
        suggestions: json['suggestions'] != null 
            ? (json['suggestions'] as String).split(',')
            : null,
        action: MessageAction.values.firstWhere(
          (e) => e.displayName == json['action'],
          orElse: () => MessageAction.none,
        ),
      );
    }).toList();
  }

  Future<void> clearHistory() async {
    final db = await instance.database;
    await db.delete('messages');
  }
}