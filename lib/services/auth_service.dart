import '../models/user_model.dart';
import '../core/constants/app_constants.dart';

class AuthService {
  UserModel getInitialUser() {
    return const UserModel(
      id: 'USR001',
      name: AppConstants.defaultEngineerName,
      role: AppConstants.defaultEngineerRole,
      email: AppConstants.defaultEmail,
      phone: AppConstants.defaultPhone,
      initials: AppConstants.defaultInitials,
      completedTasks: AppConstants.defaultCompletedTasks,
      openTasks: AppConstants.defaultOpenTasks,
    );
  }

  Future<bool> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return email.isNotEmpty && password.isNotEmpty;
  }

  Future<bool> forgotPassword(String email) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return email.isNotEmpty;
  }
}
