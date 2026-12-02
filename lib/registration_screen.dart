import 'package:flutter/material.dart';
import 'package:scoped_model/scoped_model.dart';
import 'app_settings.dart';
import 'models/user_model.dart';
import 'widgets/profile_avatar.dart';

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});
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
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = ScopedModel.of<UserModel>(context);
    _signIn = user.hasPassword && !user.isSignedIn;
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
            _error = 'Incorrect email or password';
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
        title: Text(s.text(_signIn ? 'Sign in' : 'Local profile')),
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
            const SizedBox(height: 16),
            Text(
              s.text(
                'The password protects profile sign-in only, not access to transactions. It cannot be recovered by email.',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
