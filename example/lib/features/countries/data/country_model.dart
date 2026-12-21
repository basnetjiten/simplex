class CountryModel {
  final String code;
  final String name;
  final String? emoji;
  final String? capital;
  final String continent;

  const CountryModel({
    required this.code,
    required this.name,
    this.emoji,
    this.capital,
    required this.continent,
  });

  factory CountryModel.fromJson(Map<String, dynamic> json) => CountryModel(
    code: json['code'] ?? '',
    name: json['name'] ?? '',
    emoji: json['emoji'],
    capital: json['capital'],
    continent: (json['continent'] as Map?)?['name'] ?? '',
  );
}
