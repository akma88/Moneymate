import 'dart:convert';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:scoped_model/scoped_model.dart';

class UserModel extends Model {
  UserModel([this._preferences, this._auth]) {
    if (_auth != null) {
      _syncFirebaseUser();
      _authSubscription = _auth.userChanges().listen((_) {
        _syncFirebaseUser();
        notifyListeners();
      });
      return;
    }
    final avatar = _preferences?.getString('profile_avatar');
    if (avatars.containsKey(avatar)) _avatar = avatar;
    if (avatar != null && avatar.startsWith('photo:')) {
      try {
        final bytes = base64Decode(avatar.substring(6));
        if (bytes.length <= 300000) _avatarPhoto = bytes;
      } on FormatException {
        // A damaged saved image falls back to initials.
      }
    }
    final profile = _preferences?.getString('user_profile');
    if (profile != null) {
      try {
        final data = jsonDecode(profile) as Map<String, dynamic>;
        _name = data['name'] as String?;
        _email = data['email'] as String?;
        _active = data['active'] as bool? ?? false;
        final age = data['age'];
        if (age is int && age >= 1 && age <= 120) _age = age;
        _passwordHash = data['passwordHash'] as String?;
        _passwordSalt = data['passwordSalt'] as String?;
      } on FormatException {
        // Ignore an invalid saved profile and use the default local profile.
      } on TypeError {
        _name = null;
        _email = null;
      }
    } else {
      _name = _preferences?.getString('user_name');
      _active = _name != null;
    }
  }

  final FirebaseAuth? _auth;
  StreamSubscription<User?>? _authSubscription;
  bool get usesFirebase => _auth != null;
  String get _avatarKey => usesFirebase
      ? 'profile_avatar_${_auth!.currentUser?.uid ?? 'guest'}'
      : 'profile_avatar';

  void _syncFirebaseUser() {
    final user = _auth!.currentUser;
    _active = user != null;
    _name = user?.displayName;
    _email = user?.email;
    _age = user == null
        ? null
        : _preferences?.getInt('profile_age_${user.uid}');
    _avatar = null;
    _avatarPhoto = null;
    final avatar = _preferences?.getString(_avatarKey);
    if (avatars.containsKey(avatar)) _avatar = avatar;
    if (avatar != null && avatar.startsWith('photo:')) {
      try {
        final bytes = base64Decode(avatar.substring(6));
        if (bytes.length <= 300000) _avatarPhoto = bytes;
      } on FormatException {
        // Ignore damaged local thumbnails.
      }
    }
  }

  void close() {
    _authSubscription?.cancel();
  }

  static const avatars = {
    'Cat': '🐱',
    'Fox': '🦊',
    'Panda': '🐼',
    'Koala': '🐨',
    'Lion': '🦁',
    'Penguin': '🐧',
    'Unicorn': '🦄',
    'Robot': '🤖',
  };
  Uint8List? _avatarPhoto;
  Uint8List? get avatarPhoto => _avatarPhoto;
  String? photoRecoveryError;

  Future<void> setAvatarPhoto(XFile file) async {
    // Bound input memory, then store only a small square thumbnail, without
    // the source photo's EXIF/location metadata or temporary picker path.
    if (await file.length() > 30 * 1024 * 1024) {
      throw const FormatException('Photo exceeds 30 MB');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(
      await file.readAsBytes(),
    );
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (width, height) {
        final longest = width > height ? width : height;
        final scale = longest > 512 ? 512 / longest : 1.0;
        return ui.TargetImageSize(
          width: (width * scale).round().clamp(1, 512),
          height: (height * scale).round().clamp(1, 512),
        );
      },
    );
    ui.Image? original;
    ui.Image? thumbnail;
    try {
      original = (await codec.getNextFrame()).image;
      final side = original.width < original.height
          ? original.width.toDouble()
          : original.height.toDouble();
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImageRect(
        original,
        ui.Rect.fromLTWH(
          (original.width - side) / 2,
          (original.height - side) / 2,
          side,
          side,
        ),
        const ui.Rect.fromLTWH(0, 0, 256, 256),
        ui.Paint()..filterQuality = ui.FilterQuality.medium,
      );
      final picture = recorder.endRecording();
      try {
        thumbnail = await picture.toImage(256, 256);
      } finally {
        picture.dispose();
      }
      final data = await thumbnail.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Could not decode photo');
      final bytes = data.buffer.asUint8List();
      final saved = await _preferences?.setString(
        _avatarKey,
        'photo:${base64Encode(bytes)}',
      );
      if (saved == false) throw StateError('Could not save avatar');
      _avatarPhoto = bytes;
      _avatar = null;
      notifyListeners();
    } finally {
      original?.dispose();
      thumbnail?.dispose();
      codec.dispose();
    }
  }

