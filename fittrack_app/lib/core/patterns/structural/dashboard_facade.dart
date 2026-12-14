class DashboardFacade {
  // ستقوم هذه الطبقة لاحقاً بجلب البيانات من خدمات مختلفة (Workout, Run, Nutrition)
  Future<Map<String, dynamic>> getDashboardSummary() async {
    return {
      'workouts_completed': 5,
      'total_distance': 12.5,
      'nutrition_status': 'On Track',
    };
  }
}
