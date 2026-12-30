# 📖 Contexte & Spécifications Techniques — ComicStream

## Présentation Google Play

Le kit `marketing/play-store/` utilise la vraie interface de ComicStream avec des livres et profils serveurs fictifs. Il contient aussi une vidéo promotionnelle française Full HD de 27,9 secondes et sa miniature, générées à partir de ces captures avec une piste audio silencieuse. Les illustrations de démonstration restent hors des assets de production. Voir le [guide du kit](../marketing/play-store/README.md) pour les exports, leur provenance et leur régénération.

Chaque release GitHub inclut les APK installables et l’AAB signé destiné à la
publication manuelle dans la Play Console. L’AAB ne doit pas être installé
directement sur un appareil.

Ce document résume l'environnement matériel, l'infrastructure serveur, les protocoles réseau, et l'état actuel de l'application **ComicStream**.

## Workflow de versionnement

Tout commit doit créer un nouveau tag de version. Un tag existant ne doit jamais
être déplacé ni réutilisé : chaque modification finalisée passe par une nouvelle
release, avec une incrémentation `patch` par défaut via
`./scripts/bump_and_push.sh patch` (ou `minor`/`major` sur demande explicite).

## Synchronisation de compte (préparation)

Firebase Authentication et Cloud Firestore constituent le backend prévu pour
la synchronisation multi-appareils. Avant envoi, les profils de serveurs, la
progression et les réglages sont chiffrés côté client ; les mots de passe de
serveurs sont également gardés dans le coffre sécurisé de l'OS. La phrase de
récupération n'est jamais stockée par l'application : l'utilisateur dispose d'un
contrôle visuel (masquage/affichage), d'un champ de confirmation, d'une boîte de
dialogue de vérification avant enregistrement, et de la possibilité de modifier
sa phrase secrète à tout moment sur un coffre déverrouillé. Les fichiers, couvertures
et chemins locaux ne sont pas synchronisés. La configuration de projet reste
décrite dans `docs/FIREBASE_SETUP.md` et ne doit inclure aucun secret dans ce
dépôt.

Sans projet Firebase relié à l’application, l’écran Compte reste accessible et
explique que la synchronisation sera disponible après la configuration. Il ne
tente alors pas d’accéder aux services Firebase : le lecteur et les données
locales restent utilisables.

