import 'package:flutter/foundation.dart';
import '../db/database_helper.dart';
import '../models/meal_plan.dart';

class MealPlanProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  DateTime _weekStart = _getWeekStart(DateTime.now());
  DateTime get weekStart => _weekStart;

  List<MealPlan> _mealPlans = [];
  List<MealPlan> get mealPlans => _mealPlans;

  static DateTime _getWeekStart(DateTime date) {
    return DateTime(
      date.year,
      date.month,
      date.day,
    ).subtract(Duration(days: date.weekday - 1));
  }

  Future<void> loadMealPlans() async {
    _mealPlans = await _db.getMealPlansForWeek(_weekStart);
    notifyListeners();
  }

  void previousWeek() {
    _weekStart = _weekStart.subtract(const Duration(days: 7));
    loadMealPlans();
  }

  void nextWeek() {
    _weekStart = _weekStart.add(const Duration(days: 7));
    loadMealPlans();
  }

  void goToCurrentWeek() {
    _weekStart = _getWeekStart(DateTime.now());
    loadMealPlans();
  }

  Future<void> addMealPlan(MealPlan plan) async {
    await _db.insertMealPlan(plan);
    await loadMealPlans();
  }

  Future<void> updateMealPlanServings(String id, int servings) async {
    final plan = _mealPlans.firstWhere((p) => p.id == id);
    final updatedPlan = MealPlan(
      id: plan.id,
      recipeId: plan.recipeId,
      date: plan.date,
      mealType: plan.mealType,
      servings: servings,
    );
    await _db.updateMealPlan(updatedPlan);
    await loadMealPlans();
  }

  Future<void> removeMealPlan(String id) async {
    await _db.deleteMealPlan(id);
    await loadMealPlans();
  }

  Future<void> clearWeek() async {
    await _db.clearMealPlanForWeek(_weekStart);
    await loadMealPlans();
  }

  List<MealPlan> getPlansForDay(DateTime date) {
    final dateStr = date.toIso8601String().split('T')[0];
    return _mealPlans
        .where((p) => p.date.toIso8601String().split('T')[0] == dateStr)
        .toList();
  }
}
