import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:southsea_cinema/constants.dart';
import 'package:southsea_cinema/models/user_settings.dart';
import 'package:southsea_cinema/repositories/auth_repository.dart';
import 'package:southsea_cinema/repositories/settings_repository.dart';
import 'package:southsea_cinema/widgets/nav_drawer.dart';
import 'package:southsea_cinema/widgets/square_button.dart';

class SettingsView extends StatefulWidget {
  final ValueChanged<ThemeMode>? onThemeModeSaved;

  const SettingsView({super.key, this.onThemeModeSaved});

  @override
  State<SettingsView> createState() {
    return _SettingsViewState();
  }
}

class _SettingsViewState extends State<SettingsView> {
  late TextEditingController _addressController;
  late TextEditingController _emailController;
  late TextEditingController _patronNumberController;
  bool _receiveNewsletter = false;
  bool _useDarkMode = true;
  String _confirmationMessage = "";

  final User? currentUser = AuthRepository.instance.getCurrentUser();

  Future<void> _loadSettings() async {
    if (currentUser == null) {
      setState(() {
        _emailController.text = "";
        _addressController.text = "";
        _patronNumberController.text = "";
        _receiveNewsletter = false;
        if (widget.onThemeModeSaved == null) {
          _useDarkMode = true;
        }
      });
      return;
    }

    String emailText = "";
    String addressText = "";
    String patronNumberText = "";
    bool newsletterValue = false;
    bool darkModeValue = true;

    final UserSettings? cloudSettings =
        await SettingsRepository.instance.loadSettings(currentUser!.uid);
    if (cloudSettings != null) {
      emailText = cloudSettings.email;
      addressText = cloudSettings.address;
      patronNumberText = cloudSettings.patronNumber;
      newsletterValue = cloudSettings.receiveNewsletter;
      darkModeValue = cloudSettings.isDarkMode;
    }

    final String? authEmail = currentUser!.email;
    if (emailText.isEmpty && authEmail != null && authEmail.isNotEmpty) {
      emailText = authEmail;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _addressController.text = addressText;
      _emailController.text = emailText;
      _patronNumberController.text = patronNumberText;
      _receiveNewsletter = newsletterValue;
      _useDarkMode = darkModeValue;
    });
    final ValueChanged<ThemeMode>? onThemeModeSaved = widget.onThemeModeSaved;
    if (onThemeModeSaved != null) {
      onThemeModeSaved(_useDarkMode ? ThemeMode.dark : ThemeMode.light);
    }
  }

  @override
  void initState() {
    super.initState();
    _addressController = TextEditingController();
    _emailController = TextEditingController();
    _patronNumberController = TextEditingController();
    _loadSettings();
  }

  @override
  void dispose() {
    _addressController.dispose();
    _emailController.dispose();
    _patronNumberController.dispose();
    super.dispose();
  }

  Future<void> _saveSettings() async {
    final User? currentUser = AuthRepository.instance.getCurrentUser();
    if (currentUser == null) {
      setState(() {
        _confirmationMessage = "You must be signed in to save settings";
      });
      return;
    }

    final String address = _addressController.text.trim();
    final String email = _emailController.text.trim();
    final String patronNumber = _patronNumberController.text.trim();
    widget.onThemeModeSaved
        ?.call(_useDarkMode ? ThemeMode.dark : ThemeMode.light);

    final UserSettings settings = UserSettings(
      address: address,
      email: email,
      patronNumber: patronNumber,
      receiveNewsletter: _receiveNewsletter,
      isDarkMode: _useDarkMode,
    );

    await SettingsRepository.instance.saveSettings(currentUser.uid, settings);

    if (!mounted) {
      return;
    }
    setState(() {
      _confirmationMessage = "Settings saved";
    });
  }

  void clearText(TextEditingController controller) {
    controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(title: const Text(appTitle)),
        drawer: NavDrawer(),
        body: SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text("Customer Profile",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
              const SizedBox(height: 20),
              const Text("Address",
                  style: TextStyle(fontSize: 16, color: Colors.grey)),
              TextField(
                controller: _addressController,
                maxLines: 3,
                decoration: InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: "Enter your current home address",
                    suffixIcon: IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () => clearText(_addressController))),
              ),
              const SizedBox(
                height: 12,
              ),
              const Text("Email",
                  style: TextStyle(fontSize: 16, color: Colors.grey)),
              TextField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: "Enter your email address",
                    suffixIcon: IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () => clearText(_emailController)),
                  )),
              const SizedBox(height: 12),
              const Text("Patron Number",
                  style: TextStyle(fontSize: 16, color: Colors.grey)),
              TextField(
                controller: _patronNumberController,
                decoration: InputDecoration(
                    border: OutlineInputBorder(),
                    hintText: "Enter your patron number",
                    suffixIcon: IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () => clearText(_patronNumberController))),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Recieve news by email"),
                  Switch(
                      key: const Key("newsletter-switch"),
                      value: _receiveNewsletter,
                      onChanged: (bool value) {
                        setState(() {
                          _receiveNewsletter = value;
                        });
                      })
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Dark mode"),
                  Switch(
                      key: const Key("theme-mode-switch"),
                      value: _useDarkMode,
                      onChanged: (bool value) {
                        setState(() {
                          _useDarkMode = value;
                        });
                      })
                ],
              ),
              Row(
                spacing: 10,
                children: [
                  SquareButton(
                      label: "CANCEL", onPressed: () => Navigator.pop(context)),
                  SquareButton(label: "SAVE SETTINGS", onPressed: _saveSettings)
                ],
              ),
              if (_confirmationMessage.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(_confirmationMessage)
              ]
            ])));
  }
}
