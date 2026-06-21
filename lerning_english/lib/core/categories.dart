import 'package:flutter/material.dart';

/// Định nghĩa chủ đề học (giống cách MochiVocab nhóm từ vựng theo chủ đề).
class VocabCategory {
  final String name;
  final IconData icon;
  final Color color;

  const VocabCategory({
    required this.name,
    required this.icon,
    required this.color,
  });
}

const List<VocabCategory> kCategories = [
  VocabCategory(name: 'General', icon: Icons.menu_book, color: Color(0xFF4F46E5)),
  VocabCategory(name: 'People', icon: Icons.people, color: Color(0xFFD946EF)),
  VocabCategory(name: 'Daily Life', icon: Icons.home, color: Color(0xFFEC4899)),
  VocabCategory(name: 'Food', icon: Icons.restaurant, color: Color(0xFFF59E0B)),
  VocabCategory(name: 'Travel', icon: Icons.flight_takeoff, color: Color(0xFF0EA5E9)),
  VocabCategory(name: 'Business', icon: Icons.work, color: Color(0xFF334155)),
  VocabCategory(name: 'Education', icon: Icons.school, color: Color(0xFF10B981)),
  VocabCategory(name: 'Health', icon: Icons.favorite, color: Color(0xFFEF4444)),
  VocabCategory(name: 'Technology', icon: Icons.computer, color: Color(0xFF8B5CF6)),
  VocabCategory(name: 'Nature', icon: Icons.park, color: Color(0xFF22C55E)),
  VocabCategory(name: 'Society', icon: Icons.location_city, color: Color(0xFF0D9488)),
  VocabCategory(name: 'Sports', icon: Icons.sports_soccer, color: Color(0xFFF97316)),
  VocabCategory(name: 'Hobbies', icon: Icons.palette, color: Color(0xFF6366F1)),
  VocabCategory(name: 'Uncategorized', icon: Icons.folder, color: Color(0xFF94A3B8)),
];

VocabCategory categoryByName(String name) {
  return kCategories.firstWhere(
    (c) => c.name == name,
    orElse: () => kCategories.last,
  );
}

/// Danh sách tên chủ đề để hiển thị trong dropdown.
List<String> get kCategoryNames => kCategories.map((c) => c.name).toList();
