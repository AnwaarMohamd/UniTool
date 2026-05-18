// lib/features/home/data/repos/home_repository.dart

import 'package:unitool_app/features/tools/data/models/tool_model.dart'; // مسار الـ mockTools الحالي بتاعك

class HomeRepository {
  /// جلب الأدوات المتاحة (جاهزة للربط مع Supabase لاحقاً)
  Future<List<ToolModel>> fetchHomeTools() async {
    // محاكاة تأخير شبكة بسيط لجعل تجربة المستخدم حقيقية أثناء التحميل
    await Future.delayed(const Duration(milliseconds: 400));

    // حالياً بنرجع الـ mockTools اللي عندك، ومستقبلاً هتستبدليها بـ Supabase client query
    return mockTools;
  }
}
