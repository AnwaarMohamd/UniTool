import 'dart:io';
import 'dart:convert';

Future<void> main(List<String> arguments) async {
  final supabaseUrl =
      _getEnv('SUPABASE_URL', arguments) ??
      (throw StateError('SUPABASE_URL is required.'));
  final supabaseAnonKey =
      _getEnv('SUPABASE_ANON_KEY', arguments) ??
      (throw StateError('SUPABASE_ANON_KEY is required.'));

  final portString = _getEnv('PORT', arguments) ?? '8080';
  final port = int.tryParse(portString) ?? 8080;

  final server = await HttpServer.bind(InternetAddress.anyIPv4, port);
  print('Server running on http://localhost:$port');
  print('Proxying Supabase: $supabaseUrl');

  await for (HttpRequest request in server) {
    if (request.method == 'POST' &&
        request.uri.path == '/api/tools/marketplace') {
      try {
        final body = await utf8.decoder.bind(request).join();
        final filters = jsonDecode(body) as Map<String, dynamic>? ?? {};

        final queryParams = <String, String>{
          'select':
              '*,owner:profiles!owner_id!inner(id,full_name,university,faculty,avatar_url)',
          'order': 'created_at.desc',
        };

        if (filters['category'] != null &&
            filters['category'].toString().isNotEmpty) {
          queryParams['category'] = 'eq.${filters['category']}';
        }

        if (filters['condition'] != null &&
            filters['condition'].toString().isNotEmpty) {
          queryParams['condition'] = 'eq.${filters['condition']}';
        }

        if (filters['listing_type'] != null &&
            filters['listing_type'].toString().isNotEmpty) {
          final type = filters['listing_type'].toString().toLowerCase();
          if (type == 'sale' || type == 'rent') {
            queryParams['listing_type'] = 'eq.$type';
          }
        }

        final status = filters['status']?.toString().toLowerCase();
        if (status == 'available') {
          queryParams['available'] = 'eq.true';
        } else if (status == 'unavailable') {
          queryParams['available'] = 'eq.false';
        }

        if (filters['min_price'] != null) {
          queryParams['price'] = 'gte.${filters['min_price']}';
        }

        if (filters['max_price'] != null) {
          if (queryParams.containsKey('price')) {
            queryParams['price'] =
                '${queryParams['price']},lte.${filters['max_price']}';
          } else {
            queryParams['price'] = 'lte.${filters['max_price']}';
          }
        }

        final searchQuery = filters['q']?.toString().trim();
        if (searchQuery != null && searchQuery.isNotEmpty) {
          final escapedSearch = searchQuery.replaceAll(',', ' ');
          queryParams['or'] =
              '(title.ilike.%$escapedSearch%,description.ilike.%$escapedSearch%,category.ilike.%$escapedSearch%)';
        }

        final page = (filters['page'] as int?) ?? 0;
        final pageSize = (filters['page_size'] as int?) ?? 20;
        queryParams['limit'] = pageSize.toString();
        queryParams['offset'] = (page * pageSize).toString();

        final client = HttpClient();
        final uri = Uri.parse(
          '$supabaseUrl/rest/v1/items',
        ).replace(queryParameters: queryParams);

        final req = await client.getUrl(uri);
        req.headers.add('apikey', supabaseAnonKey);
        req.headers.add('Authorization', 'Bearer $supabaseAnonKey');
        req.headers.add('Content-Type', 'application/json');
        req.headers.add('Prefer', 'return=representation');

        final response = await req.close();
        final responseBody = await utf8.decoder.bind(response).join();

        if (response.statusCode == 200) {
          final data = jsonDecode(responseBody) as List;
          final tools = data.map((row) {
            final json = Map<String, dynamic>.from(row);
            final imagePaths = json['image_paths'] ?? [];
            final imageUrl = imagePaths is List && imagePaths.isNotEmpty
                ? imagePaths.first.toString()
                : 'https://placehold.co/600x400/png';

            return {
              'id': json['id']?.toString() ?? '',
              'name': json['title']?.toString() ?? 'No Title',
              'category': json['category']?.toString() ?? 'General',
              'image': imageUrl,
              'price': (json['price'] is num)
                  ? (json['price'] as num).toDouble()
                  : 0.0,
            };
          }).toList();

          final result = {
            'type': 'tools_list',
            'message': 'Marketplace tools fetched successfully',
            'tools': tools,
          };

          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.json
            ..write(jsonEncode(result));
        } else {
          throw Exception('Supabase returned ${response.statusCode}');
        }
      } catch (e) {
        request.response
          ..statusCode = HttpStatus.internalServerError
          ..headers.contentType = ContentType.json
          ..write(
            jsonEncode({
              'type': 'error',
              'message': 'Failed to fetch tools: $e',
              'tools': <dynamic>[],
            }),
          );
      }
      await request.response.close();
    } else {
      request.response
        ..statusCode = HttpStatus.notFound
        ..write(jsonEncode({'error': 'Not Found'}));
      await request.response.close();
    }
  }
}

String? _getEnv(String key, List<String> args) {
  final value = Platform.environment[key];
  if (value != null && value.isNotEmpty) return value;

  for (final arg in args) {
    if (arg.startsWith('--$key=')) {
      return arg.split('=').sublist(1).join('=');
    }
  }
  return null;
}
