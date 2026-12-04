import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:scoped_model/scoped_model.dart';
import 'app_settings.dart';
import 'models/user_model.dart';
import 'widgets/profile_avatar.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key, this.signIn = false});
  final bool signIn;
  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _age = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _saving = false;
  bool _hidePassword = true;
  bool _hideConfirm = true;
  late bool _signIn;
  late bool _hasPassword;
  late bool _usesFirebase;
  late bool _editing;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ScopedModel.of<UserModel>(context);
    _usesFirebase = user.usesFirebase;
    _editing = user.isSignedIn;
    _signIn = widget.signIn || (user.hasPassword && !user.isSignedIn);
    _hasPassword = user.hasPassword;
    _age.text = user.age?.toString() ?? '';
    _name.text = user.name ?? '';
    _email.text = user.email ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _age.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final user = ScopedModel.of<UserModel>(context);
      if (_signIn) {
        final success = await user.signIn(_email.text, _password.text);
        if (!mounted) return;
        if (!success) {
          setState(() {
            _saving = false;
            _error = user.usesFirebase || user.hasPassword
                ? 'Incorrect email or password'
                : 'No account on this device. Create a profile first.';
          });
          return;
        }
      } else {
        await user.register(
          _name.text,
          email: _email.text,
          age: int.parse(_age.text.trim()),
          password: _password.text.isEmpty ? null : _password.text,
        );
      }
      if (mounted) Navigator.pop(context);
    } on FirebaseAuthException catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = switch (error.code) {
          'email-already-in-use' =>
            'This email is already registered. Sign in.',
          'invalid-email' => 'Please enter a valid email',
          'weak-password' => 'Choose a stronger password',
          'network-request-failed' => 'Check your internet connection',
          'too-many-requests' => 'Too many attempts. Please try again later.',
          'user-disabled' => 'This account has been disabled',
          'requires-recent-login' =>
            'Sign out and sign in again to change your password.',
          'operation-not-allowed' => 'Email sign-in is not enabled yet',
          _ => 'Could not save. Please try again.',
        };
      });
    } catch (_) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppSettings.of(context).text('Could not save. Please try again.'),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppSettings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.text(
            _signIn
                ? 'Sign in'
                : _usesFirebase
                ? (_editing ? 'Edit profile' : 'Create your account')
                : 'Local profile',
          ),
        ),
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Center(child: ProfileAvatar()),
            const SizedBox(height: 24),
            if (!_signIn)
              TextFormField(
                enabled: !_saving,
                key: const ValueKey('profile-name'),
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: s.text('Full Name'),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) => (value?.trim().length ?? 0) < 2
                    ? s.text('Name must contain at least 2 characters')
                    : null,
              ),
            const SizedBox(height: 20),
            TextFormField(
              key: const ValueKey('profile-email'),
              enabled: !_saving,
              controller: _email,
              readOnly: _usesFirebase && _editing,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: s.text('Email'),
                border: const OutlineInputBorder(),
              ),
              validator: (value) =>
                  !RegExp(
                    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
                  ).hasMatch(value?.trim() ?? '')
                  ? s.text('Please enter a valid email')
                  : null,
            ),
            if (!_signIn) ...[
              const SizedBox(height: 20),
              TextFormField(
                key: const ValueKey('profile-age'),
                enabled: !_saving,
                controller: _age,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: s.text('Age'),
                  border: const OutlineInputBorder(),
                ),
                validator: (value) {
                  final age = int.tryParse(value?.trim() ?? '');
                  return age == null || age < 1 || age > 120
                      ? s.text('Enter an age from 1 to 120')
                      : null;
                },
              ),
            ],
            const SizedBox(height: 20),
            TextFormField(
              key: const ValueKey('profile-password'),
              enabled: !_saving,
              controller: _password,
              obscureText: _hidePassword,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: s.text(
                  !_signIn && _hasPassword
                      ? 'New password (optional)'
                      : 'Password',
                ),
                helperText: _signIn ? null : s.text('Use 8–128 characters'),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: s.text(
                    _hidePassword ? 'Show password' : 'Hide password',
                  ),
                  onPressed: () =>
                      setState(() => _hidePassword = !_hidePassword),
                  icon: Icon(
                    _hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) {
                final password = value ?? '';
                if (!_signIn && _hasPassword && password.isEmpty) return null;
                if (_signIn) {
                  return password.isEmpty
                      ? s.text('Enter your password')
                      : null;
                }
                return password.length < 8 ||
                        password.length > 128 ||
                        password.trim().isEmpty
                    ? s.text('Use 8–128 characters')
                    : null;
              },
            ),
            if (!_signIn) ...[
              const SizedBox(height: 20),
              TextFormField(
                key: const ValueKey('profile-password-confirm'),
                enabled: !_saving,
                controller: _confirm,
                obscureText: _hideConfirm,
                autocorrect: false,
                enableSuggestions: false,
                decoration: InputDecoration(
                  labelText: s.text('Confirm password'),
                  border: const OutlineInputBorder(),
                  suffixIcon: IconButton(
                    tooltip: s.text(
                      _hideConfirm ? 'Show password' : 'Hide password',
                    ),
                    onPressed: () =>
                        setState(() => _hideConfirm = !_hideConfirm),
                    icon: Icon(
                      _hideConfirm
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => value != _password.text
                    ? s.text('Passwords do not match')
                    : null,
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  s.text(_error!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(
                s.text(
                  _saving
                      ? 'Saving…'
                      : _signIn
                      ? 'Sign in'
                      : 'Save profile',
                ),
              ),
            ),
            if (!_hasPassword && !_editing)
              TextButton(
                onPressed: _saving
                    ? null
                    : () {
                        setState(() {
                          _signIn = !_signIn;
                          _error = null;
                          _password.clear();
                          _confirm.clear();
                          _hidePassword = true;
                          _hideConfirm = true;
                        });
                        _form.currentState?.reset();
                      },
                child: Text(s.text(_signIn ? 'Create a profile' : 'Sign in')),
              ),
            const SizedBox(height: 16),
            Text(
              s.text(
                _usesFirebase
                    ? 'Account sign-in uses Firebase. Transactions stay on this device and are shared between accounts.'
                    : 'The password protects profile sign-in only, not access to transactions. It cannot be recovered by email.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
