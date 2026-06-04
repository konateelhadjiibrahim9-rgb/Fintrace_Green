class AppValidator {
  static String? validateEmail(String? email) {
    if (email == null || email.isEmpty) {
      return 'L\'e-mail est requis';
    }
    final emailRegExp = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegExp.hasMatch(email) ? null : 'E-mail invalide';
  }

  static bool isValidEmail(String? email) {
    return validateEmail(email) == null;
  }

  static String? validatePassword(String? password) {
    if (password == null || password.isEmpty) {
      return 'Le mot de passe est requis';
    }
    if (password.length < 8) {
      return 'Le mot de passe doit avoir au moins 8 caractères';
    }
    // Vérifier si le mot de passe contient au moins une majuscule, une minuscule et un chiffre
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Le mot de passe doit contenir au moins une majuscule';
    }
    if (!RegExp(r'[a-z]').hasMatch(password)) {
      return 'Le mot de passe doit contenir au moins une minuscule';
    }
    if (!RegExp(r'[0-9]').hasMatch(password)) {
      return 'Le mot de passe doit contenir au moins un chiffre';
    }
    return null;
  }

  static bool isValidPassword(String? password) {
    return validatePassword(password) == null;
  }

  static String? validateConfirmPassword(
    String? password,
    String? confirmPassword,
  ) {
    if (confirmPassword == null || confirmPassword.isEmpty) {
      return 'Veuillez confirmer votre mot de passe';
    }
    if (password != confirmPassword) {
      return 'Les mots de passe ne correspondent pas';
    }
    return null;
  }

  static String? validateName(String? name) {
    if (name == null || name.isEmpty) {
      return 'Le nom est requis';
    }
    if (name.length < 3) {
      return 'Le nom doit avoir au moins 3 caractères';
    }
    if (name.length > 50) {
      return 'Le nom ne doit pas dépasser 50 caractères';
    }
    return null;
  }

  static String? validateAmount(String? amount) {
    if (amount == null || amount.isEmpty) {
      return 'Le montant est requis';
    }
    if (double.tryParse(amount) == null) {
      return 'Montant invalide';
    }
    if (double.parse(amount) <= 0) {
      return 'Le montant doit être positif';
    }
    return null;
  }

  static bool isValidAmount(String? amount) {
    return validateAmount(amount) == null;
  }
}