La progression de lecture est conservée séparément pour chaque couple
livre/appareil. À l’ouverture d’un livre, ainsi qu’au retour au premier plan
d’un lecteur déjà ouvert, ComicStream compare sa position locale avec la
dernière position différente d’un autre appareil. Le dialogue affiche le nom
de l’appareil, les pages ou chapitres et les dates, puis propose de continuer
depuis cet appareil, de conserver la position locale ou d’ignorer la révision.
Aucun écrasement n’est effectué sans ce choix. Le lecteur s’ouvre tout de suite à la position locale : la comparaison (`SyncedReaderGate`) tourne en arrière-plan et ne recharge le lecteur que si la position distante est choisie ; l’empreinte SHA-256 est calculée dans un isolat. Une révision ignorée n’est plus
proposée tant que l’appareil distant n’a pas avancé. Ce choix ne remplace ni les
favoris ni les marque-pages.
Les conflits concernant les serveurs ou les réglages restent résolus depuis
l’écran Compte.
Un conflit de serveurs ou de réglages détecté pendant une synchronisation
automatique est signalé dans l’écran Compte avec un bouton permettant de le
résoudre ; les divergences de lecture sont traitées dans le livre concerné.
Après un choix de résolution, ce même conflit est retiré des flux automatique
et manuel afin de ne jamais demander deux fois la même décision.
Chaque appareil conserve aussi une sauvegarde globale chiffrée distincte, repérée par
un nom modifiable depuis Compte (ou un alias aléatoire par défaut). Ce nom est
placé dans l’enveloppe chiffrée et ne contient ni modèle ni identifiant matériel.
Le nouveau nom est toujours enregistré localement ; si le serveur est
momentanément indisponible, l’interface l’indique et la prochaine
synchronisation envoie la sauvegarde renommée.
Le bouton de
synchronisation manuelle demande quelle sauvegarde utiliser ; choisir un autre
appareil restaure ses données localement et en fait la nouvelle référence
partagée. La synchronisation automatique ne restaure jamais une sauvegarde
globale ; ce mécanisme reste réservé à la récupération explicite.
Une petite icône de nuage dans la barre de la bibliothèque indique uniquement
qu’une synchronisation est en cours.
Après une synchronisation, les profils de serveurs importés rechargent aussi la
liste en mémoire : ils sont visibles immédiatement dans l’onglet Serveur, sans
redémarrage de l’application.
Pendant une synchronisation manuelle, le bouton indique l’opération en cours et
une barre de progression est affichée afin d’éviter les doubles appuis.
Lorsqu’une BD déjà connue est téléchargée sur un nouvel appareil, son état
initial non lu n’écrase pas la progression chiffrée : le choix est proposé à
la première ouverture du livre.
Après le choix d’une progression distante, le pourcentage affiché est recalculé
à partir de la page et du nombre total de pages, puis la bibliothèque locale est
rechargée.
Au chargement de la bibliothèque, ce pourcentage est également toujours dérivé
de la page enregistrée afin de corriger les données issues d’anciennes versions.
Pour un EPUB, la position relative dans le chapitre est synchronisée en plus de
l’index du chapitre. Elle est rétablie proportionnellement sur l’autre écran,
sans qu’un ancien défilement local puisse écraser un chapitre plus récent reçu
du cloud. Les cartes et les propositions de reprise affichent donc un chapitre,
numéroté à partir de 1, plutôt qu’une page.
Les réglages de lecture portent leur véritable date de dernière modification :
une synchronisation sans changement ne les présente plus comme une nouvelle
version concurrente sur chaque appareil.
Les enregistrements locaux de progression (page, marque-page et favori) sont
sérialisés : un changement rapide de page dans un lecteur PDF, CBZ ou EPUB ne
peut plus finir par réécrire une position plus récente. Le processus partage
aussi un verrou entre synchronisation automatique et manuelle afin que deux
exécutions simultanées ne créent pas de conflits artificiels. Une réception
distante recharge immédiatement la bibliothèque déjà ouverte, sans générer un
nouvel envoi vers le cloud.
Les réglages distants rechargent aussi le thème visible immédiatement, sans
attendre le redémarrage de l’application.
Chaque fichier importé ou téléchargé reçoit une empreinte SHA-256 calculée en
flux. Cette empreinte devient l’identifiant prioritaire de sa progression : un
renommage ou un déplacement — y compris entre deux profils de serveur ayant
des identifiants locaux différents — n’interrompt plus le suivi, tandis que
deux éditions différentes portant un titre similaire ne sont jamais confondues.
Elle permet aussi de reprendre un EPUB, PDF ou CBZ importé localement après
l’import du même fichier sur un autre appareil, sans envoyer son chemin local.
L’ajout d’un tome, d’un favori ou d’un marque-page déclenche également une
synchronisation automatique ; leur date de modification est transmise avec la
progression. Les modifications rapprochées sont regroupées pendant cinq
secondes avant l’envoi.

L’onglet **Fichiers**, placé au même niveau que l’onglet Serveur, analyse tout
le stockage partagé du téléphone, sous-dossiers inclus. Il demande au préalable
l’autorisation Android appropriée (accès spécial sur Android 11+, permission de
lecture sur Android 8–10), uniquement après une action explicite « Scanner le
téléphone ». Il ne présente que les formats lisibles (CBZ/CBR/ZIP, PDF et EPUB),
puis permet de décocher les livres à ne pas conserver avant l’import. Les
fichiers retenus sont copiés dans le stockage de ComicStream, indexés avec leur
couverture quand elle est disponible et peuvent être lus hors ligne sans
provenance serveur.

Après le téléchargement ou l’import d’un livre déjà lu ailleurs, la décision de
reprise est présentée à l’ouverture du lecteur avec l’appareil source et les
deux positions ; elle ne modifie aucun autre livre.

Les filtres de la bibliothèque restent sur une rangée horizontalement défilable,
avec un pictogramme et un état sélectionné discret, afin de conserver les livres
et l’action de reprise visibles dès l’ouverture.
Les libellés courts de la navigation basse sont également maintenus sur une
ligne.
Pour préserver les boutons et sélecteurs horizontaux sur les téléphones étroits,
l’interface plafonne le facteur de texte Android à 115 %.

