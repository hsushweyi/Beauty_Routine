import '../models/routine_model.dart';

/// FR-1.4: Starter Morning, Night and Exfoliation routine templates for
/// first-time users.
class StarterTemplates {
  StarterTemplates._();

  static List<RoutineModel> buildDefaultRoutines({DateTime? now}) {
    final timestamp = (now ?? DateTime.now()).toUtc();
    return [
      RoutineModel(
        clientId: 'template_morning_basic',
        name: 'Morning Basic Routine',
        routineType: RoutineType.morning,
        autoAdvance: true,
        reminderTime: '07:30',
        isTemplate: true,
        createdAt: timestamp,
        updatedAt: timestamp,
        steps: const [
          RoutineStepModel(
            id: 'tm_1',
            orderIndex: 0,
            productName: 'Gentle Hydrating Cleanser',
            category: ProductCategory.cleanser,
            instructions:
                'Wet your face with cool water and massage gently for 60 seconds.',
            durationSeconds: 60,
            activeIngredients: ['Glycerin'],
          ),
          RoutineStepModel(
            id: 'tm_2',
            orderIndex: 1,
            productName: 'Soothing Hydrating Toner',
            category: ProductCategory.toner,
            instructions:
                'Pat softly onto the face and let it absorb completely.',
            durationSeconds: 30,
            activeIngredients: ['Hyaluronic Acid'],
          ),
          RoutineStepModel(
            id: 'tm_3',
            orderIndex: 2,
            productName: 'Barrier Repair Moisturizer',
            category: ProductCategory.moisturizer,
            instructions:
                'Apply evenly across the face and neck to lock in moisture.',
            durationSeconds: 45,
            activeIngredients: ['Ceramides'],
          ),
          RoutineStepModel(
            id: 'tm_4',
            orderIndex: 3,
            productName: 'Broad Spectrum Sunscreen SPF 50+',
            category: ProductCategory.sunscreen,
            instructions: 'Apply two finger-lengths and let it set for a minute.',
            durationSeconds: 60,
            activeIngredients: ['UV Filters'],
          ),
        ],
      ),
      RoutineModel(
        clientId: 'template_night_basic',
        name: 'Night Basic Routine',
        routineType: RoutineType.night,
        autoAdvance: true,
        reminderTime: '21:30',
        isTemplate: true,
        createdAt: timestamp,
        updatedAt: timestamp,
        steps: const [
          RoutineStepModel(
            id: 'tn_1',
            orderIndex: 0,
            productName: 'Deep Cleansing Oil / Foam',
            category: ProductCategory.cleanser,
            instructions:
                'Melt away makeup and sunscreen, then rinse thoroughly.',
            durationSeconds: 60,
            activeIngredients: ['Centella'],
          ),
          RoutineStepModel(
            id: 'tn_2',
            orderIndex: 1,
            productName: 'Niacinamide Calming Serum',
            category: ProductCategory.serum,
            instructions:
                'Gently pat 2-3 drops all over the face until absorbed.',
            durationSeconds: 60,
            activeIngredients: ['Niacinamide'],
          ),
          RoutineStepModel(
            id: 'tn_3',
            orderIndex: 2,
            productName: 'Niacinamide Calming Gel',
            category: ProductCategory.moisturizer,
            instructions:
                'Apply a thin layer to repair and hydrate while you sleep.',
            durationSeconds: 60,
            activeIngredients: ['Ceramides'],
          ),
        ],
      ),
      RoutineModel(
        clientId: 'template_exfoliation_weekly',
        name: 'Weekly Exfoliation Night',
        routineType: RoutineType.exfoliation,
        autoAdvance: false,
        isTemplate: true,
        createdAt: timestamp,
        updatedAt: timestamp,
        steps: const [
          RoutineStepModel(
            id: 'te_1',
            orderIndex: 0,
            productName: 'Mild Gel Cleanser',
            category: ProductCategory.cleanser,
            instructions: 'Cleanse gently and pat the skin dry.',
            durationSeconds: 45,
            activeIngredients: ['Glycerin'],
          ),
          RoutineStepModel(
            id: 'te_2',
            orderIndex: 1,
            productName: '2% BHA Exfoliating Toner',
            category: ProductCategory.toner,
            instructions:
                'Sweep over the face with a cotton pad and let it absorb.',
            durationSeconds: 120,
            activeIngredients: ['Salicylic Acid'],
          ),
          RoutineStepModel(
            id: 'te_3',
            orderIndex: 2,
            productName: 'Soothing Sheet Mask',
            category: ProductCategory.mask,
            instructions: 'Apply the sheet mask and relax for 15 minutes.',
            durationSeconds: 900,
            activeIngredients: ['Hyaluronic Acid', 'Centella'],
          ),
          RoutineStepModel(
            id: 'te_4',
            orderIndex: 3,
            productName: 'Ceramide Barrier Cream',
            category: ProductCategory.moisturizer,
            instructions: 'Moisturize to seal in hydration.',
            durationSeconds: 45,
            activeIngredients: ['Ceramides'],
          ),
        ],
      ),
    ];
  }
}
