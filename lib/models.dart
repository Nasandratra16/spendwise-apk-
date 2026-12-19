// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

class Utilisateur {
  final int? id;
  final String nom;
  final String prenom;
  final String email;
  final String motDePasseHash;
  final String dateCreation;

  Utilisateur({
    this.id,
    required this.nom,
    required this.prenom,
    required this.email,
    required this.motDePasseHash,
    required this.dateCreation,
  });

  Map<String, dynamic> toMap() => {
        'id_utilisateur': id,
        'nom': nom,
        'prenom': prenom,
        'email': email.toLowerCase().trim(),
        'mot_de_passe': motDePasseHash,
        'date_creation': dateCreation,
      };

  factory Utilisateur.fromMap(Map<String, dynamic> map) => Utilisateur(
        id: map['id_utilisateur'] as int?,
        nom: map['nom'] as String,
        prenom: map['prenom'] as String,
        email: map['email'] as String,
        motDePasseHash: map['mot_de_passe'] as String,
        dateCreation: map['date_creation'] as String,
      );
}

class Categorie {
  final int? id;
  final String nom;
  final String description;
  final int iconeCode;
  final int couleurValue;
  final bool estDefaut;

  Categorie({
    this.id,
    required this.nom,
    this.description = '',
    required this.iconeCode,
    required this.couleurValue,
    this.estDefaut = false,
  });

  IconData get icon {
    switch (nom) {
      case 'Alimentation':
      case 'Courses':
        return Icons.shopping_cart_outlined;
      case 'Transport':
        return Icons.directions_car_outlined;
      case 'Logement':
        return Icons.home_outlined;
      case 'Santé':
        return Icons.medical_services_outlined;
      case 'Études':
      case 'Scolarité':
        return Icons.school_outlined;
      case 'Loisirs':
        return Icons.sports_esports_outlined;
      case 'Factures':
        return Icons.receipt_long_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  Color get color => Color(couleurValue);

  Map<String, dynamic> toMap() => {
        'id_categorie': id,
        'nom_categorie': nom,
        'description': description,
        'icone': iconeCode,
        'couleur': couleurValue,
        'est_defaut': estDefaut ? 1 : 0,
      };

  factory Categorie.fromMap(Map<String, dynamic> map) => Categorie(
        id: map['id_categorie'] as int?,
        nom: map['nom_categorie'] as String,
        description: (map['description'] as String?) ?? '',
        iconeCode: (map['icone'] as int?) ?? 0xe5d3,
        couleurValue: (map['couleur'] as int?) ?? 0xFF5F9E96,
        estDefaut: ((map['est_defaut'] as int?) ?? 0) == 1,
      );
}

class Depense {
  final int? id;
  final double montant;
  final DateTime dateDepense;
  final String description;
  final int idUtilisateur;
  final int idCategorie;

  Depense({
    this.id,
    required this.montant,
    required this.dateDepense,
    this.description = '',
    required this.idUtilisateur,
    required this.idCategorie,
  });

  Map<String, dynamic> toMap() => {
        'id_depense': id,
        'montant': montant,
        'date_depense': dateDepense.toIso8601String(),
        'description': description,
        'id_utilisateur': idUtilisateur,
        'id_categorie': idCategorie,
      };

  factory Depense.fromMap(Map<String, dynamic> map) => Depense(
        id: map['id_depense'] as int?,
        montant: (map['montant'] as num).toDouble(),
        dateDepense: DateTime.parse(map['date_depense'] as String),
        description: (map['description'] as String?) ?? '',
        idUtilisateur: map['id_utilisateur'] as int,
        idCategorie: map['id_categorie'] as int,
      );
}

class Revenu {
  final int? id;
  final double montant;
  final DateTime dateRevenu;
  final String description;
  final int idUtilisateur;

  Revenu({
    this.id,
    required this.montant,
    required this.dateRevenu,
    this.description = '',
    required this.idUtilisateur,
  });

  Map<String, dynamic> toMap() => {
        'id_revenu': id,
        'montant': montant,
        'date_revenu': dateRevenu.toIso8601String(),
        'description': description,
        'id_utilisateur': idUtilisateur,
      };

  factory Revenu.fromMap(Map<String, dynamic> map) => Revenu(
        id: map['id_revenu'] as int?,
        montant: (map['montant'] as num).toDouble(),
        dateRevenu: DateTime.parse(map['date_revenu'] as String),
        description: (map['description'] as String?) ?? '',
        idUtilisateur: map['id_utilisateur'] as int,
      );
}

class Budget {
  final int? id;
  final double montantBudget;
  final double revenuMensuel;
  final int mois;
  final int annee;
  final int idUtilisateur;

  Budget({
    this.id,
    required this.montantBudget,
    this.revenuMensuel = 0,
    required this.mois,
    required this.annee,
    required this.idUtilisateur,
  });

  Map<String, dynamic> toMap() => {
        'id_budget': id,
        'montant_budget': montantBudget,
        'revenu_mensuel': revenuMensuel,
        'mois': mois,
        'annee': annee,
        'id_utilisateur': idUtilisateur,
      };

  factory Budget.fromMap(Map<String, dynamic> map) => Budget(
        id: map['id_budget'] as int?,
        montantBudget: (map['montant_budget'] as num).toDouble(),
        revenuMensuel: ((map['revenu_mensuel'] as num?) ?? 0).toDouble(),
        mois: map['mois'] as int,
        annee: map['annee'] as int,
        idUtilisateur: map['id_utilisateur'] as int,
      );
}