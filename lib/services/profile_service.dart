import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_profile.dart';

class ProfileService {
  static const _keyOnboarded = 'has_onboarded';
  static const _keyName = 'profile_name';
  static const _keyEmail = 'profile_email';
  static const _keyPhone = 'profile_phone';
  static const _keyPhotoPath = 'profile_photo_path';

  Future<bool> hasOnboarded() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyOnboarded) ?? false;
  }

  Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return UserProfile(
      name: prefs.getString(_keyName) ?? '',
      email: prefs.getString(_keyEmail) ?? '',
      phone: prefs.getString(_keyPhone) ?? '',
      photoPath: prefs.getString(_keyPhotoPath),
    );
  }

  Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyName, profile.name);
    await prefs.setString(_keyEmail, profile.email);
    await prefs.setString(_keyPhone, profile.phone);
    if (profile.photoPath != null) {
      await prefs.setString(_keyPhotoPath, profile.photoPath!);
    }
    await prefs.setBool(_keyOnboarded, true);
  }

  /// Lets the user pick a photo and copies it into the app's documents
  /// directory so it survives cache clears / gallery deletions. Returns the
  /// new local file path, or null if the user cancelled.
  Future<String?> pickAndStorePhoto() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, maxWidth: 800, imageQuality: 85);
    if (picked == null) return null;

    final docsDir = await getApplicationDocumentsDirectory();
    final ext = picked.path.split('.').last;
    final destPath = '${docsDir.path}/profile_photo.$ext';
    final file = File(picked.path);
    final saved = await file.copy(destPath);
    return saved.path;
  }
}
