import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

void main() {
  test('fetch OpenAPI spec', () async {
    final url = Uri.parse('https://tshspojyzvcjzwvjmlhk.supabase.co/rest/v1/');
    final response = await http.get(
      url,
      headers: {
        'apikey': 'sb_publishable_Mo-TK0EusbTq8bTJT-QBmQ_tzpFQ6nZ',
        'Authorization': 'Bearer sb_publishable_Mo-TK0EusbTq8bTJT-QBmQ_tzpFQ6nZ',
      },
    );

    print('Status: ${response.statusCode}');
    expect(response.statusCode, 200);
    final spec = jsonDecode(response.body) as Map<String, dynamic>;
    
    // Find the definition for the "transactions" table
    final definitions = spec['definitions'] as Map<String, dynamic>?;
    if (definitions == null) {
      print('No definitions found in OpenAPI spec.');
      return;
    }

    final tablesToPrint = ['transactions', 'rentals', 'need_offers'];
    for (final tableName in tablesToPrint) {
      print('\n=== OpenAPI SCHEMA FOR "$tableName" ===');
      final tableDef = definitions[tableName] as Map<String, dynamic>?;
      if (tableDef == null) {
        print('Table "$tableName" not found in definitions.');
        continue;
      }

      final properties = tableDef['properties'] as Map<String, dynamic>?;
      if (properties == null) {
        print('No properties found for "$tableName".');
        continue;
      }

      for (final propName in properties.keys) {
        final propInfo = properties[propName] as Map<String, dynamic>;
        final type = propInfo['type'];
        final description = propInfo['description'] ?? '';
        final format = propInfo['format'] ?? '';
        print('  • $propName: type=$type, format=$format ($description)');
      }
    }
  });
}
