import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../appli.dart';
import '../composants/communs.dart';
import '../donnees/compte.dart';
import '../theme.dart';

/// N'affiche le carnet qu'à une personne connectée, confirmée et invitée.
class Portail extends StatefulWidget {
  const Portail({super.key, required this.carnet});

  /// Construit l'appli complète une fois l'accès vérifié.
  final Widget Function(Membre moi) carnet;

  @override
  State<Portail> createState() => _PortailState();
}

class _PortailState extends State<Portail> {
  final _changements = Compte.changements;
  Stream<Membre?>? _invitation;
  String? _uid;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: _changements,
        builder: (context, etat) {
          if (etat.connectionState == ConnectionState.waiting) return const Appli(accueil: _Attente());
          final u = etat.data;
          if (u == null) {
            _uid = null;
            return const Appli(accueil: _Connexion());
          }
          if (!u.emailVerified) return const Appli(accueil: _Confirmation());
          if (_uid != u.uid || _invitation == null) {
            _uid = u.uid;
            _invitation = Compte.invitation;
          }
          return StreamBuilder<Membre?>(
            stream: _invitation,
            builder: (context, etat) {
              if (etat.hasError) {
                return Appli(
                  accueil: _Message(
                    titre: 'Carnet injoignable',
                    texte: messageErreur(etat.error!),
                    action: 'Réessayer',
                    surAction: () async => setState(() => _invitation = Compte.invitation),
                  ),
                );
              }
              if (etat.connectionState == ConnectionState.waiting) return const Appli(accueil: _Attente());
              final moi = etat.data;
              if (moi == null) {
                return Appli(
                  accueil: _Message(
                    titre: 'Pas encore invité',
                    texte: "L'adresse ${Compte.courriel} n'est pas dans la liste du carnet. "
                        "Demandez à la personne qui le gère de l'ajouter : le carnet s'ouvrira tout seul.",
                  ),
                );
              }
              return widget.carnet(moi);
            },
          );
        },
      );
}

class _Attente extends StatelessWidget {
  const _Attente();
  @override
  Widget build(BuildContext context) => const Scaffold(body: Center(child: CircularProgressIndicator()));
}

/// Écran centré avec un message, une action et la déconnexion.
class _Message extends StatelessWidget {
  const _Message({required this.titre, required this.texte, this.action, this.surAction, this.secondaire});
  final String titre;
  final String texte;
  final String? action;
  final Future<void> Function()? surAction;
  final Widget? secondaire;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
                  Text(titre, textAlign: TextAlign.center, style: plume(38, Teintes.de(context).rouge)),
                  Indication(texte, centre: true),
                  if (action != null) FilledButton(onPressed: surAction, child: Text(action!)),
                  ?secondaire,
                  const TextButton(onPressed: Compte.deconnecter, child: Text('Utiliser un autre compte')),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _Confirmation extends StatelessWidget {
  const _Confirmation();

  @override
  Widget build(BuildContext context) => _Message(
        titre: 'Confirmez votre adresse',
        texte: 'Un message a été envoyé à ${Compte.courriel}. Ouvrez le lien, puis revenez ici. '
            'Pensez à regarder dans les courriers indésirables.',
        action: "C'est fait",
        surAction: () async {
          try {
            if (!await Compte.verifierConfirmation()) annoncer("L'adresse n'est pas encore confirmée.");
          } on Object catch (e) {
            annoncer(messageErreur(e));
          }
        },
        secondaire: OutlinedButton(
          onPressed: () async {
            try {
              await Compte.renvoyerConfirmation();
              annoncer('Message renvoyé');
            } on Object catch (e) {
              annoncer(messageErreur(e));
            }
          },
          child: const Text('Renvoyer le message'),
        ),
      );
}

class _Connexion extends StatefulWidget {
  const _Connexion();

  @override
  State<_Connexion> createState() => _ConnexionState();
}

class _ConnexionState extends State<_Connexion> {
  final _courriel = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _creation = false;
  bool _occupe = false;
  String? _erreur;

