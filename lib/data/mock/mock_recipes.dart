import '../models/models.dart';

// Short aliases to keep the ingredient lists readable.
const _produce = GroceryCategory.gulay;
const _meat = GroceryCategory.karne;
const _fish = GroceryCategory.isda;
const _eggsDairy = GroceryCategory.dairy;
const _pantry = GroceryCategory.pantry;

/// Ten common Filipino dishes. Ingredient quantities are for
/// [Recipe.baseServings]; costs are rough 2026 Metro Manila palengke
/// estimates per serving in PHP.
///
/// Images are asset paths under `assets/images/recipes/`. Until the photos
/// are added, image widgets must use an `errorBuilder` placeholder.
const List<Recipe> mockRecipes = [
  Recipe(
    id: 'chicken_adobo',
    title: 'Chicken Adobo',
    description: 'Chicken braised in soy sauce, vinegar and garlic until glossy and tender.',
    imageUrl: 'assets/images/recipes/chicken_adobo.jpg',
    category: RecipeCategory.ulam,
    mealTypes: [MealType.lunch, MealType.dinner],
    dietTags: [DietTag.keto, DietTag.halal],
    allergens: [Allergen.soy],
    baseServings: 4,
    estCostPerServing: 70,
    prepMinutes: 25,
    cookMinutes: 45,
    caloriesPerServing: 420,
    ingredients: [
      RecipeIngredient(
        name: 'Chicken thighs and drumsticks',
        quantity: 1,
        unit: 'kg',
        groceryCategory: _meat,
      ),
      RecipeIngredient(
        name: 'Soy sauce',
        quantity: 0.5,
        unit: 'cup',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cane vinegar',
        quantity: 0.33,
        unit: 'cup',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Garlic',
        quantity: 10,
        unit: 'cloves',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Bay leaves (laurel)',
        quantity: 3,
        unit: 'pcs',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Whole black peppercorns',
        quantity: 1,
        unit: 'tsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cooking oil',
        quantity: 2,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Combine the chicken, soy sauce, half the crushed garlic and the '
            'peppercorns in a bowl. Marinate for at least 15 minutes.',
        timerSeconds: 900,
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Heat the oil in a pot and sauté the remaining garlic until '
            'golden.',
      ),
      RecipeStep(
        order: 3,
        instruction:
            'Add the chicken, keeping the marinade aside. Sear for about 5 '
            'minutes per side until lightly browned.',
        timerSeconds: 600,
      ),
      RecipeStep(
        order: 4,
        instruction:
            'Pour in the marinade, 1 cup of water and the bay leaves. Bring '
            'to a boil.',
      ),
      RecipeStep(
        order: 5,
        instruction:
            'Add the vinegar and let it boil for 2 minutes without stirring '
            'so the sharp taste cooks off.',
        timerSeconds: 120,
      ),
      RecipeStep(
        order: 6,
        instruction:
            'Cover and simmer for 30 minutes until the chicken is tender and '
            'the sauce has reduced.',
        timerSeconds: 1800,
      ),
      RecipeStep(order: 7, instruction: 'Serve hot with steamed rice.'),
    ],
  ),
  Recipe(
    id: 'sinigang_na_baboy',
    title: 'Sinigang na Baboy',
    description: 'Sour tamarind pork soup with kangkong, radish and plenty of vegetables.',
    imageUrl: 'assets/images/recipes/sinigang_na_baboy.jpg',
    category: RecipeCategory.sabaw,
    mealTypes: [MealType.lunch, MealType.dinner],
    dietTags: [DietTag.glutenFree],
    allergens: [],
    baseServings: 4,
    estCostPerServing: 110,
    prepMinutes: 15,
    cookMinutes: 85,
    caloriesPerServing: 380,
    ingredients: [
      RecipeIngredient(
        name: 'Pork ribs',
        quantity: 1,
        unit: 'kg',
        groceryCategory: _meat,
      ),
      RecipeIngredient(
        name: 'Fresh tamarind (sampalok)',
        quantity: 250,
        unit: 'g',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Radish (labanos)',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Taro (gabi)',
        quantity: 3,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'String beans (sitaw)',
        quantity: 1,
        unit: 'bundle',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Eggplant',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Okra',
        quantity: 6,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Water spinach (kangkong)',
        quantity: 1,
        unit: 'bundle',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Tomatoes',
        quantity: 2,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Onion',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Long green chili (siling haba)',
        quantity: 2,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Fish sauce (patis)',
        quantity: 2,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Boil the tamarind in 2 cups of water for 10 minutes until soft. '
            'Mash, strain and keep the sour juice.',
        timerSeconds: 600,
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Put the pork ribs in a large pot with 8 cups of water. Bring to '
            'a boil and skim off the scum.',
      ),
      RecipeStep(
        order: 3,
        instruction:
            'Add the onion, tomatoes and taro. Simmer for 1 hour until the '
            'pork is tender.',
        timerSeconds: 3600,
      ),
      RecipeStep(
        order: 4,
        instruction:
            'Pour in the tamarind juice and add the radish. Cook for 5 '
            'minutes.',
        timerSeconds: 300,
      ),
      RecipeStep(
        order: 5,
        instruction:
            'Add the string beans, eggplant, okra and chili. Cook for 5 '
            'minutes.',
        timerSeconds: 300,
      ),
      RecipeStep(
        order: 6,
        instruction:
            'Season with fish sauce to taste. Add the kangkong, turn off the '
            'heat and cover for 2 minutes before serving.',
        timerSeconds: 120,
      ),
    ],
  ),
  Recipe(
    id: 'tinolang_manok',
    title: 'Tinolang Manok',
    description: 'Gingery chicken soup with green papaya and malunggay leaves.',
    imageUrl: 'assets/images/recipes/tinolang_manok.jpg',
    category: RecipeCategory.sabaw,
    mealTypes: [MealType.lunch, MealType.dinner],
    dietTags: [DietTag.glutenFree, DietTag.halal],
    allergens: [],
    baseServings: 4,
    estCostPerServing: 75,
    prepMinutes: 10,
    cookMinutes: 45,
    caloriesPerServing: 290,
    ingredients: [
      RecipeIngredient(
        name: 'Chicken, cut into serving pieces',
        quantity: 1,
        unit: 'kg',
        groceryCategory: _meat,
      ),
      RecipeIngredient(
        name: 'Green papaya',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Malunggay leaves',
        quantity: 1,
        unit: 'cup',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Ginger',
        quantity: 30,
        unit: 'g',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Garlic',
        quantity: 4,
        unit: 'cloves',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Onion',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Fish sauce (patis)',
        quantity: 2,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cooking oil',
        quantity: 1,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Heat the oil and sauté the garlic, onion and julienned ginger '
            'for 2 minutes until fragrant.',
        timerSeconds: 120,
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Add the chicken and cook until lightly browned. Season with the '
            'fish sauce.',
      ),
      RecipeStep(
        order: 3,
        instruction:
            'Pour in 6 cups of water, bring to a boil, then simmer for 25 '
            'minutes.',
        timerSeconds: 1500,
      ),
      RecipeStep(
        order: 4,
        instruction:
            'Add the papaya wedges and cook for 8 minutes until tender.',
        timerSeconds: 480,
      ),
      RecipeStep(
        order: 5,
        instruction:
            'Stir in the malunggay leaves, turn off the heat and adjust the '
            'seasoning. Serve hot.',
      ),
    ],
  ),
  Recipe(
    id: 'pinakbet',
    title: 'Pinakbet',
    description:
        'Ilocano vegetables and pork belly simmered with shrimp paste.',
    imageUrl: 'assets/images/recipes/pinakbet.jpg',
    category: RecipeCategory.gulay,
    mealTypes: [MealType.lunch, MealType.dinner],
    dietTags: [DietTag.glutenFree],
    allergens: [Allergen.shellfish],
    baseServings: 4,
    estCostPerServing: 55,
    prepMinutes: 15,
    cookMinutes: 25,
    caloriesPerServing: 260,
    ingredients: [
      RecipeIngredient(
        name: 'Pork belly (liempo)',
        quantity: 250,
        unit: 'g',
        groceryCategory: _meat,
      ),
      RecipeIngredient(
        name: 'Shrimp paste (bagoong alamang)',
        quantity: 3,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Squash (kalabasa)',
        quantity: 250,
        unit: 'g',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Bitter gourd (ampalaya)',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'String beans (sitaw)',
        quantity: 1,
        unit: 'bundle',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Eggplant',
        quantity: 2,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Okra',
        quantity: 6,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Tomatoes',
        quantity: 2,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Onion',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Garlic',
        quantity: 4,
        unit: 'cloves',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Cooking oil',
        quantity: 1,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Cook the sliced pork belly in a wide pan with the oil for about '
            '8 minutes until the fat renders and the pork browns.',
        timerSeconds: 480,
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Add the garlic, onion and tomatoes. Sauté until the tomatoes '
            'soften.',
      ),
      RecipeStep(
        order: 3,
        instruction: 'Stir in the shrimp paste and cook for 1 minute.',
        timerSeconds: 60,
      ),
      RecipeStep(
        order: 4,
        instruction:
            'Add the squash and ½ cup of water. Cover and cook for 5 minutes.',
        timerSeconds: 300,
      ),
      RecipeStep(
        order: 5,
        instruction:
            'Add the string beans, eggplant, okra and bitter gourd. Cover '
            'and cook for 7 minutes, tossing gently instead of stirring.',
        timerSeconds: 420,
      ),
      RecipeStep(
        order: 6,
        instruction:
            'Taste, adjust with more shrimp paste if needed, and serve.',
      ),
    ],
  ),
  Recipe(
    id: 'ginisang_monggo',
    title: 'Ginisang Monggo',
    description: 'Mung bean stew with tomatoes and malunggay. Cheap, filling and meat-free.',
    imageUrl: 'assets/images/recipes/ginisang_monggo.jpg',
    category: RecipeCategory.gulay,
    mealTypes: [MealType.lunch, MealType.dinner],
    dietTags: [
      DietTag.vegan,
      DietTag.vegetarian,
      DietTag.glutenFree,
      DietTag.halal,
    ],
    allergens: [],
    baseServings: 4,
    estCostPerServing: 30,
    prepMinutes: 10,
    cookMinutes: 45,
    caloriesPerServing: 220,
    ingredients: [
      RecipeIngredient(
        name: 'Mung beans (monggo)',
        quantity: 250,
        unit: 'g',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Malunggay leaves',
        quantity: 1,
        unit: 'cup',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Tomatoes',
        quantity: 2,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Onion',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Garlic',
        quantity: 4,
        unit: 'cloves',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Salt',
        quantity: 1,
        unit: 'tsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Ground black pepper',
        quantity: 0.25,
        unit: 'tsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cooking oil',
        quantity: 1,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Rinse the mung beans and boil in 5 cups of water for 30 minutes '
            'until soft and starting to split.',
        timerSeconds: 1800,
      ),
      RecipeStep(
        order: 2,
        instruction:
            'In another pot, heat the oil and sauté the garlic, onion and '
            'tomatoes until soft.',
      ),
      RecipeStep(
        order: 3,
        instruction:
            'Add the cooked mung beans with their liquid. Simmer for 10 '
            'minutes, adding water if it gets too thick.',
        timerSeconds: 600,
      ),
      RecipeStep(order: 4, instruction: 'Season with salt and pepper.'),
      RecipeStep(
        order: 5,
        instruction:
            'Stir in the malunggay leaves, cook for 1 minute and serve.',
        timerSeconds: 60,
      ),
    ],
  ),
  Recipe(
    id: 'tortang_talong',
    title: 'Tortang Talong',
    description:
        'Grilled eggplant flattened and fried in a fluffy egg omelette.',
    imageUrl: 'assets/images/recipes/tortang_talong.jpg',
    category: RecipeCategory.ulam,
    mealTypes: [MealType.breakfast, MealType.lunch, MealType.dinner],
    dietTags: [
      DietTag.vegetarian,
      DietTag.glutenFree,
      DietTag.keto,
      DietTag.halal,
    ],
    allergens: [Allergen.eggs],
    baseServings: 4,
    estCostPerServing: 35,
    prepMinutes: 10,
    cookMinutes: 20,
    caloriesPerServing: 210,
    ingredients: [
      RecipeIngredient(
        name: 'Eggplant',
        quantity: 4,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Eggs',
        quantity: 4,
        unit: 'pcs',
        groceryCategory: _eggsDairy,
      ),
      RecipeIngredient(
        name: 'Salt',
        quantity: 0.5,
        unit: 'tsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Ground black pepper',
        quantity: 0.25,
        unit: 'tsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cooking oil',
        quantity: 3,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Grill or broil the eggplants for about 10 minutes, turning, '
            'until the skin is charred and the flesh is soft.',
        timerSeconds: 600,
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Let them cool, peel off the skin (keep the stems) and flatten '
            'each eggplant with a fork.',
      ),
      RecipeStep(
        order: 3,
        instruction: 'Beat the eggs with the salt and pepper in a wide plate.',
      ),
      RecipeStep(
        order: 4,
        instruction: 'Dip each eggplant in the egg to coat both sides.',
      ),
      RecipeStep(
        order: 5,
        instruction: 'Fry in hot oil for 2 to 3 minutes per side until golden.',
        timerSeconds: 180,
      ),
      RecipeStep(
        order: 6,
        instruction: 'Drain on paper towels and serve with rice and ketchup.',
      ),
    ],
  ),
  Recipe(
    id: 'champorado',
    title: 'Champorado',
    description: 'Chocolate rice porridge made with tablea, topped with evaporated milk.',
    imageUrl: 'assets/images/recipes/champorado.jpg',
    category: RecipeCategory.almusal,
    mealTypes: [MealType.breakfast],
    dietTags: [DietTag.vegetarian, DietTag.glutenFree, DietTag.halal],
    allergens: [Allergen.milk],
    baseServings: 4,
    estCostPerServing: 28,
    prepMinutes: 5,
    cookMinutes: 30,
    caloriesPerServing: 330,
    ingredients: [
      RecipeIngredient(
        name: 'Glutinous rice (malagkit)',
        quantity: 1,
        unit: 'cup',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cacao tablets (tablea)',
        quantity: 4,
        unit: 'pcs',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Sugar',
        quantity: 0.5,
        unit: 'cup',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Evaporated milk',
        quantity: 185,
        unit: 'ml',
        groceryCategory: _eggsDairy,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Bring 6 cups of water to a boil and dissolve the tablea, '
            'stirring until smooth.',
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Add the rinsed glutinous rice. Simmer for 20 minutes, stirring '
            'often so it does not stick.',
        timerSeconds: 1200,
      ),
      RecipeStep(
        order: 3,
        instruction:
            'Stir in the sugar and cook for 5 more minutes until thick.',
        timerSeconds: 300,
      ),
      RecipeStep(
        order: 4,
        instruction:
            'Ladle into bowls and drizzle with evaporated milk before '
            'serving.',
      ),
    ],
  ),
  Recipe(
    id: 'tapsilog',
    title: 'Tapsilog',
    description:
        'Sweet garlicky beef tapa with garlic fried rice and a fried egg.',
    imageUrl: 'assets/images/recipes/tapsilog.jpg',
    category: RecipeCategory.almusal,
    mealTypes: [MealType.breakfast, MealType.lunch],
    dietTags: [DietTag.halal],
    allergens: [Allergen.soy, Allergen.eggs],
    baseServings: 4,
    estCostPerServing: 95,
    prepMinutes: 75,
    cookMinutes: 20,
    caloriesPerServing: 650,
    ingredients: [
      RecipeIngredient(
        name: 'Beef sirloin, thinly sliced',
        quantity: 500,
        unit: 'g',
        groceryCategory: _meat,
      ),
      RecipeIngredient(
        name: 'Soy sauce',
        quantity: 0.25,
        unit: 'cup',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Calamansi',
        quantity: 6,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Garlic',
        quantity: 10,
        unit: 'cloves',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Sugar',
        quantity: 2,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Ground black pepper',
        quantity: 0.5,
        unit: 'tsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Day-old cooked rice',
        quantity: 4,
        unit: 'cups',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Eggs',
        quantity: 4,
        unit: 'pcs',
        groceryCategory: _eggsDairy,
      ),
      RecipeIngredient(
        name: 'Cooking oil',
        quantity: 3,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Marinate the beef in the soy sauce, calamansi juice, half the '
            'minced garlic, sugar and pepper for at least 1 hour.',
        timerSeconds: 3600,
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Fry the beef in 1 tbsp oil for 6 to 8 minutes until the '
            'marinade caramelises.',
        timerSeconds: 420,
      ),
      RecipeStep(
        order: 3,
        instruction:
            'For the sinangag, fry the remaining garlic in 1 tbsp oil until '
            'golden, add the rice and a pinch of salt, and toss for 5 '
            'minutes.',
        timerSeconds: 300,
      ),
      RecipeStep(
        order: 4,
        instruction: 'Fry the eggs sunny side up in the remaining oil.',
      ),
      RecipeStep(
        order: 5,
        instruction:
            'Serve the tapa with the garlic rice and a fried egg on each '
            'plate.',
      ),
    ],
  ),
  Recipe(
    id: 'ginataang_kalabasa',
    title: 'Ginataang Kalabasa at Sitaw',
    description: 'Squash, string beans and shrimp in creamy coconut milk.',
    imageUrl: 'assets/images/recipes/ginataang_kalabasa.jpg',
    category: RecipeCategory.gulay,
    mealTypes: [MealType.lunch, MealType.dinner],
    dietTags: [DietTag.glutenFree, DietTag.halal],
    allergens: [Allergen.shellfish],
    baseServings: 4,
    estCostPerServing: 50,
    prepMinutes: 15,
    cookMinutes: 20,
    caloriesPerServing: 240,
    ingredients: [
      RecipeIngredient(
        name: 'Squash (kalabasa)',
        quantity: 500,
        unit: 'g',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'String beans (sitaw)',
        quantity: 1,
        unit: 'bundle',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Shrimp, peeled',
        quantity: 250,
        unit: 'g',
        groceryCategory: _fish,
      ),
      RecipeIngredient(
        name: 'Coconut milk (gata)',
        quantity: 400,
        unit: 'ml',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Garlic',
        quantity: 4,
        unit: 'cloves',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Onion',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Ginger',
        quantity: 15,
        unit: 'g',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Fish sauce (patis)',
        quantity: 1,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cooking oil',
        quantity: 1,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction: 'Heat the oil and sauté the garlic, onion and ginger.',
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Pour in the coconut milk and bring to a gentle boil, stirring, '
            'for 3 minutes.',
        timerSeconds: 180,
      ),
      RecipeStep(
        order: 3,
        instruction:
            'Add the squash cubes and simmer for 8 minutes until almost '
            'tender.',
        timerSeconds: 480,
      ),
      RecipeStep(
        order: 4,
        instruction:
            'Add the string beans and shrimp. Cook for 4 minutes until the '
            'shrimp turn pink.',
        timerSeconds: 240,
      ),
      RecipeStep(
        order: 5,
        instruction: 'Season with fish sauce and serve with rice.',
      ),
    ],
  ),
  Recipe(
    id: 'lumpiang_gulay',
    title: 'Lumpiang Gulay',
    description:
        'Crispy vegetable and tofu spring rolls with a garlic vinegar dip.',
    imageUrl: 'assets/images/recipes/lumpiang_gulay.jpg',
    category: RecipeCategory.merienda,
    mealTypes: [MealType.lunch, MealType.dinner],
    // Vegan assumes egg-free lumpia wrappers; check the pack.
    dietTags: [DietTag.vegan, DietTag.vegetarian, DietTag.halal],
    allergens: [Allergen.soy],
    baseServings: 4,
    estCostPerServing: 40,
    prepMinutes: 30,
    cookMinutes: 20,
    caloriesPerServing: 260,
    ingredients: [
      RecipeIngredient(
        name: 'Lumpia wrappers',
        quantity: 12,
        unit: 'pcs',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Firm tofu (tokwa)',
        quantity: 200,
        unit: 'g',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Bean sprouts (togue)',
        quantity: 200,
        unit: 'g',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Sweet potato (kamote)',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Carrot',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Cabbage',
        quantity: 0.25,
        unit: 'head',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Garlic',
        quantity: 5,
        unit: 'cloves',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Onion',
        quantity: 1,
        unit: 'pcs',
        groceryCategory: _produce,
      ),
      RecipeIngredient(
        name: 'Soy sauce',
        quantity: 1,
        unit: 'tbsp',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cane vinegar',
        quantity: 0.25,
        unit: 'cup',
        groceryCategory: _pantry,
      ),
      RecipeIngredient(
        name: 'Cooking oil',
        quantity: 1,
        unit: 'cup',
        groceryCategory: _pantry,
      ),
    ],
    steps: [
      RecipeStep(
        order: 1,
        instruction:
            'Fry the diced tofu in 2 tbsp oil until golden, then set aside.',
      ),
      RecipeStep(
        order: 2,
        instruction:
            'Sauté 3 cloves of garlic and the onion. Add the julienned sweet '
            'potato and carrot and cook for 4 minutes.',
        timerSeconds: 240,
      ),
      RecipeStep(
        order: 3,
        instruction:
            'Add the bean sprouts, cabbage, tofu and soy sauce. Cook for 2 '
            'minutes, then drain and let the filling cool.',
        timerSeconds: 120,
      ),
      RecipeStep(
        order: 4,
        instruction:
            'Spoon 2 tbsp of filling onto each wrapper, roll tightly and seal '
            'the edge with a little water.',
      ),
      RecipeStep(
        order: 5,
        instruction:
            'Deep-fry in the remaining oil for 3 to 4 minutes until golden '
            'and crisp.',
        timerSeconds: 240,
      ),
      RecipeStep(
        order: 6,
        instruction:
            'Drain and serve with a dip of vinegar, the remaining minced '
            'garlic and pepper.',
      ),
    ],
  ),
];

/// Looks up a mock recipe by id, or returns null.
Recipe? findMockRecipe(String id) {
  for (final recipe in mockRecipes) {
    if (recipe.id == id) return recipe;
  }
  return null;
}
