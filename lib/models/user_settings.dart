class UserSettings {
  final String address;
  final String email;
  final String patronNumber;
  final bool receiveNewsletter;
  final bool isDarkMode;

  const UserSettings(
      {this.email = "",
      this.address = "",
      this.patronNumber = "",
      this.receiveNewsletter = false,
      this.isDarkMode = true});

  factory UserSettings.fromMap(Map<String, dynamic> map) {
    String email = "";
    final Object? rawEmail = map["email"];
    if (rawEmail is String) {
      email = rawEmail;
    }
    String address = "";
    final Object? rawAddress = map["address"];
    if (rawAddress is String) {
      address = rawAddress;
    }
    String patronNumber = "";
    final Object? rawPatronNumber = map["patronNumber"];
    if (rawPatronNumber is String) {
      patronNumber = rawPatronNumber;
    }
    bool receiveNewsletter = false;
    final Object? rawReceiveNewsletter = map["receiveNewsletter"];
    if (rawReceiveNewsletter is bool) {
      receiveNewsletter = rawReceiveNewsletter;
    }
    bool isDarkMode = true;
    final Object? rawIsDarkMode = map["isDarkMode"];
    if (rawIsDarkMode is bool) {
      isDarkMode = rawIsDarkMode;
    }
    return UserSettings(
      email: email,
      address: address,
      patronNumber: patronNumber,
      receiveNewsletter: receiveNewsletter,
      isDarkMode: isDarkMode,
    );
  }

  Map<String, dynamic> toMap() {
    final Map<String, dynamic> data = <String, dynamic>{
      "email": email,
      "address": address,
      "patronNumber": patronNumber,
      "receiveNewsletter": receiveNewsletter,
      "isDarkMode": isDarkMode
    };
    return data;
  }
}
