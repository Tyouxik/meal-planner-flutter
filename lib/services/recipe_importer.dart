import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/units.dart';

class ImportedRecipe {
  final String name;
  final int servings;
  final String? instructions;
  final List<IngredientData> ingredients;
  final String sourceUrl;
  final int? prepTimeMinutes;
  final int? cookTimeMinutes;
  final int? totalTimeMinutes;

  ImportedRecipe({
    required this.name,
    required this.servings,
    this.instructions,
    required this.ingredients,
    required this.sourceUrl,
    this.prepTimeMinutes,
    this.cookTimeMinutes,
    this.totalTimeMinutes,
  });
}

class IngredientData {
  final String name;
  final double quantity;
  final String unit;

  IngredientData({
    required this.name,
    required this.quantity,
    required this.unit,
  });
}

class RecipeImporter {
  static final RegExp _youtubeRegex = RegExp(
    r'(?:youtube\.com/watch\?v=|youtu\.be/|youtube\.com/embed/)([a-zA-Z0-9_-]{11})',
  );

  static bool isYouTubeUrl(String url) {
    return _youtubeRegex.hasMatch(url);
  }

  static String? extractYouTubeVideoId(String url) {
    final match = _youtubeRegex.firstMatch(url);
    return match?.group(1);
  }

  static Future<ImportedRecipe> importFromUrl(String url) async {
    if (isYouTubeUrl(url)) {
      return _importFromYouTube(url);
    }
    return _importFromWebPage(url);
  }

  static Future<ImportedRecipe> _importFromYouTube(String url) async {
    final videoId = extractYouTubeVideoId(url);
    if (videoId == null) {
      throw Exception('Invalid YouTube URL');
    }

    // Fetch oEmbed data to get the title
    final oEmbedUrl =
        'https://www.youtube.com/oembed?url=https://www.youtube.com/watch?v=$videoId&format=json';
    final response = await http.get(Uri.parse(oEmbedUrl));

    String title = 'YouTube Recipe';
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      title = data['title'] ?? title;
    }

