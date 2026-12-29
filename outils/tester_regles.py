"""Vérifie firestore.rules contre l'émulateur Firebase (voir README).

Crée des comptes fictifs, puis contrôle qui peut lire et écrire quoi.
"""
import json
import urllib.error
import urllib.request
from typing import Any, Dict, Optional, Tuple

PROJET = 'demo-recettes'
AUTH = 'http://127.0.0.1:9099'
BASE = f'http://127.0.0.1:8085/v1/projects/{PROJET}/databases/(default)/documents'


def appeler(methode: str, url: str, corps: Optional[Dict[str, Any]] = None,
            jeton: Optional[str] = None) -> Tuple[int, Dict[str, Any]]:
    """Envoie une requête et renvoie le code HTTP et la réponse."""
    entetes = {'Content-Type': 'application/json'}
    if jeton:
        entetes['Authorization'] = f'Bearer {jeton}'
    donnees = None if corps is None else json.dumps(corps).encode()
    requete = urllib.request.Request(url, donnees, entetes, method=methode)
    try:
        with urllib.request.urlopen(requete, timeout=20) as r:
            return r.status, json.loads(r.read() or b'{}')
    except urllib.error.HTTPError as e:
        return e.code, {}


def compte(courriel: str, confirme: bool = True) -> str:
    """Crée un compte, confirme éventuellement l'adresse, renvoie son jeton."""
    api = f'{AUTH}/identitytoolkit.googleapis.com/v1/accounts'
    acces = {'email': courriel, 'password': 'secret1', 'returnSecureToken': True}
    jeton = appeler('POST', f'{api}:signUp?key=essai', acces)[1]['idToken']
    if confirme:
        appeler('POST', f'{api}:sendOobCode?key=essai', {'requestType': 'VERIFY_EMAIL', 'idToken': jeton})
        codes = appeler('GET', f'{AUTH}/emulator/v1/projects/{PROJET}/oobCodes')[1]['oobCodes']
        code = [c['oobCode'] for c in codes if c['email'].lower() == courriel.lower()][-1]
        appeler('POST', f'{api}:update?key=essai', {'oobCode': code})
        jeton = appeler('POST', f'{api}:signInWithPassword?key=essai', acces)[1]['idToken']
    return jeton


def role(nom: str) -> Dict[str, Any]:
    return {'fields': {'role': {'stringValue': nom}}}


def principal() -> None:
    # L'émulateur est vidé : les essais repartent toujours de zéro
    appeler('DELETE', f'{AUTH}/emulator/v1/projects/{PROJET}/accounts')
    appeler('DELETE', f'http://127.0.0.1:8085/emulator/v1/projects/{PROJET}/databases/(default)/documents')
    # « owner » contourne les règles, comme la console Firebase
    appeler('PATCH', f'{BASE}/membres/chef@essai.fr', role('admin'), 'owner')
    appeler('PATCH', f'{BASE}/membres/flou@essai.fr', role('membre'), 'owner')

    chef, invite = compte('chef@essai.fr'), compte('invite@essai.fr')
    inconnu, flou = compte('inconnu@essai.fr'), compte('flou@essai.fr', confirme=False)
    recette = {'fields': {'title': {'stringValue': 'Crêpes'}}}
    r, m = f'{BASE}/recettes', f'{BASE}/membres'

    essais = [
        ("le gérant écrit une recette", 'PATCH', f'{r}/a', recette, chef, True),
        ("sans compte : lecture", 'GET', f'{r}/a', None, None, False),
        ("compte non invité : lecture", 'GET', f'{r}/a', None, inconnu, False),
        ("compte non invité : liste", 'GET', r, None, inconnu, False),
        ("compte non invité : écriture", 'PATCH', f'{r}/b', recette, inconnu, False),
        ("compte non invité : s'inviter lui-même", 'PATCH', f'{m}/inconnu@essai.fr', role('admin'), inconnu, False),
        ("compte non invité : liste des membres", 'GET', m, None, inconnu, False),
        ("invité mais adresse non confirmée : lecture", 'GET', f'{r}/a', None, flou, False),
        ("pas encore invité : lecture", 'GET', f'{r}/a', None, invite, False),
        ("le gérant invite", 'PATCH', f'{m}/invite@essai.fr', role('membre'), chef, True),
        ("invité : lecture", 'GET', f'{r}/a', None, invite, True),
        ("invité : écriture", 'PATCH', f'{r}/c', recette, invite, True),
        ("invité : suppression", 'DELETE', f'{r}/c', None, invite, True),
        ("invité : liste des membres", 'GET', m, None, invite, True),
        ("invité : devenir gérant", 'PATCH', f'{m}/invite@essai.fr', role('admin'), invite, False),
        ("invité : inviter quelqu'un", 'PATCH', f'{m}/x@essai.fr', role('membre'), invite, False),
        ("invité : collection inconnue", 'PATCH', f'{BASE}/autre/a', recette, invite, False),
        ("le gérant se retire lui-même", 'DELETE', f'{m}/chef@essai.fr', None, chef, False),
        ("le gérant retire l'invité", 'DELETE', f'{m}/invite@essai.fr', None, chef, True),
        ("invité retiré : lecture", 'GET', f'{r}/a', None, invite, False),
    ]
    rates = 0
    for nom, methode, url, corps, jeton, permis in essais:
        code = appeler(methode, url, corps, jeton)[0]
        bon = code == (200 if permis else 403)
        rates += not bon
        print('ok   ' if bon else 'RATÉ ', code, nom)
    print(f'{len(essais) - rates}/{len(essais)} règles conformes')
    raise SystemExit(rates > 0)


if __name__ == '__main__':
    principal()
