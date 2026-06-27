import 'package:supabase_flutter/supabase_flutter.dart';

Future<void> main() async {
  await Supabase.initialize(
    url: 'https://tshspojyzvcjzwvjmlhk.supabase.co',
    anonKey: 'sb_publishable_Mo-TK0EusbTq8bTJT-QBmQ_tzpFQ6nZ',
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
