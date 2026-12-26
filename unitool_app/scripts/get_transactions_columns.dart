import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  final supabaseUrl = const String.fromEnvironment('SUPABASE_URL');
  final supabaseAnonKey = const String.fromEnvironment('SUPABASE_ANON_KEY');

  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    throw StateError(
      'Run with --dart-define=SUPABASE_URL=... '
      '--dart-define=SUPABASE_ANON_KEY=...',
    );
  }

  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  final supabase = Supabase.instance.client;
  final tables = ['rentals', 'transactions', 'items', 'need_offers', 'campus_need_offers', 'purchases'];

  for (final table in tables) {
    print('\n=== TABLE: $table ===');
    try {
      final columns = await supabase
          .from('information_schema.columns')
          .select('column_name, data_type, is_nullable, column_default')
          .eq('table_name', table)
          .eq('table_schema', 'public')
          .order('ordinal_position');

      if (columns.isEmpty) {
        print('  Table not found or no columns returned');
        continue;
      }

      for (final col in columns) {
        print('  • ${col['column_name']}: ${col['data_type']} (${col['is_nullable'] == 'YES' ? 'NULL' : 'NOT NULL'}) default: ${col['column_default']}');
      }
    } catch (e) {
      print('  Error: $e');
    }
  }
}
