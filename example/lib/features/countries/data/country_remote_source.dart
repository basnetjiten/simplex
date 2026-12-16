import 'dart:convert';

import 'package:http/http.dart' as http;

import 'country_model.dart';

class CountryRemoteSource {
  static const _url = 'https://countries.trevorblades.com/';

  Future<List<CountryModel>> getCountries({String? search}) async {
    const query = '''
      query GetCountries {
        countries {
          code
          name
          emoji
          capital
          continent { name }
        }
      }
    ''';

    final response = await http.post(
      Uri.parse(_url),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'query': query}),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final List<dynamic> countries =
          (data['data'] as Map<String, dynamic>)['countries'] as List<dynamic>;
      var models = countries
          .map((c) => CountryModel.fromJson(c as Map<String, dynamic>))
          .toList();
      if (search != null && search.isNotEmpty) {
        final query = search.toLowerCase();
        models = models
            .where(
              (c) =>
                  c.name.toLowerCase().contains(query) ||
                  c.continent.toLowerCase().contains(query),
            )
            .toList();
      }
      return models;
    }
    throw Exception('Failed to load countries: ${response.statusCode}');
  }
}
