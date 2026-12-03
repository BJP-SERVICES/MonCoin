/// Toutes les chaînes de caractères de MonCoin en français
class AppStrings {
  AppStrings._();

  // === APP ===
  static const String appName    = 'MonCoin';
  static const String appFullName = 'MonCoin – Découverte & Vie au Cameroun';
  static const String appTagline  = 'Découvrez le Cameroun autrement';

  // === NAVIGATION ===
  static const String navHome    = 'Accueil';
  static const String navExplore = 'Explorer';
  static const String navPublish = 'Publier';
  static const String navTop     = 'TOP MonCoin';
  static const String navProfile = 'Profil';

  // === AUTH ===
  static const String signIn          = 'Se connecter';
  static const String signUp          = "S'inscrire";
  static const String signOut         = 'Se déconnecter';
  static const String email           = 'Adresse e-mail';
  static const String password        = 'Mot de passe';
  static const String confirmPassword = 'Confirmer le mot de passe';
  static const String forgotPassword  = 'Mot de passe oublié ?';
  static const String resetPassword   = 'Réinitialiser le mot de passe';
  static const String username        = "Nom d'utilisateur";
  static const String displayName     = 'Nom affiché';
  static const String bio             = 'Biographie';
  static const String city            = 'Ville';
  static const String alreadyHaveAccount = 'Déjà un compte ?';
  static const String noAccount       = "Pas encore de compte ?";
  static const String createAccount   = 'Créer un compte';
  static const String continueWithGoogle = 'Continuer avec Google';
  static const String sendOtp         = 'Envoyer';
  static const String verificationSent = 'Un e-mail de vérification a été envoyé à votre adresse.';

  // === MODE VISITEUR ===
  static const String visitorTitle    = 'Rejoignez MonCoin !';
  static const String visitorSubtitle =
      'Créez un compte gratuit pour publier, commenter, aimer et bien plus encore.';
  static const String joinMobi           = 'Rejoindre MonCoin';
  static const String memberActionTitle  = 'Action réservée aux membres';
  static const String memberActionSubtitle =
      'Connectez-vous ou créez un compte pour accéder à cette fonctionnalité.';
  static const String close             = 'Fermer';
  static const String continueAsVisitor = 'Continuer en visiteur';

  // === HOME ===
  static const String noPostsYet    = 'Aucune publication pour le moment';
  static const String noPostsSubtitle =
      'Soyez le premier à partager un endroit incroyable au Cameroun !';

  // === SECTIONS ===
  static const String explore  = 'Explorer';
  static const String newPost  = 'Nouvelle publication';
  static const String topMobi  = 'TOP MonCoin';
  static const String profile  = 'Profil';

  // === ACTIONS ===
  static const String cancel = 'Annuler';
  static const String save   = 'Enregistrer';
  static const String share  = 'Partager';
  static const String delete = 'Supprimer';
  static const String edit   = 'Modifier';

  // === MONNAIE ===
  static const String currency     = 'FCFA';
  static const String currencyCode = 'XAF';

  // === VALIDATION ===
  static const String fieldRequired      = 'Ce champ est obligatoire.';
  static const String emailInvalid       = 'Adresse e-mail invalide.';
  static const String passwordTooShort   = 'Le mot de passe doit contenir au moins 8 caractères.';
  static const String passwordsDoNotMatch = 'Les mots de passe ne correspondent pas.';
  static const String usernameInvalid    =
      "Le nom d'utilisateur ne peut contenir que des lettres, chiffres et underscores (3-30 caractères).";

  // === ERREURS ===
  static const String errorGeneric = "Une erreur s'est produite. Veuillez réessayer.";
  static const String errorNetwork = 'Vérifiez votre connexion Internet.';

  // === VILLES DU CAMEROUN ===
  static const List<String> cameroonCities = [
    'Douala', 'Yaoundé', 'Bafoussam', 'Bamenda', 'Garoua',
    'Maroua', 'Ngaoundéré', 'Bertoua', 'Ebolowa', 'Kribi',
    'Limbe', 'Buea', 'Kumba', 'Nkongsamba', 'Dschang',
    'Foumban', 'Edéa', 'Loum', 'Mbouda', 'Sangmélima',
  ];
}
