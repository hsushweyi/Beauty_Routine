import '../models/app_settings_model.dart';
import '../models/completion_log_model.dart';
import '../models/product_model.dart';
import '../models/routine_model.dart';
import '../services/ingredient_conflict_service.dart';
import '../services/streak_service.dart';

/// FR-1.3: Active Ingredient ဓာတ်မတည့်မှု စစ်ဆေးသည့် Rule Engine။
class IngredientConflictEngine {
  const IngredientConflictEngine._();

  /// Routine အဆင့်များအတွင်း တစ်ချိန်တည်း အတူမသုံးသင့်သော Active Ingredients များကို ရှာဖွေပေးသည်။
  static List<ConflictAlertModel> checkConflicts(List<RoutineStepModel> steps) {
    return const IngredientConflictService().evaluateRoutine(steps);
  }
}

/// FR-4.1 & FR-4.2: PAO (Period After Opening) သက်တမ်း တွက်ချက်ပေးသည့် Engine။
class PaoCalculator {
  const PaoCalculator._();

  /// ရက်စွဲပေါ်သို့ လအရေအတွက် ပေါင်းထည့်ပေးသည် (လကုန်ရက်များကို မှန်ကန်စွာ ထိန်းသိမ်းသည်)။
  static DateTime addMonths(DateTime dt, int months) {
    final monthIndex = dt.month - 1 + months;
    final year = dt.year + monthIndex ~/ 12;
    final month = monthIndex % 12 + 1;
    final maxDayInTargetMonth = DateTime.utc(year, month + 1, 0).day;
    final day = dt.day > maxDayInTargetMonth ? maxDayInTargetMonth : dt.day;
    return DateTime.utc(year, month, day, dt.hour, dt.minute, dt.second);
  }

  /// Product ၏ opened_date နှင့် pao_months မှ expiryDate / daysRemaining /
  /// expiryStatus များကို ProductModel ကိုယ်တိုင် တွက်ချက်ပေးသည်။
  /// ဤ Helper သည် Legacy API ကို ထိန်းသိမ်းရန် ProductModel ကို ပြန်ပေးသည်။
  static ProductModel evaluateExpiry(
    ProductModel product, {
    DateTime? referenceTime,
  }) {
    // Getter များကို တိုက်ရိုက်ခေါ်သုံးနိုင်သည်:
    // product.expiryDate, product.daysRemaining(), product.expiryStatus()
    return product;
  }
}

/// FR-3.2: Completion Log များမှ Streak နှင့် ပြက္ခဒိန် Data တွက်ချက်သည့် Engine။
class StreakCalculator {
  const StreakCalculator._();

  static StreakStats calculate(
    List<CompletionLogModel> logs, {
    DateTime? referenceDate,
  }) {
    return const StreakService().calculate(logs, referenceDate: referenceDate);
  }

  /// ပြက္ခဒိန်ပေါ်တွင် နေ့စွဲအလိုက် Log များ စုစည်းပေးသည်။
  static Map<DateTime, List<CompletionLogModel>> groupByDay(
    List<CompletionLogModel> logs,
  ) {
    final map = <DateTime, List<CompletionLogModel>>{};
    for (final log in logs.where((l) => !l.isDeleted)) {
      final local = log.completedAt.toLocal();
      final dayKey = DateTime(local.year, local.month, local.day);
      map.putIfAbsent(dayKey, () => []).add(log);
    }
    return map;
  }
}

/// NFR-1.2: Sleep Mode / Background ရောက်ချိန်တွင်ပင် ±0.5s တိကျမှုရှိစေရန်
/// Target Timestamp ဖြင့် ကျန်ရှိချိန်ကို တွက်ချက်ပေးသည့် Helper Engine။
class TimestampTimerEngine {
  const TimestampTimerEngine._();

  /// targetEndEpochMs နှင့် လက်ရှိ EpochMs ခြားနားချက်မှ ကျန်ရှိစက္ကန့်ကို တွက်ချက်ပေးသည်။
  static int computeRemainingSeconds({
    required int targetEndEpochMs,
    int? nowEpochMs,
  }) {
    final now = nowEpochMs ?? DateTime.now().millisecondsSinceEpoch;
    final diffMs = targetEndEpochMs - now;
    if (diffMs <= 0) return 0;
    return (diffMs / 1000.0).round();
  }

  /// စက္ကန့်အရေအတွက်မှ Target End Epoch Milliseconds အသစ် ထုတ်ပေးသည်။
  static int computeTargetEndEpochMs({
    required int durationSeconds,
    int? nowEpochMs,
  }) {
    final now = nowEpochMs ?? DateTime.now().millisecondsSinceEpoch;
    return now + (durationSeconds * 1000);
  }
}