  @override
  void dispose() {
    _courriel.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _faire(Future<void> Function(String courriel) action) async {
    final courriel = _courriel.text.trim();
    if (courriel.isEmpty) return setState(() => _erreur = 'Indiquez votre adresse e-mail.');
    setState(() {
      _occupe = true;
      _erreur = null;
    });
    String? erreur;
    try {
      await action(courriel);
    } on Object catch (e) {
      debugPrint('Connexion : $e');
      erreur = messageErreur(e);
    }
    if (!mounted) return;
    setState(() {
      _occupe = false;
      _erreur = erreur;
    });
  }

  void _valider() {
    if (_occupe) return;
    if (_motDePasse.text.isEmpty) return setState(() => _erreur = 'Indiquez votre mot de passe.');
    _faire((c) => _creation ? Compte.creer(c, _motDePasse.text) : Compte.connecter(c, _motDePasse.text));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: AutofillGroup(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
                    Text('Recettes des Coulons',
                        textAlign: TextAlign.center, style: plume(44, Teintes.de(context).rouge)),
                    TextField(
                      controller: _courriel,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(labelText: 'Adresse e-mail'),
                    ),
                    TextField(
                      controller: _motDePasse,
                      obscureText: true,
                      autofillHints: [_creation ? AutofillHints.newPassword : AutofillHints.password],
                      onSubmitted: (_) => _valider(),
                      decoration: const InputDecoration(labelText: 'Mot de passe'),
                    ),
                    if (_erreur != null) Text(_erreur!, style: corps(14, Teintes.de(context).rouge)),
                    FilledButton(
                      onPressed: _occupe ? null : _valider,
                      child: Text(_creation ? 'Créer mon compte' : 'Se connecter'),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _creation = !_creation;
                        _erreur = null;
                      }),
                      child: Text(_creation ? "J'ai déjà un compte" : 'Première visite : créer mon compte'),
                    ),
                    if (!_creation)
                      TextButton(
                        onPressed: _occupe
                            ? null
                            : () => _faire((c) async {
                                  await Compte.motDePasseOublie(c);
                                  annoncer('Si un compte existe, un message vient de lui être envoyé');
                                }),
                        child: const Text('Mot de passe oublié'),
                      ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Compte connecté et, pour la personne qui gère le carnet, les invitations.
Future<void> ouvrirCompte(BuildContext context, Membre moi) =>
    ouvrirFeuille<void>(context, titre: 'Accès au carnet', contenu: (_) => _Acces(moi));

class _Acces extends StatefulWidget {
  const _Acces(this.moi);
  final Membre moi;

  @override
  State<_Acces> createState() => _AccesState();
}

class _AccesState extends State<_Acces> {
  final _courriel = TextEditingController();
  final _membres = Compte.membres;

  @override
  void dispose() {
    _courriel.dispose();
    super.dispose();
  }

  Future<void> _tenter(Future<void> Function() action, String reussite) async {
    try {
      await action();
      annoncer(reussite);
    } on Object catch (e) {
      annoncer(messageErreur(e));
    }
  }

  Future<void> _inviter() async {
    final c = _courriel.text.trim().toLowerCase();
    if (!RegExp(r'^[^@\s/]+@[^@\s/]+\.[^@\s/]+$').hasMatch(c)) {
      return annoncer("Cette adresse e-mail n'est pas valide.");
    }
    if (c == widget.moi.courriel) return annoncer('Vous avez déjà accès au carnet.');
    _courriel.clear();
    await _tenter(() => Compte.inviter(c), "$c peut maintenant créer son compte dans l'appli");
  }

  Future<void> _retirer(String courriel) async {
    if (await confirmer(context,
        titre: "Retirer l'accès ?",
        texte: "$courriel ne pourra plus ouvrir le carnet. Ses recettes restent.",
        action: 'Retirer')) {
      await _tenter(() => Compte.retirer(courriel), 'Accès retiré');
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 10, children: [
        Indication('Connecté : ${widget.moi.courriel}'),
        StreamBuilder(
          stream: _membres,
          builder: (context, etat) => Column(children: [
            for (final m in etat.data ?? const <Membre>[])
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(m.courriel),
                subtitle: m.admin ? const Text('Gère les accès') : null,
                trailing: widget.moi.admin && m.courriel != widget.moi.courriel
                    ? IconButton(
                        tooltip: "Retirer l'accès",
                        icon: const Icon(Icons.close),
                        onPressed: () => _retirer(m.courriel))
                    : null,
              ),
          ]),
        ),
        if (widget.moi.admin) ...[
          TextField(
            controller: _courriel,
            keyboardType: TextInputType.emailAddress,
            onSubmitted: (_) => _inviter(),
            decoration: const InputDecoration(hintText: 'Adresse de la personne à inviter'),
          ),
          FilledButton(onPressed: _inviter, child: const Text('Inviter')),
        ],
        OutlinedButton(
          onPressed: () {
            Navigator.pop(context);
            Compte.deconnecter();
          },
          child: const Text('Se déconnecter'),
        ),
      ]);
}