    return ImportedRecipe(
      name: title,
      servings: 4,
      instructions: 'Watch the video: $url',
      ingredients: [],
      sourceUrl: url,
    );
  }

  static Future<ImportedRecipe> _importFromWebPage(String url) async {
    final response = await http.get(Uri.parse(url));
    if (response.statusCode != 200) {
      throw Exception('Failed to fetch page: ${response.statusCode}');
    }

    final html = response.body;

    // Try to find JSON-LD script tag with Recipe schema
    final jsonLdPattern = RegExp(
      r'<script[^>]*type=["'
      "'"
      r']application/ld\+json["'
      "'"
      r'][^>]*>(.*?)</script>',
      dotAll: true,
    );

    final matches = jsonLdPattern.allMatches(html);
    for (final match in matches) {
      final jsonStr = match.group(1);
      if (jsonStr == null) continue;

      try {
        final decoded = json.decode(jsonStr);
        final recipe = _parseJsonLd(decoded, url);
        if (recipe != null) return recipe;
      } catch (_) {
        continue;
      }
    }

    // Fallback: return basic recipe with page title
    final titlePattern = RegExp(r'<title[^>]*>(.*?)</title>', dotAll: true);
    final titleMatch = titlePattern.firstMatch(html);
    final title = titleMatch?.group(1)?.trim() ?? 'Imported Recipe';

    return ImportedRecipe(
      name: title,
      servings: 4,
      ingredients: [],
      sourceUrl: url,
    );
  }

  static ImportedRecipe? _parseJsonLd(dynamic decoded, String url) {
    // Handle @graph format
    if (decoded is Map && decoded.containsKey('@graph')) {
      final graph = decoded['@graph'];
      if (graph is List) {
        for (final item in graph) {
          final recipe = _tryParseRecipe(item, url);
          if (recipe != null) return recipe;
        }
      }
    }

    // Handle direct Recipe or array
    if (decoded is Map) {
      final recipe = _tryParseRecipe(decoded, url);
      if (recipe != null) return recipe;
    }

    if (decoded is List) {
      for (final item in decoded) {
        final recipe = _tryParseRecipe(item, url);
        if (recipe != null) return recipe;
      }
    }

    return null;
  }

  static ImportedRecipe? _tryParseRecipe(dynamic data, String url) {
    if (data is! Map) return null;

    final type = data['@type'];
    if (type != 'Recipe' && !(type is List && type.contains('Recipe'))) {
      return null;
    }

    final name = data['name'] as String?;
    if (name == null || name.isEmpty) return null;

    final recipeYield = data['recipeYield'];
    int servings = 4;
    if (recipeYield != null) {
      if (recipeYield is int) {
        servings = recipeYield;
      } else if (recipeYield is String) {
        final numMatch = RegExp(r'\d+').firstMatch(recipeYield);
        if (numMatch != null) {
          servings = int.tryParse(numMatch.group(0)!) ?? 4;
        }
      } else if (recipeYield is List && recipeYield.isNotEmpty) {
        final first = recipeYield.first;
        if (first is int) {
          servings = first;
        } else if (first is String) {
          final numMatch = RegExp(r'\d+').firstMatch(first);
          if (numMatch != null) {
            servings = int.tryParse(numMatch.group(0)!) ?? 4;
          }
        }
      }
    }

    // Parse instructions
    String? instructions;
    final recipeInstructions = data['recipeInstructions'];
    if (recipeInstructions is String) {
      instructions = recipeInstructions;
    } else if (recipeInstructions is List) {
      final steps = <String>[];
      for (final item in recipeInstructions) {
        _extractInstructionText(item, steps);
      }
      if (steps.isNotEmpty) {
        instructions = steps.join('\n');
      }
    }

    // Parse ingredients
    final ingredients = <IngredientData>[];
    final recipeIngredient = data['recipeIngredient'];
    if (recipeIngredient is List) {
      for (final item in recipeIngredient) {
        if (item is String) {
          final parsed = _parseIngredientString(item);
          if (parsed != null) ingredients.add(parsed);
        }
      }
    }

    // Parse time fields
    final prepTime = _parseDuration(data['prepTime']);
    final cookTime = _parseDuration(data['cookTime']);
    final totalTime = _parseDuration(data['totalTime']);

    return ImportedRecipe(
      name: name,
      servings: servings,
      instructions: instructions,
      ingredients: ingredients,
      sourceUrl: url,
      prepTimeMinutes: prepTime,
      cookTimeMinutes: cookTime,
      totalTimeMinutes: totalTime,
    );
  }

  static void _extractInstructionText(dynamic item, List<String> steps) {
    if (item is String) {
      steps.add(item);
    } else if (item is Map) {
      final type = item['@type'];
      // Handle HowToStep
      if (type == 'HowToStep') {
        final text = item['text'];
        if (text is String && text.trim().isNotEmpty) {
          steps.add(text.trim());
        }
      }
      // Handle HowToSection (contains nested steps)
      else if (type == 'HowToSection') {
        final itemList = item['itemListElement'];
        if (itemList is List) {
          for (final subItem in itemList) {
            _extractInstructionText(subItem, steps);
          }
        }
      }
      // Plain text in map
      else {
        final text = item['text'];
        if (text is String && text.trim().isNotEmpty) {
          steps.add(text.trim());
        }
      }
    }
  }

  static int? _parseDuration(dynamic value) {
    if (value == null) return null;
    final str = value.toString();
    // Parse ISO 8601 duration like PT30M, PT1H30M, PT1H
    final match = RegExp(r'PT(?:(\d+)H)?(?:(\d+)M)?').firstMatch(str);
    if (match == null) return null;
    final hours = int.tryParse(match.group(1) ?? '0') ?? 0;
    final minutes = int.tryParse(match.group(2) ?? '0') ?? 0;
    final total = hours * 60 + minutes;
    return total > 0 ? total : null;
  }

  static IngredientData? _parseIngredientString(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Try to extract quantity and unit from patterns like:
    // "2 cups flour", "1/2 tsp salt", "3 large eggs"
    final pattern = RegExp(
      r'^(\d+(?:/\d+)?(?:\s*-\s*\d+(?:/\d+)?)?)\s*(cups?|tablespoons?|tbsp|teaspoons?|tsp|ounces?|oz|pounds?|lbs?|grams?|g|kilograms?|kg|milliliters?|ml|liters?|l|pieces?|pcs?|cloves?|slices?|large|medium|small|whole)?\s+(.+)$',
      caseSensitive: false,
    );

    final match = pattern.firstMatch(trimmed);
    if (match != null) {
      final qtyStr = match.group(1)!;
      final unit = match.group(2)?.toLowerCase() ?? 'pcs';
      final name = match.group(3)!.trim();

      double quantity = 1;
      if (qtyStr.contains('/')) {
        final parts = qtyStr.split('/');
        if (parts.length == 2) {
          final num = double.tryParse(parts[0]);
          final denom = double.tryParse(parts[1]);
          if (num != null && denom != null && denom > 0) {
            quantity = num / denom;
          }
        }
      } else {
        quantity = double.tryParse(qtyStr) ?? 1;
      }

      return IngredientData(
        name: name,
        quantity: quantity,
        unit: IngredientUnits.normalize(unit),
      );
    }

    // If no pattern matches, use the whole string as name
    return IngredientData(name: trimmed, quantity: 1, unit: 'piece');
  }
}
