# LogeFacile Mobile

Application Flutter de mise en relation entre **propriétaires** et **locataires** en RDC.

## Fonctionnalités

- Catalogue national de logements et recherche par localisation, loyer et caractéristiques.
- Espace propriétaire : tableau de bord, annonces, demandes de visite et avis reçus.
- Espace locataire : recherche, favoris, demandes de visite et avis.
- Notifications, profil, préférences et paramètres communs.
- Thème clair, sombre ou système, avec une palette LogeFacile centralisée.

Les parcours commerciaux hérités de SHOPPRO (panier, commandes, paiements, livraison, stocks, promotions et boutiques) ne font pas partie du produit LogeFacile. Les routes mobiles correspondantes sont bloquées par `RouteGenerator`, et leurs providers ne sont plus initialisés dans `main.dart`. Les anciennes constantes de routes restent uniquement pour éviter de casser les modules archivés.

## Prérequis

- Flutter stable et Dart compatibles avec le SDK indiqué dans `pubspec.yaml`.
- Android SDK pour exécuter l'application sur Android.
- Le dépôt **LogeFacile_Api** pour les services backend.

## Récupération du projet

```powershell
git clone https://github.com/baraka-cmd/LogeFacile_Mobile.git
cd LogeFacile_Mobile
flutter pub get
```

## Démarrer l'API en local

Dans un autre terminal, récupérez et configurez le dépôt API :

```powershell
git clone https://github.com/baraka-cmd/LogeFacile_Api.git
cd LogeFacile_Api
composer install
Copy-Item .env.example .env
php artisan key:generate
```

Configurez ensuite la base de données dans `.env`. Pour XAMPP/MariaDB, utilisez par exemple :

```dotenv
APP_URL=http://127.0.0.1:8002
DB_CONNECTION=mysql
DB_HOST=127.0.0.1
DB_PORT=3306
DB_DATABASE=logefacile
DB_USERNAME=root
DB_PASSWORD=
```

Créez la base `logefacile` dans MariaDB, puis exécutez :

```powershell
php artisan migrate
php artisan storage:link
php artisan db:seed
php artisan serve --host=0.0.0.0 --port=8002
```

Pour les rappels et l'expiration automatique des visites, laissez également tourner le planificateur Laravel dans un autre terminal :

```powershell
php artisan schedule:work
```

Si des tâches de queue sont utilisées dans votre configuration locale, démarrez aussi :

```powershell
php artisan queue:work
```

## Connecter l'application Flutter à l'API

L'URL se configure avec `LOGEFACILE_API_BASE_URL`. Le port réservé à LogeFacile en local est **8002**.

**Émulateur Android :**

```powershell
flutter run --dart-define=LOGEFACILE_API_BASE_URL=http://10.0.2.2:8002/api/v1
```

**Téléphone Android physique en USB :**

```powershell
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb reverse tcp:8002 tcp:8002
flutter run --dart-define=LOGEFACILE_API_BASE_URL=http://127.0.0.1:8002/api/v1
```

**Téléphone sur le même réseau Wi-Fi :**

Le seeder local crée des comptes de démonstration : `proprietaire1@logefacile.test` et `locataire1@logefacile.test` (mot de passe commun `LogeFacileDemo2026!`). Ces comptes sont réservés au développement local.

Démarrez Laravel avec `--host=0.0.0.0`, autorisez le port 8002 dans le pare-feu Windows, puis utilisez l'adresse IPv4 du PC :

```powershell
flutter run --dart-define=LOGEFACILE_API_BASE_URL=http://ADRESSE_IPV4_DU_PC:8002/api/v1
```

**Application Web :**

```powershell
flutter run -d chrome --dart-define=LOGEFACILE_API_BASE_URL=http://127.0.0.1:8002/api/v1
```

N'utilisez pas `127.0.0.1` depuis un émulateur Android : cette adresse désigne l'émulateur lui-même. Utilisez `10.0.2.2` ou fournissez une URL explicite.

## Vérifications

Avant de livrer une modification :

```powershell
flutter analyze
flutter test
```

Pour produire un App Bundle Android :

```powershell
flutter build appbundle --release --dart-define=LOGEFACILE_API_BASE_URL=https://VOTRE_API/api/v1
```

Ne commitez jamais de jeton, mot de passe ou fichier `.env`. En production, utilisez exclusivement une URL HTTPS.
