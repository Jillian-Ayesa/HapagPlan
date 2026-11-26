import 'package:flutter/foundation.dart';

/// Where a recipe photo comes from. Most licences require crediting the
/// author and naming the licence; every photo was cropped to a square.
@immutable
class PhotoCredit {
  const PhotoCredit({
    required this.recipeId,
    required this.author,
    required this.license,
    required this.sourceUrl,
  });

  final String recipeId;
  final String author;

  /// Short licence name, e.g. "CC BY-SA 4.0".
  final String license;

  /// The photo's Wikimedia Commons page, which links the full licence.
  final String sourceUrl;
}

/// Credits for the photos in `assets/images/recipes/`, all from Wikimedia
/// Commons. Keep in step with the files there.
const recipePhotoCredits = [
  PhotoCredit(
    recipeId: 'chicken_adobo',
    author: 'dbgg1979 on Flickr',
    license: 'CC BY 2.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Chicken_adobo.jpg',
  ),
  PhotoCredit(
    recipeId: 'sinigang_na_baboy',
    author: 'Ralff Nestor Nacor',
    license: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Pork_Sinigang,_Feb_2024.jpg',
  ),
  PhotoCredit(
    recipeId: 'tinolang_manok',
    author: 'Ralff Nestor Nacor',
    license: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Chicken_Tinola,_Feb_2024.jpg',
  ),
  PhotoCredit(
    recipeId: 'pinakbet',
    author: 'Aerous',
    license: 'CC BY-SA 4.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/File:Pinakbet_on_a_white_bowl.jpg',
  ),
  PhotoCredit(
    recipeId: 'ginisang_monggo',
    author: 'Judgefloro',
    license: 'CC0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/'
        'File:5011Paksiw_na_Isda_Ginisang_monggo_14.jpg',
  ),
  PhotoCredit(
    recipeId: 'tortang_talong',
    author: 'whologwhy',
    license: 'CC BY 2.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:EGGPLANT_TORTA.jpg',
  ),
  PhotoCredit(
    recipeId: 'champorado',
    author: 'Josh James',
    license: 'CC BY 2.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Champorado.jpg',
  ),
  PhotoCredit(
    recipeId: 'tapsilog',
    author: 'Maffeth.opiana',
    license: 'CC BY-SA 4.0',
    sourceUrl: 'https://commons.wikimedia.org/wiki/File:Beef_Tapa_with_Egg.jpg',
  ),
  PhotoCredit(
    recipeId: 'ginataang_kalabasa',
    author: 'Judgefloro',
    license: 'CC0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/'
        'File:8638Home_cooking_of_ginataang_kalabasa,_patatas_at_kamote_21.jpg',
  ),
  PhotoCredit(
    recipeId: 'lumpiang_gulay',
    author: 'Gabriel Porras',
    license: 'CC BY 2.0',
    sourceUrl:
        'https://commons.wikimedia.org/wiki/'
        'File:Lumpiang_gulay_(Filipino_cuisine).jpg',
  ),
];
