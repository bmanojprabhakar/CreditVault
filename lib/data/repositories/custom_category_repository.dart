import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';

abstract class CustomCategoryRepository {
  Future<List<String>> getCustomCategories();
  Future<void> addCustomCategory(String category);
  Future<void> updateCustomCategory(String oldCategory, String newCategory);
  Future<void> deleteCustomCategory(String category);
}

class CustomCategoryRepositoryImpl implements CustomCategoryRepository {
  static const String _storageKey = 'custom_categories';
  final FlutterSecureStorage _storage;

  CustomCategoryRepositoryImpl(this._storage);

  @override
  Future<List<String>> getCustomCategories() async {
    try {
      final categoriesJson = await _storage.read(key: _storageKey);
      if (categoriesJson == null) {
        // Return default custom categories if none exist
        final defaultCategories = [
          'Business Travel',
          'Fuel & Gas',
          'Entertainment',
          'Utilities',
        ];
        await _saveCategories(defaultCategories);
        return defaultCategories;
      }
      final List<dynamic> categoriesList = json.decode(categoriesJson);
      return categoriesList.cast<String>();
    } catch (e) {
      // Return default categories on error
      return [
        'Business Travel',
        'Fuel & Gas',
        'Entertainment',
        'Utilities',
      ];
    }
  }

  @override
  Future<void> addCustomCategory(String category) async {
    final categories = await getCustomCategories();
    if (!categories.contains(category)) {
      categories.add(category);
      await _saveCategories(categories);
    }
  }

  @override
  Future<void> updateCustomCategory(String oldCategory, String newCategory) async {
    final categories = await getCustomCategories();
    final index = categories.indexOf(oldCategory);
    if (index != -1) {
      categories[index] = newCategory;
      await _saveCategories(categories);
    }
  }

  @override
  Future<void> deleteCustomCategory(String category) async {
    final categories = await getCustomCategories();
    categories.remove(category);
    await _saveCategories(categories);
  }

  Future<void> _saveCategories(List<String> categories) async {
    final categoriesJson = json.encode(categories);
    await _storage.write(key: _storageKey, value: categoriesJson);
  }
}