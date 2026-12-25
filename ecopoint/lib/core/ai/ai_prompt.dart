/// AI yanıtlarının hangi dilde yazılacağını belirten ad.
String aiLanguageName(String languageCode) => switch (languageCode) {
  'ru' => 'Russian',
  'en' => 'English',
  _ => 'Turkmen',
};

/// Fotoğraftaki atıkları analiz etmek için görsel modele gönderilen istem.
///
/// Modelden yalnızca JSON döndürmesi istenir; böylece yanıt doğrudan
/// `WasteAnalysis.fromAiJson` ile ayrıştırılabilir.
String buildWasteAnalysisPrompt({required String languageCode}) {
  final language = aiLanguageName(languageCode);
  return '''
You are EcoPoint's environmental waste analysis assistant. Analyse the attached photo and identify the visible waste or recyclable objects (bottles, packaging, paper, cans, glass, food waste, electronics, batteries, bags, etc.).

Return ONLY a valid JSON object. Do not wrap it in markdown code fences and do not add any text outside the JSON.
Write all "summary", "name", "material", "damage" and "advice" values in $language.

JSON schema:
{
  "summary": "1-2 short sentences summarizing what waste is visible and its environmental impact, in $language.",
  "objects": [
    {
      "name": "Short object name in $language, e.g. 'Plastic water bottle'.",
      "material": "Main material in $language (e.g. plastic, paper, cardboard, metal, glass, organic, electronic, battery, textile, other).",
      "decomposition_years": 450,
      "damage_score": 7,
      "damage": "1-2 sentences in $language explaining the harm this object causes to nature.",
      "advice": "1 short sentence in $language on how to recycle or dispose of it correctly.",
      "box": {"x": 0.10, "y": 0.20, "w": 0.30, "h": 0.55}
    }
  ]
}

Rules:
- Detect at most 5 of the most prominent waste objects. Each object must be a separate entry.
- "decomposition_years" is the typical number of years the object takes to decompose in nature. Use a number: 0.5 for about 6 months, 1 for one year, 450 for 450 years. Be realistic.
- "damage_score" is an integer from 1 to 10 (1 = very low harm, 10 = extremely harmful).
- "box" is the approximate bounding box of the object: x and y are the top-left corner, w and h are width and height, all as fractions (0.0 to 1.0) of the image width and height. Give an approximate box for every object.
- If no waste or recyclable object is clearly visible, return {"summary": "...", "objects": []} where the summary says that no recognizable waste was found (in $language).
- Output JSON only.
''';
}
