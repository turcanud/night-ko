import '../core/json.dart';

final class Organization {
  const Organization({required this.slug, required this.name});

  factory Organization.fromJson(Map<String, dynamic> json) =>
      Organization(slug: Json.required<String>(json, 'slug'), name: Json.required<String>(json, 'name'));

  final String slug;
  final String name;

  Map<String, dynamic> toJson() => {'slug': slug, 'name': name};
}