  Future<void> recoverAvatarPhoto() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final response = await ImagePicker().retrieveLostData();
      if (response.isEmpty) return;
      if (response.exception != null) throw response.exception!;
      final files = response.files;
      if (files != null && files.isNotEmpty) await setAvatarPhoto(files.first);
    } catch (_) {
      photoRecoveryError = 'Could not load photo. Please try another image.';
      notifyListeners();
    }
  }

  String? _avatar;
  String? get avatar => _avatar;

  Future<void> setAvatar(String? value) async {
    if (value != null && !avatars.containsKey(value)) {
      throw ArgumentError.value(value, 'avatar');
    }
    final saved = value == null
        ? await _preferences?.remove(_avatarKey)
        : await _preferences?.setString(_avatarKey, value);
    if (saved == false) throw StateError('Could not save avatar');
    _avatar = value;
    _avatarPhoto = null;
    notifyListeners();
  }

  final SharedPreferences? _preferences;
  String? _name;
  String? _email;
  int? _age;
  String? _passwordHash;
  String? _passwordSalt;
  int? get age => _active ? _age : null;
  bool get hasPassword => usesFirebase
      ? isSignedIn
      : _passwordHash != null && _passwordSalt != null;
  static final _passwordAlgorithm = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: 600000,
    bits: 256,
  );

  Future<String> _hashPassword(String password, String salt) async {
    final key = await _passwordAlgorithm.deriveKeyFromPassword(
      password: password,
      nonce: base64Decode(salt),
    );
    return base64Encode(await key.extractBytes());
  }

  Future<bool> signIn(String email, String password) async {
    if (_auth != null) {
      try {
        await _auth.signInWithEmailAndPassword(
          email: email.trim(),
          password: password,
        );
        _syncFirebaseUser();
        notifyListeners();
        return true;
      } on FirebaseAuthException catch (error) {
        if ([
          'invalid-credential',
          'wrong-password',
          'user-not-found',
          'invalid-login-credentials',
        ].contains(error.code)) {
          return false;
        }
        rethrow;
      }
    }
    if (!hasPassword || email.trim().toLowerCase() != _email?.toLowerCase()) {
      return false;
    }
    final candidate = await _hashPassword(password, _passwordSalt!);
    var difference = candidate.length ^ _passwordHash!.length;
    for (var i = 0; i < candidate.length && i < _passwordHash!.length; i++) {
      difference |= candidate.codeUnitAt(i) ^ _passwordHash!.codeUnitAt(i);
    }
    if (difference != 0) return false;
    await _save(_name, _email, true);
    return true;
  }

  bool _active = false;
  String? get name => _active ? _name : null;
  String? get email => _active ? _email : null;
  bool get isSignedIn => _active;

  Future<void> register(
    String name, {
    String? email,
    int? age,
    String? password,
  }) async {
    if (hasPassword && !_active) throw StateError('Sign in first');
    if (age != null && (age < 1 || age > 120)) {
      throw ArgumentError.value(age, 'age');
    }
    if (password != null &&
        (password.length < 8 ||
            password.length > 128 ||
            password.trim().isEmpty)) {
      throw ArgumentError('Password must contain 8–128 characters');
    }
    if (_auth != null) {
      final trimmed = name.trim();
      if (trimmed.isEmpty) return;
      var user = _auth.currentUser;
      if (user == null) {
        if (email == null || password == null) {
          throw ArgumentError('Email and password are required');
        }
        user = (await _auth.createUserWithEmailAndPassword(
          email: email.trim(),
          password: password,
        )).user!;
      } else if (password != null) {
        await user.updatePassword(password);
      }
      await user.updateDisplayName(trimmed);
      if (age != null) {
        final saved = await _preferences?.setInt(
          'profile_age_${user.uid}',
          age,
        );
        if (saved == false) throw StateError('Could not save age');
      }
      _syncFirebaseUser();
      notifyListeners();
      return;
    }
    String? hash;
    String? salt;
    if (password != null) {
      final random = Random.secure();
      salt = base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
      hash = await _hashPassword(password, salt);
    }
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    await _save(
      trimmed,
      email?.trim() ?? _email,
      true,
      age: age,
      hash: hash,
      salt: salt,
    );
  }

  Future<void> signOut() async {
    if (_auth != null) {
      await _auth.signOut();
      _syncFirebaseUser();
      notifyListeners();
    } else {
      await _save(_name, _email, false);
    }
  }

  Future<void> _save(
    String? name,
    String? email,
    bool active, {
    int? age,
    String? hash,
    String? salt,
  }) async {
    final saved = await _preferences?.setString(
      'user_profile',
      jsonEncode({
        'name': name,
        'email': email,
        'active': active,
        'age': age ?? _age,
        'passwordHash': hash ?? _passwordHash,
        'passwordSalt': salt ?? _passwordSalt,
      }),
    );
    if (saved == false) throw StateError('Could not save profile');
    _age = age ?? _age;
    _passwordHash = hash ?? _passwordHash;
    _passwordSalt = salt ?? _passwordSalt;
    _name = name;
    _email = email;
    _active = active;
    notifyListeners();
  }
}
