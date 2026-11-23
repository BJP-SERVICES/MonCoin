/// Validateurs de formulaires MOBI — utilisés dans les écrans Flutter.
class MobiValidators {
  MobiValidators._();

  /// Valide une adresse e-mail.
  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ce champ est obligatoire.';
    }
    final regex = RegExp(
        r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}$');
    if (!regex.hasMatch(value.trim())) {
      return 'Adresse e-mail invalide.';
    }
    return null;
  }

  /// Valide un mot de passe (8 caractères minimum).
  static String? password(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ce champ est obligatoire.';
    }
    if (value.length < 8) {
      return 'Le mot de passe doit contenir au moins 8 caractères.';
    }
    return null;
  }

  /// Valide la confirmation du mot de passe.
  static String? Function(String?) confirmPassword(String original) {
    return (String? value) {
      if (value == null || value.isEmpty) {
        return 'Ce champ est obligatoire.';
      }
      if (value != original) {
        return 'Les mots de passe ne correspondent pas.';
      }
      return null;
    };
  }

  /// Valide un nom d'utilisateur (3-30 caractères, lettres/chiffres/_).
  static String? username(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ce champ est obligatoire.';
    }
    final clean = value.trim();
    if (clean.length < 3) {
      return "Le nom d'utilisateur doit contenir au moins 3 caractères.";
    }
    if (clean.length > 30) {
      return "Le nom d'utilisateur ne peut pas dépasser 30 caractères.";
    }
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(clean)) {
      return "Seules les lettres, chiffres et _ sont autorisés.";
    }
    return null;
  }

  /// Valide un nom affiché (2-50 caractères).
  static String? displayName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ce champ est obligatoire.';
    }
    if (value.trim().length < 2) {
      return 'Le nom doit contenir au moins 2 caractères.';
    }
    if (value.trim().length > 50) {
      return 'Le nom ne peut pas dépasser 50 caractères.';
    }
    return null;
  }

  /// Valide une biographie (300 caractères max, facultative).
  static String? bio(String? value) {
    if (value == null || value.isEmpty) return null; // facultatif
    if (value.length > 300) {
      return 'La biographie ne peut pas dépasser 300 caractères.';
    }
    return null;
  }

  /// Champ obligatoire générique.
  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ce champ est obligatoire.';
    }
    return null;
  }
}
