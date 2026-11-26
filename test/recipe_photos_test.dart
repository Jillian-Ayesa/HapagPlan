import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:hapag_plan/data/mock/mock_recipes.dart';
import 'package:hapag_plan/data/mock/recipe_photo_credits.dart';

void main() {
  test('every recipe has a bundled photo', () {
    for (final r in mockRecipes) {
      expect(r.imageUrl, 'assets/images/recipes/${r.id}.jpg');
      expect(File(r.imageUrl).existsSync(), isTrue, reason: r.imageUrl);
    }
  });

  test('every photo is credited exactly once, with a licence and source', () {
    final ids = recipePhotoCredits.map((c) => c.recipeId).toList();
    expect(ids.toSet(), {for (final r in mockRecipes) r.id});
    expect(ids, hasLength(mockRecipes.length));
    for (final c in recipePhotoCredits) {
      expect(c.author, isNotEmpty);
      expect(c.license, isNotEmpty);
      expect(
        c.sourceUrl,
        startsWith('https://commons.wikimedia.org/wiki/File:'),
      );
    }
  });
}
