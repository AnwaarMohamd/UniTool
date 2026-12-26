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

  // Initialize Supabase
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );

  final supabase = Supabase.instance.client;
  final tables = [
    'campus_needs',
    'need_offers',
    'campus_need_offers',
    'campus_need_likes',
    'notifications',
    'conversations',
    'messages',
    'conversation_participants',
    'reviews',
    'profiles',
  ];

  print('='.padRight(80, '='));
  print('SUPABASE DATABASE AUDIT REPORT');
  print('='.padRight(80, '='));
  print('Project: $supabaseUrl');
  print('Date: ${DateTime.now()}');
  print('='.padRight(80, '='));

  // 1. Get all columns for each table
  print('\n### TABLE STRUCTURES ###\n');
  
  for (final table in tables) {
    print('\n' + '─'.padRight(80, '─'));
    print('TABLE: $table');
    print('─'.padRight(80, '─'));
    
    try {
      final columns = await supabase
          .from('information_schema.columns')
          .select('column_name, data_type, is_nullable, column_default, character_maximum_length')
          .eq('table_name', table)
          .eq('table_schema', 'public')
          .order('ordinal_position');

      if (columns.isEmpty) {
        print('  ⚠️  Table not found or no access');
        continue;
      }

      print('  Columns:');
      for (final col in columns) {
        final name = col['column_name'];
        final type = col['data_type'];
        final nullable = col['is_nullable'] == 'YES' ? 'NULL' : 'NOT NULL';
        final defaultVal = col['column_default'] != null ? '\n    Default: ${col['column_default']}' : '';
        final maxLen = col['character_maximum_length'] != null ? '\n    Max Length: ${col['character_maximum_length']}' : '';
        print('  • $name: $type ($nullable)$defaultVal$maxLen');
      }
    } catch (e) {
      print('  ❌ Error: $e');
    }
  }

  // 2. Get indexes
  print('\n\n### INDEXES ###\n');
  
  for (final table in tables) {
    
    print('TABLE: $table');
  
    
    try {
      final indexes = await supabase
          .from('pg_indexes')
          .select('indexname, indexdef, indexprms')
          .eq('tablename', table)
          .eq('schemaname', 'public');

      if (indexes.isEmpty) {
        print('  No indexes found');
        continue;
      }

      for (final idx in indexes) {
        print('  • ${idx['indexname']}');
        print('    Definition: ${idx['indexdef']}');
      }
    } catch (e) {
      print('  ❌ Error: $e');
    }
  }

  // 3. Get foreign keys
  print('\n\n### FOREIGN KEYS ###\n');
  
  for (final table in tables) {
    print('TABLE: $table');
    
    try {
      final fks = await supabase
          .from('information_schema.table_constraints')
          .select('constraint_name, constraint_type')
          .eq('table_name', table)
          .eq('table_schema', 'public')
          .eq('constraint_type', 'FOREIGN KEY');

      if (fks.isEmpty) {
        print('  No foreign keys found');
        continue;
      }

      for (final fk in fks) {
        print('  • ${fk['constraint_name']}');
        
        // Get detailed FK info
        final fkDetails = await supabase
            .from('information_schema.key_column_usage')
            .select('column_name, referenced_table_name, referenced_column_name')
            .eq('constraint_name', fk['constraint_name'])
            .eq('table_name', table)
            .eq('table_schema', 'public');
        
        for (final detail in fkDetails) {
          print('    ${detail['column_name']} → ${detail['referenced_table_name']}.${detail['referenced_column_name']}');
        }
      }
    } catch (e) {
      print('  ❌ Error: $e');
    }
  }

  // 4. Get constraints (CHECK, UNIQUE, etc.)
  print('\n\n### CONSTRAINTS ###\n');
  
  for (final table in tables) {
    print('TABLE: $table');
    
    try {
      final constraints = await supabase
          .from('information_schema.table_constraints')
          .select('constraint_name, constraint_type')
          .eq('table_name', table)
          .eq('table_schema', 'public')
          .neq('constraint_type', 'FOREIGN KEY');

      if (constraints.isEmpty) {
        print('  No additional constraints found');
        continue;
      }

      for (final constraint in constraints) {
        print('  • ${constraint['constraint_name']} (${constraint['constraint_type']})');
        
        // Get check constraint details
        if (constraint['constraint_type'] == 'CHECK') {
          try {
            final checkDetails = await supabase
                .from('information_schema.check_constraints')
                .select('check_clause')
                .eq('constraint_name', constraint['constraint_name'])
                .single();
            print('    Clause: ${checkDetails['check_clause']}');
          } catch (e) {
            // Ignore if not accessible
          }
        }
      }
    } catch (e) {
      print('  ❌ Error: $e');
    }
  }

  // 5. Get RLS policies
  print('\n\n### RLS POLICIES ###\n');
  
  try {
    final policies = await supabase
        .from('pg_policies')
        .select('tablename, policyname, permissive, roles, cmd, qual, with_check')
        .eq('schemaname', 'public')
        .inFilter('tablename', tables);

    if (policies.isEmpty) {
      print('  No RLS policies found');
    } else {
      for (final policy in policies) {
        print('\n  Table: ${policy['tablename']}');
        print('  Policy: ${policy['policyname']}');
        print('  Command: ${policy['cmd']}');
        print('  Roles: ${policy['roles']}');
        print('  Permissive: ${policy['permissive']}');
        if (policy['qual'] != null) {
          print('  Using: ${policy['qual']}');
        }
        if (policy['with_check'] != null) {
          print('  With Check: ${policy['with_check']}');
        }
      }
    }
  } catch (e) {
    print('  ❌ Error fetching policies: $e');
  }

  // 6. Get RLS status for each table
  print('\n\n### RLS STATUS ###\n');
  
  for (final table in tables) {
    try {
      final rls = await supabase
          .from('pg_tables')
          .select('rowsecurity')
          .eq('tablename', table)
          .eq('schemaname', 'public')
          .single();

      print('  $table: RLS ${rls['rowsecurity'] ? '✅ ENABLED' : '❌ DISABLED'}');
    } catch (e) {
      print('  $table: ⚠️  Cannot determine RLS status');
    }
  }

    print('\n\n' + '='.padRight(80, '='));
    print('AUDIT COMPLETE');
    print('='.padRight(80, '='));
}