> [!CAUTION]
> **RÈGLE ABSOLUE DE SÉCURITÉ & ANONYMAT : ZÉRO DONNÉE PRIVÉE DANS LE DÉPÔT**
> Le dépôt étant public, il est **strictement interdit** de commiter la moindre information personnelle ou sensible :
> - ❌ Aucun mot de passe, token API, clé privée, fichier keystore (`.jks`, `.keystore`, `.pepk`) ou compte de service (`service_account.json`).
> - ❌ Aucun identifiant matériel unique (numéro de série ADB, adresses MAC).
> - ❌ Aucune adresse IP privée réelle, nom d'hôte ou arborescence locale personnelle (utiliser uniquement des placeholders génériques : `192.168.1.100`, `user`, `0123456789ABCDEF`, `/media/comics/...`).
> - ❌ Les notes privées doivent rester locales et être systématiquement ignorées par `.gitignore`.

---

## 🛠️ 1. Environnement Matériel & Système

* **Appareil Cible Principal** :
  * **Modèle** : Huawei MediaPad M5 Lite (`BAH2-W19`)
  * **Écran** : 10.1 pouces IPS LCD, Définition 1920 × 1200 pixels (~224 ppi)
  * **Système d'Exploitation** : Android 8.0.0 (Oreo, API level 26)
  * **Connexion ADB** : Câble USB / Réseau (`0123456789ABCDEF`)
