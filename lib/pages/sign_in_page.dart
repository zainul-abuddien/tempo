import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

/// One screen for both "Sign in" and "Create account".
class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  /// false = sign in to an existing account, true = create a new one.
  bool _creating = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;

    if (!email.contains('@') || !email.contains('.')) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    if (password.length < 6) {
      setState(() => _error = 'The password needs at least 6 characters.');
      return;
    }

    final client = supabaseClient;
    if (client == null) {
      setState(() => _error = 'Could not connect to the cloud right now.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      if (_creating) {
        final response = await client.auth.signUp(
          email: email,
          password: password,
        );
        if (response.session == null) {
          // No session means Supabase is still asking for email confirmation.
          _fail(
            'The account was created, but Supabase is still asking for email confirmation. Turn off "Confirm email" in the Supabase dashboard (Authentication), then use "Sign in" here.',
          );
          return;
        }
      } else {
        await client.auth.signInWithPassword(
          email: email,
          password: password,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop();
    } on AuthException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Could not reach the server. Check your internet connection.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return Scaffold(
      appBar: AppBar(
        title: Text(_creating ? 'Create account' : 'Sign in'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                _creating
                    ? 'Create an account to keep your timetable in the cloud.'
                    : 'Sign in to your Tempo account.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _password,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                onSubmitted: (_) => _busy ? null : _submit(),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(
                    error,
                    style: const TextStyle(color: AppColors.danger),
                  ),
                ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_creating ? 'Create account' : 'Sign in'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => setState(() {
                          _creating = !_creating;
                          _error = null;
                        }),
                child: Text(
                  _creating
                      ? 'I already have an account'
                      : 'Create a new account',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}