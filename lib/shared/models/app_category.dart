/// Modèle AppCategory — représente une catégorie de lieu MOBI.
/// Correspond à la table public.categories dans Supabase.
class AppCategory {
  final int id;
  final String slug;
  final String nameFr;
  final String icon;
  final String colorHex;
  final int sortOrder;
  final bool isActive;

  const AppCategory({
    required this.id,
    required this.slug,
    required this.nameFr,
    required this.icon,
    required this.colorHex,
    required this.sortOrder,
    this.isActive = true,
  });

  factory AppCategory.fromJson(Map<String, dynamic> json) {
    return AppCategory(
      id:        json['id'] as int,
      slug:      json['slug'] as String,
      nameFr:    json['name_fr'] as String,
      icon:      json['icon'] as String,
      colorHex:  json['color_hex'] as String? ?? '#FF6B35',
      sortOrder: json['sort_order'] as int? ?? 0,
      isActive:  json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id':         id,
      'slug':       slug,
      'name_fr':    nameFr,
      'icon':       icon,
      'color_hex':  colorHex,
      'sort_order': sortOrder,
      'is_active':  isActive,
    };
  }

  @override
  String toString() => 'AppCategory(slug: $slug, name: $nameFr)';

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppCategory && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
