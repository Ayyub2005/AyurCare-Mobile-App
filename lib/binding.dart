import 'package:get/get.dart';
import 'package:ayurcare_app/controllers/auth_controller.dart';
import 'package:ayurcare_app/controllers/profile_controller.dart';
import 'package:ayurcare_app/controllers/chat_controller.dart';
import 'package:ayurcare_app/controllers/consultation_controller.dart';
import 'package:ayurcare_app/services/database_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.putAsync<DatabaseService>(() => DatabaseService().init());
    Get.put<AuthController>(AuthController(), permanent: true);
    Get.lazyPut<ChatController>(() => ChatController());
    Get.lazyPut<ConsultationController>(() => ConsultationController());
    Get.lazyPut<ProfileController>(() => ProfileController());
  }
}
