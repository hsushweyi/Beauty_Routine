/// FR-1.3: Active Ingredient ဓာတ်မတည့်မှု အန္တရာယ်အဆင့်။
enum ConflictSeverity {
  warning,
  highRisk,
}

/// Active Ingredient Conflict Rule Model ဖြစ်သည်။
class IngredientConflictRule {
  final Set<String> groupA;
  final Set<String> groupB;
  final ConflictSeverity severity;
  final String titleMy;
  final String explanationMy;
  final String recommendationMy;

  const IngredientConflictRule({
    required this.groupA,
    required this.groupB,
    required this.severity,
    required this.titleMy,
    required this.explanationMy,
    required this.recommendationMy,
  });
}

/// FR-1.3: အတူတွဲမသုံးသင့်သော Active Ingredient Conflict Matrix စာရင်း။
class IngredientRules {
  IngredientRules._();

  /// အသုံးများသော Active Ingredients ရွေးချယ်စရာများ
  static const List<String> commonActives = [
    'Retinol',
    'AHA',
    'BHA',
    'Glycolic Acid',
    'Salicylic Acid',
    'Vitamin C',
    'Benzoyl Peroxide',
    'Niacinamide',
    'Hyaluronic Acid',
    'Ceramides',
    'Copper Peptides',
    'Centella',
    'Azelaic Acid',
  ];

  static const List<IngredientConflictRule> conflictMatrix = [
    IngredientConflictRule(
      groupA: {'retinol', 'retinoid', 'tretinoin', 'adapalene'},
      groupB: {
        'aha',
        'bha',
        'glycolic acid',
        'salicylic acid',
        'lactic acid',
        'mandelic acid',
      },
      severity: ConflictSeverity.highRisk,
      titleMy: 'Retinol နှင့် AHA/BHA Acids တွဲဖက်မှု အန္တရာယ်ရှိနိုင်သည်',
      explanationMy:
          'Retinol နှင့် Exfoliating Acids များကို တစ်ချိန်တည်း အတူသုံးပါက အသားအရေ ခြောက်သွေ့နီမြန်းပြီး Skin Barrier ပျက်စီးနိုင်ပါသည်။',
      recommendationMy: 'တစ်ညခြားစီ ခွဲသုံးပါ သို့မဟုတ် Acids ကို အခြားနေ့တွင် သုံးပါ။',
    ),
    IngredientConflictRule(
      groupA: {'vitamin c', 'ascorbic acid', 'l-ascorbic acid'},
      groupB: {'benzoyl peroxide'},
      severity: ConflictSeverity.highRisk,
      titleMy: 'Vitamin C နှင့် Benzoyl Peroxide ဓာတ်ပြယ်စေနိုင်သည်',
      explanationMy:
          'Benzoyl Peroxide သည် Vitamin C ကို Oxidize ဖြစ်စေပြီး နှစ်မျိုးလုံး၏ အာနိသင် လျော့ကျစေနိုင်ပါသည်။',
      recommendationMy: 'Vitamin C ကို မနက်ပိုင်း၊ Benzoyl Peroxide ကို ညပိုင်းတွင် ခွဲသုံးပါ။',
    ),
    IngredientConflictRule(
      groupA: {'retinol', 'retinoid', 'tretinoin', 'adapalene'},
      groupB: {'benzoyl peroxide'},
      severity: ConflictSeverity.highRisk,
      titleMy: 'Retinol နှင့် Benzoyl Peroxide တွဲသုံးရန် မသင့်ပါ',
      explanationMy:
          'Benzoyl Peroxide သည် Retinol ၏ အာနိသင်ကို ပျက်ပြယ်စေပြီး အရေပြား အလွန်အမင်း ယားယံလောင်ကျွမ်းစေနိုင်ပါသည်။',
      recommendationMy: 'Benzoyl Peroxide ကို မနက်ပိုင်း၊ Retinol ကို ညပိုင်းတွင် သီးခြားသုံးပါ။',
    ),
    IngredientConflictRule(
      groupA: {'retinol', 'retinoid', 'tretinoin'},
      groupB: {'vitamin c', 'ascorbic acid', 'l-ascorbic acid'},
      severity: ConflictSeverity.warning,
      titleMy: 'Retinol နှင့် Vitamin C တစ်ပြိုင်နက်သုံးပါက ယားယံနိုင်သည်',
      explanationMy:
          'pH အဆင့် မတူညီသောကြောင့် Sensitive Skin များတွင် စပ်ဖျဉ်းဖျဉ်း ဖြစ်ခြင်းနှင့် ယားယံခြင်း ဖြစ်နိုင်ပါသည်။',
      recommendationMy: 'Vitamin C ကို မနက်ပိုင်း (Sunscreen နှင့်တွဲ)၊ Retinol ကို ညပိုင်းတွင် သုံးပါ။',
    ),
    IngredientConflictRule(
      groupA: {'vitamin c', 'ascorbic acid', 'l-ascorbic acid'},
      groupB: {'aha', 'bha', 'glycolic acid', 'salicylic acid', 'lactic acid'},
      severity: ConflictSeverity.warning,
      titleMy: 'Vitamin C နှင့် AHA/BHA Acids pH မညီမျှမှု ဖြစ်နိုင်သည်',
      explanationMy:
          'pH နိမ့်သော Active နှစ်မျိုး ပေါင်းမိပါက အသားအရေ စပ်ခြင်းနှင့် Barrier အားနည်းခြင်း ဖြစ်နိုင်ပါသည်။',
      recommendationMy: 'မနက်ပိုင်းနှင့် ညပိုင်း ခွဲ၍ အသုံးပြုပါ။',
    ),
    IngredientConflictRule(
      groupA: {'copper peptides', 'peptides'},
      groupB: {'aha', 'bha', 'glycolic acid', 'salicylic acid', 'vitamin c', 'ascorbic acid'},
      severity: ConflictSeverity.warning,
      titleMy: 'Copper Peptides နှင့် Acids / Vitamin C တွဲဖက်မှု သတိပြုရန်',
      explanationMy:
          'Acids သို့မဟုတ် Vitamin C သည် Peptides ၏ အာနိသင်ကို လျော့နည်းစေနိုင်ပါသည်။',
      recommendationMy: 'Peptides ကို အခြား Routine အချိန်တွင် သီးခြားသုံးပါ။',
    ),
  ];
}
