# MamaLife — guide d'installation

Contenu du dossier
- `www/index.html` : l'application (c'est ici que tu colles tes 2 clés Supabase)
- `supabase-setup.sql` : script à exécuter une fois dans Supabase
- `.github/workflows/build-apk.yml` : fabrique l'APK automatiquement sur GitHub
- `docs/` : petite page « adresse confirmée » (facultative, pour GitHub Pages)
- `assets/` : logo pour l'icône et l'écran de démarrage Android
- `package.json`, `capacitor.config.json` : réglages de la conversion en application

## A. Supabase (une seule fois)

1. Va sur https://supabase.com, crée un compte puis **New project** (choisis un mot de passe de base de données et la région la plus proche).
2. Menu **SQL Editor → New query** : colle tout le contenu de `supabase-setup.sql`, clique **Run**.
   Cela crée la table des codes d'activation (50 codes générés), la fonction qui consomme un code une seule fois, et la table de sauvegarde en ligne protégée (chaque compte ne voit que sa propre sauvegarde).
3. Pour récupérer les codes à distribuer : **Table Editor → activation_codes**, ou dans le SQL Editor :
   `select code from public.activation_codes where used = false;`
   Pour en créer d'autres : relance la dernière requête `insert ... generate_series(1, 50)` du script.
4. **Project Settings → API** (ou « API Keys ») : copie
   - **Project URL** (ex. `https://abcdxyz.supabase.co`)
   - la clé **anon public** (ou **publishable**).
   Ne copie jamais la clé `service_role` / `secret`.
5. **Authentication → Providers → Email** : laisse « Enable Email provider » et « Confirm email » activés, et mets « Minimum password length » à 8.
6. **Authentication → Emails → Templates** (ou Email Templates) :
   - **Confirm sign up** (lien de confirmation, à l'inscription) : remplace le contenu par
     ```
     <h2>MamaLife</h2>
     <p>Touche le lien pour confirmer ton adresse e-mail :</p>
     <p><a href="{{ .ConfirmationURL }}">Confirmer mon adresse e-mail</a></p>
     ```
   - **Reset password** (mot de passe oublié, reste avec un code) : contenu
     ```
     <h2>MamaLife</h2>
     <p>Ton code : <b>{{ .Token }}</b></p>
     ```
6 bis. **Page affichée après le clic sur le lien** : dans **Authentication → URL Configuration**, mets « Site URL » sur l'adresse d'une page de ton choix. Tu peux utiliser le dossier `docs/` fourni : sur GitHub, **Settings → Pages → Deploy from a branch → main / docs**, puis copie l'adresse donnée (du type `https://ton-nom.github.io/ton-depot/`) dans « Site URL » (et dans « Redirect URLs »). Les dépôts privés demandent un compte GitHub payant pour Pages ; sinon, mets n'importe quelle page web à toi.
   Même si cette page n'est pas configurée, l'inscription fonctionne : l'application se connecte seule dès que le lien a été touché.
7. E-mails : le service d'envoi par défaut de Supabase est limité à très peu d'e-mails par heure. Pour de vraies utilisatrices, configure ton propre service d'envoi dans **Project Settings → Authentication → SMTP Settings** (Brevo, Resend, etc.).
   Pour tester rapidement sans e-mail, tu peux désactiver « Confirm email » (le compte est alors créé tout de suite).

## B. Les fichiers

1. Ouvre `www/index.html` avec un éditeur de texte (Bloc-notes, VS Code…).
2. Tout en haut du script, remplace les deux lignes :
   ```js
   const SB_URL='COLLE_ICI_TON_PROJECT_URL';
   const SB_KEY='COLLE_ICI_TA_CLE_ANON_PUBLIC';
   ```
   par ton Project URL et ta clé anon/publishable (entre les apostrophes). Enregistre.
3. Test rapide : ouvre `www/index.html` dans Chrome. Tu dois voir la fenêtre « Activer MamaLife ». Entre un code → message « Application activée avec succès » (2 secondes) → écran de création de compte / connexion.

## C. GitHub → APK

1. Crée un compte sur https://github.com puis **New repository** (privé ou public), sans README.
2. Envoie **tout le contenu** de ce dossier à la racine du dépôt, y compris le dossier caché `.github`
   (sur le site : **Add file → Upload files**, glisse les fichiers ; si `.github` n'apparaît pas dans ton explorateur de fichiers, active « afficher les fichiers cachés »).
   Le fichier doit se trouver exactement à `.github/workflows/build-apk.yml`.
3. Onglet **Actions** → « Construire l'APK MamaLife » → **Run workflow** (il se lance aussi à chaque modification). Compte 5 à 10 minutes.
4. Quand la pastille est verte : ouvre l'exécution, descends à **Artifacts**, télécharge **MamaLife-APK**, extrais `app-debug.apk`.
5. Envoie l'APK sur le téléphone Android, ouvre-le et autorise l'installation depuis cette source.
6. Pour modifier l'application : change `www/index.html` sur GitHub (icône crayon → Commit) : un nouvel APK est construit.

## Bon à savoir
- Un code d'activation ne marche qu'une fois. Si un téléphone est réinitialisé, remets le code à disposition avec la requête `update ... set used = false` fournie à la fin de `supabase-setup.sql`.
- À l'inscription, un lien de confirmation est envoyé par e-mail : dès qu'il est touché, l'application s'ouvre toute seule et reste connectée jusqu'à ce que la personne se déconnecte.
- Les données sont d'abord gardées sur le téléphone ; la sauvegarde en ligne (manuelle ou automatique) les copie dans le compte e-mail. En se connectant sur un autre téléphone, la sauvegarde peut être restaurée.
- L'APK produit est un APK « debug » : installable directement, mais pas publiable tel quel sur le Play Store (il faudrait une signature de publication).
- La vérification du code se fait dans l'application : elle empêche l'usage normal sans code, mais ne peut pas arrêter quelqu'un de très technique qui modifierait l'APK.
