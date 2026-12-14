import '../core/patterns/creational/api_client_singleton.dart';
import '../models/meal_model.dart';

class NutritionService {
  final ApiClient _apiClient = ApiClient();

  Future<void> logMeal(MealModel meal) async {
    try {
      await _apiClient.dio.post('/meals', data: meal.toJson());
    } catch (error) {
      throw ApiException.from(error);
    }
  }

  Future<Map<String, dynamic>> getDailySummary() async {
    try {
      final response = await _apiClient.dio.get('/nutrition/summary');
      return Map<String, dynamic>.from(response.data as Map);
    } catch (error) {
      throw ApiException.from(error);
    }
  }
}
