import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/widgets/square_button.dart';

class AuthView extends StatefulWidget {
  const AuthView({super.key});

  @override
  State<AuthView> createState() {
    return _AuthViewState();
  }
}

class _AuthViewState extends State<AuthView> {
  late TextEditingController _emailController;
  late TextEditingController _passwordController;
  bool _isRegistering = false;
  bool _isSubmitting = false;
  String _errorMessage = "";

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _passwordController = TextEditingController();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _toggleMode() {
    setState(() {
      _isRegistering = !_isRegistering;
      _errorMessage = "";
    });
  }

  void _signInWithGoogle() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = "";
    });

    try {
      await AuthRepository.instance.signInWithGoogle();
      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
      });

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = AuthRepository.instance.getErrorMessage(error);
        _isSubmitting = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = "Could not complete sign-in: $error";
        _isSubmitting = false;
      });
    }
  }

  Future<void> _submitForm() async {
    final String email = _emailController.text.trim();
    final String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      setState(() {
        _errorMessage = "Please enter both an email and a password";
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = "";
    });

    try {
      if (_isRegistering) {
        await AuthRepository.instance.signUpWithEmail(email, password);
      } else {
        await AuthRepository.instance.signInWithEmail(email, password);
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _isSubmitting = false;
      });

      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = AuthRepository.instance.getErrorMessage(error);
        _isSubmitting = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = "Could not complete sign-in: $error";
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String titleText = "Sign In";
    String buttonLabel = "Sign In";
    String toggleLabel = "Need an account? Register";
    if (_isRegistering) {
      titleText = "Create Account";
      buttonLabel = "Register";
      toggleLabel = "Already have an account? Sign In";
    }

    final Widget actionWidget;
    if (_isSubmitting) {
      actionWidget = const CircularProgressIndicator();
    } else {
      actionWidget = SquareButton(label: buttonLabel, onPressed: _submitForm);
    }

    Widget errorWidget = const SizedBox.shrink();
    if (_errorMessage.isNotEmpty) {
      errorWidget = Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child:
              Text(_errorMessage, style: const TextStyle(color: Colors.red)));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(appTitle),
      ),
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titleText, style: listingDescriptionStyle),
              const SizedBox(height: 16),
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(
                    border: OutlineInputBorder(), labelText: "Email"),
              ),
              const SizedBox(
                height: 16,
              ),
              TextField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(
                    border: OutlineInputBorder(), labelText: "Password"),
              ),
              const SizedBox(height: 16),
              errorWidget,
              actionWidget,
              const SizedBox(height: 8),
              SquareButton(
                  label: "Sign in with email link",
                  onPressed: () {
                    // Implement email link sign-in functionality here
                  }),
              SquareButton(
                  label: "Sign in with Google",
                  onPressed: _signInWithGoogle,
                  icon: Icon(Icons.login)),
              const SizedBox(height: 8),
              SquareButton(label: toggleLabel, onPressed: _toggleMode)
            ],
          )),
    );
  }
}
