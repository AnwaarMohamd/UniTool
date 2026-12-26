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

  // Initialize Supabase - using same config as main.dart
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  final supabase = Supabase.instance.client;
  final tables = [
    'campus_needs',
    'need_offers',
    'campus_need_likes',
    'campus_need_offers',
    'notifications',
    'conversations',
    'messages',
    'conversation_participants',
    'reviews',
    'profiles',
  ];

  for (final table in tables) {
    print('\n=== $table ===');
    
    // Get columns
    final columns = await supabase
        .from('information_schema.columns')
        .select('column_name, data_type, is_nullable, column_default')
        .eq('table_name', table)
        .eq('table_schema', 'public')
        .order('ordinal_position');

    if (columns.isEmpty) {
      print('Table not found or no access');
      continue;
    }

    for (final col in columns) {
      final name = col['column_name'];
      final type = col['data_type'];
      final nullable = col['is_nullable'] == 'YES' ? 'NULL' : 'NOT NULL';
      final defaultVal = col['column_default'] != null ? 'DEFAULT ${col['column_default']}' : '';
      print('  $name: $type $nullable $defaultVal');
    }

    // Get indexes
    final indexes = await supabase
        .from('pg_indexes')
        .select('indexname, indexdef')
        .eq('tablename', table)
        .eq('schemaname', 'public');

    if (indexes.isNotEmpty) {
      print('\n  Indexes:');
      for (final idx in indexes) {
        print('    ${idx['indexname']}: ${idx['indexdef']}');
      }
    }

    // Get RLS status
    final rls = await supabase
        .from('pg_tables')
        .select('rowsecurity')
        .eq('tablename', table)
        .eq('schemaname', 'public')
        .single();

    print('\n  RLS Enabled: ${rls['rowsecurity']}');
  }

  // Get foreign keys for campus_needs
  print('\n=== Foreign Keys for campus_needs ===');
  final fks = await supabase.rpc('get_table_fks', params: {'p_table': 'campus_needs'});
  // Note: This requires a custom function, alternatively query pg_constraint directly

  // Get policies
  print('\n=== RLS Policies ===');
  final policies = await supabase
      .from('pg_policies')
      .select('tablename, policyname, permissive, roles, cmd, qual, with_check')
      .eq('schemaname', 'public')
      .inFilter('tablename', tables);

  for (final policy in policies) {
    print('\nTable: ${policy['tablename']}');
    print('  Policy: ${policy['policyname']}');
    print('  Command: ${policy['cmd']}');
    print('  Roles: ${policy['roles']}');
  }
}