* **Environnement de Développement** :
  * **SDK Flutter** : Flutter 3.27.4 (Dart 3.6.2), version de la CI GitHub ; elle fige `intl` à 0.19.0, ne pas monter `intl` ni tester avec un Flutter plus récent (`pdfrx` 1.0.103 n'y compile plus). SDK local dédié : `/root/flutter-3.27.4/bin/flutter`.
  * **Architecture Applicative** : Provider (State Management) + SQLite/SharedPreferences (Persistance locale) + pdfrx (Moteur PDF C++) + archive (CBZ/ZIP).

---

## 🌐 2. Infrastructure Serveur & Réseau

* **Serveur de Fichiers Local (NAS)** :
  * **Hôte** : Serveur NAS (`192.168.1.100`)
  * **Protocole** : Serveur FTP Standard (Port 21, Utilisateur : `user`)
  * **Répertoire Racine des Bandes Dessinées** :
    ```
    /media/comics/BOOKS
    ```
  * **Arborescence type** :
    * `/media/comics/BOOKS/BD/` *(ex: Conquêtes, XIII, Centaures, Sillage...)*
    * `/media/comics/BOOKS/Manga/` *(ex: Planetes...)*
    * `/media/comics/BOOKS/Comics US/` *(ex: Red Son, V pour Vendetta, Invincible...)*
    * `/media/comics/BOOKS/Livres/`
    * `/media/comics/BOOKS/AUDIO/`

---

## 📑 3. Formats de Fichiers Pris en Charge

| Format | Extension | Traitement par l'application |
| :--- | :--- | :--- |
| **CBZ / ZIP** | `.cbz`, `.zip` | Lecture native ultra-rapide via `CbzReaderScreen` (décompression mémoire des pages). |
| **CBR / RAR** | `.cbr`, `.rar` | Décompression des archives d'images vers le lecteur de BD. |
| **PDF** | `.pdf` | **Double mode** : <br>1. **Conversion Auto en CBZ Native Sans Perte** : Extraction native directe bit à bit via `pdfimages -all` (100% qualité d'origine, zéro recompression) avec repli sur rendu matriciel Ultra HD 300 DPI pour les PDF vectoriels/textes.<br>2. **Lecture Directe Instantanée** : Rendu vectoriel C++ à la volée via `PdfReaderScreen` (0.0s d'attente). |
| **EPUB** | `.epub` | Format ebook supporté. |

---

## ⚡ 4. Fonctionnalités Implémentées & État Actuel

### 🖥️ Interface PC (fenêtre ≥ 900 px)
* `lib/utils/desktop_layout.dart` (`DesktopLayout.isWide`, `DesktopContent`) : menu latéral (`_DesktopSidebar` dans `home_screen.dart`) au lieu de la barre du bas, contenu centré ≤ 1180 px. Le mobile est inchangé. Pages en colonne lisible : Compte 720 px, Réglages 800, guide serveur 860, Téléchargements 900 ; toute nouvelle page doit passer par `DesktopContent`.
* Bibliothèque : en-tête sur une ligne, 3 cartes « Reprendre ». Fichiers : sélecteurs fichier/dossier (`file_picker`) + tableau. Serveurs : liste + guide compact.
* Lecteur CBZ : double page en paysage large (`ReaderSettingsService.doublePage`, local, non synchronisé ; bouton « 1 page / 2 pages » dans la barre du haut, touche D) ; les items du `PageView` sont des doubles pages, `_currentPage` reste un index de page.
* UX souris/clavier (le visuel reste celui du mobile, choix de l'utilisateur) : clic droit et menu ⋮ au survol sur `BookCard` ; `showAdaptiveSheet` (`desktop_layout.dart`) = tiroir sur mobile, fenêtre centrée sur PC, utilisé à la place de `showModalBottomSheet` ; molette = page suivante/précédente dans le lecteur CBZ horizontal (Ctrl + molette = zoom) ; lecteurs CBZ / PDF / EPUB : souris au bord haut ou bas = barres affichées, masquées en quittant le bord (`ReaderMouseReveal`, `reader_controls.dart`), M ou Entrée = afficher/masquer ; Échap / Alt+← / bouton « précédent » de la souris = retour (`_DesktopNavigationShortcuts`, `main.dart`) ; bibliothèque : Ctrl+F / Ctrl+K = recherche, F5 = recharger.
* Maquette : https://claude.ai/artifact/P2MGK8uYj467c7PvNTarpJ (planches V2 « logiciel » non retenues : l'utilisateur garde le design actuel).
* Captures : build Linux (`flutter build linux --debug`) lancé sous WSLg, `xdotool` + `import`.

### ✅ Sélection multiple (bibliothèque)
* Appui long (ou Ctrl + clic sur PC) sur un livre ou une série → mode sélection (`_selection` dans `library_screen.dart`, barre `_buildSelectionBar` par-dessus l'en-tête). Actions : tout sélectionner (Ctrl+A), lu/non lu, favoris, déplacer vers une série, supprimer (Suppr). Échap / retour vide la sélection.
* « Déplacer » écrit `BookItem.customSeries` (champ JSON optionnel, prioritaire dans `SeriesItem._extractSeriesName`) ; « Série automatique » l'efface. Méthodes groupées dans `LibraryProvider` (`deleteBooks`, `setBooksCompleted`, `setBooksFavorite`, `moveBooksToSeries`).
* Test : `test/library_selection_test.dart` (simule path_provider ; largeur 800 car la ligne d'en-tête déborde à 420 px avec la police de test).

### 🌐 Langue et icône
* Langue choisie dans Réglages → Apparence (`ThemeProvider.setLanguage`, clé `app_language`, locale globale `userLocale` dans `lib/l10n/l10n.dart`) ; non synchronisée. Après un changement, `main.dart` reconstruit tout l'arbre, car les widgets lisent le getter global `l10n`.
* Icône (v2.0.59) : néon pleine surface ; fond adaptatif Android `#03042A`, premier plan `assets/icon/app_icon_foreground.png` (dessin à 62 % du canevas). Regénérer avec `dart run flutter_launcher_icons` ; le `.ico` Windows est fait à la main (ImageMagick).
* Play Store : la CI publie sur la piste interne. Passage en production : workflow `promote_playstore.yml` (`gh workflow run promote_playstore.yml -f version_code=<n>`), qui reprend la version de la piste interne sans recompiler ; il utilise l’environnement GitHub `production` (clé Play). Dernière promotion : v2.0.79 (134), le 30/12/2026.
* Détection des mises à jour (`UpdateService.checkUpdate`) : appli installée par le Play Store → Play Core (`PlayUpdateService`, canal `comicstream/play_update`), sans repli sur GitHub, car les releases GitHub devancent la production Play ; APK installé à la main et PC → dernière release GitHub.

* Vue « Console » (`lib/widgets/console_library_view.dart`, `LibraryViewMode.console`) : mode par défaut sur PC dans une fenêtre large, plein largeur, masquée pendant une recherche. Rangée de séries en « cover flow » (sélection centrée et de face, voisines inclinées via `ConsoleTile.tilt`, marges latérales d'une demi-largeur ; pile qui se range sous la jaquette sélectionnée), fiche (Reprendre / Voir les tomes / Fiche de la série), rangée de tomes. Flèches, Entrée, Échap, A/E (AZERTY, langue fr) ou Q/E = filtre : touche lue par position physique (`isConsolePrevKey`, `console_kit.dart`), libellé selon la langue. Tailles calculées sur la hauteur, `FittedBox` en dernier recours. Maquette validée : artefact « Étagère 3D ComicStream ».
* Regroupement en séries (`SeriesItem._extractSeriesName`) : dossier parent du chemin serveur, sinon du chemin d'origine d'un import local (`BookItem.sourcePath`, gardé depuis la v2.0.75 ; un nouveau scan du dossier le complète pour les livres déjà importés), sauf dossiers « fourre-tout » (Téléchargements, BD, Livres…) ; un numéro final « 007 » / « 01 » est retiré (« Injustice 2 007 » → « Injustice 2 »). Rayon (`SeriesItem.category`) = dossier après `BOOKS`, sinon le parent du dossier de série ; la vue Console affiche une rangée de rayons (BD, Manga, Comics US, Livres, Autres) dès qu'il y en a au moins deux.

* Pages Console PC : `console_servers_view.dart` (serveurs, dossier ouvert, actions ; Échap = dossier parent, F5) et `console_downloads_view.dart` (en cours, file dans l'ordre de démarrage, historique ; Espace = pause/reprise, Suppr = annuler). Composants communs : `console_kit.dart`. Hooks de test : `ServerProvider.debugShow`, `DownloadProvider.debugSetTasks`.

* Pause des téléchargements : `DownloadProvider.pauseDownload/resumeDownload` ; annulation avec la raison `WebDavService.pauseReason`, qui garde le `.tmp` (reprise par en-tête Range). En FTP, la reprise repart de zéro.

### 🔐 Compte sur Windows
* Firebase desktop configuré par `--dart-define-from-file=firebase_desktop.json` (secret CI `FIREBASE_DESKTOP_CONFIG`, détails `docs/FIREBASE_SETUP.md`). Connexion Google sur Windows par le navigateur (`desktop_google_sign_in.dart`), active seulement si le build contient `GOOGLE_DESKTOP_CLIENT_ID` (voir `docs/FIREBASE_SETUP.md`).

### 🪟 Ouverture d'un fichier depuis Windows
* Lecteur par défaut / « Ouvrir avec » : `main(args)` lit le chemin transmis par Windows, `LaunchFileService` (`lib/services/launch_file_service.dart`) retrouve le livre par empreinte SHA-256 ou l'importe, puis ouvre le lecteur.
* Limite : pas d'instance unique ; un double-clic avec l'app déjà ouverte lance une deuxième fenêtre.

### 📥 Gestionnaire de Téléchargement & File d'attente
* **Téléchargements Simultanés (Multi-queue)** : Jusqu'à 2 transferts en parallèle sans bloquer la bande passante ni la mémoire de la tablette.
* **Minuteur Dynamique (ETA)** : Calcul du temps restant en direct (*ex: `~ 15s restantes`*).
* **Bouton « Tout télécharger » Intelligent** : Détecte les tomes déjà présents et ne télécharge que les nouveautés, avec affichage `Tous téléchargés ✅` si tout est complet. Bouton plein (couleur principale) dans la fiche série et dans l’explorateur serveur, libellé « Tout télécharger (n) ».
* **Fonctionnement en Arrière-Plan** : Bouton « Arrière-plan » permettant de naviguer dans l'application pendant que les transferts et conversions se poursuivent en tâche de fond.
* **Gestion du Local** : Bouton 3-petits-points pour « Supprimer du local » sans toucher au serveur distant.

### 🎨 Rendu & Super-Échantillonnage Automatique
* **Adaptation Automatique à l'Écran (+35% de netteté)** : Détecte la résolution physique de la tablette et génère les pages de conversion à ~2600 pixels de hauteur pour un zoom parfait dans les bulles.
* **Extraction Automatique des Couvertures** : Extraction de la page de couverture pour toutes les BDs locales et distantes avec auto-récupération en arrière-plan.
* **Filtres d'Affichage** : Anti-aliasing et `FilterQuality.high` sur toutes les images pour éliminer tout flou.

---

Interface traduite (FR, EN, ES, DE, IT, PT) selon la langue du téléphone ;
voir `docs/ARCHITECTURE.md` › Langues de l'interface. Un mot de passe serveur
illisible dans le stockage sécurisé (« bad base-64 » après certaines
réinstallations) ne masque plus la liste des serveurs ; le profil reste
affiché et seul le mot de passe est à ressaisir.

## 🗂️ 5. Structure des Données Locales

* **Base de données / Métadonnées** : `SharedPreferences` stockant les profils serveurs et les listes d'objets `BookItem`. La liste des livres décodée est conservée en mémoire par `DatabaseService`.
* **Répertoires de Stockage (Documents App)** :
  * `.../app_flutter/books/` : Fichiers `.cbz`, `.pdf` téléchargés en local.
  * `.../app_flutter/covers/` : Miniatures JPEG extraites des couvertures.
  * `.../app_flutter/remote_covers_cache/` : Cache des couvertures explorées sur le serveur.
  * `.../temp/` : Répertoire temporaire de rendu éphémère nettoyé après chaque conversion.
