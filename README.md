# Purr & Pace

Aplikacja Flutter do monitorowania aktywności, snu i nawodnienia. Pozwala rejestrować treningi, planować wydarzenia w kalendarzu i zdobywać odznaki za ukończone sesje Focus.

## Jak sprawdzić aplikację

Otwórz [wersję webową](https://health-tracker-ui-plum.vercel.app) i wybierz **Visualisation** na ekranie logowania. Tryb demonstracyjny używa przykładowych danych i nie wymaga konta. Aby zapisywać własne wpisy, wybierz **Create an account** lub zaloguj się przez Firebase Authentication.

Na iPhonie otwórz stronę w Safari i wybierz **Udostępnij → Dodaj do ekranu początkowego**.

## Uruchomienie lokalne

Projekt korzysta z Fluttera 3.50.0. Skonfigurowane platformy Firebase to Web oraz iOS. Katalogi Android i macOS zawierają projekty platformowe, ale nie mają pełnej konfiguracji Firebase.

```sh
flutter pub get
flutter run -d chrome
```

Na fizycznym iPhonie otwórz `ios/Runner.xcworkspace` w Xcode. Wybierz target Runner, ustaw swój zespół w **Signing & Capabilities** i sprawdź dostępność HealthKit. Wybierz podłączony telefon i uruchom aplikację. W **Settings → Data sources → Apple Health** zezwól na odczyt wybranych danych. Jeśli zmieniasz identyfikator aplikacji, zaktualizuj również konfigurację Firebase dla iOS.

## Dane i integracje

- Aplikacja przechowuje lokalne wpisy i ustawienia oddzielnie dla poszczególnych kont. SharedPreferences nie zapewnia szyfrowania. Usunięcie danych lokalnych nie usuwa konta Firebase.
- Natywna wersja iOS korzysta z HealthKit i krokomierza. W przeglądarce można zaimportować eksport Apple Health lub skonfigurować HealthySync.
- Pogoda w kalendarzu wymaga połączenia z siecią i dostępu do lokalizacji.

### HealthySync w wersji webowej

1. Po zalogowaniu otwórz **Settings → Data sources → HealthySync → Create token**.
2. W HealthySync wybierz **My own backend** i wklej adres bazowy oraz token z aplikacji. HealthySync dodaje ścieżkę `/api/apple-health/sync`.
3. Wybierz zakres pomiarów. Pierwszą synchronizację zacznij od ostatnich 24 godzin, aby ograniczyć rozmiar przesyłki.
4. W Purr & Pace wybierz **Refresh data**. Opcja **Replace token** unieważnia stary token, a **Disconnect and delete data** usuwa zapis z serwera.

Funkcja Vercel w `api/apple-health/sync.js` zapisuje dane synchronizacji w kolekcji Firestore `purrPaceHealthSync`. Dostęp do niej odbywa się przez backend. Samo `flutter run` nie uruchamia funkcji Vercel.

## Testy i CI

```sh
dart format --output=none --set-exit-if-changed lib test patrol_test
flutter analyze --no-pub
TZ=Europe/Warsaw flutter test --no-pub
node --check api/apple-health/sync.js
flutter build web --release --no-pub
```

Strefa Europe/Warsaw pozwala sprawdzić dni zmiany czasu. Testy Patrol w przeglądarce wymagają Node.js, npm i narzędzia patrol_cli dostępnego w PATH.

```sh
dart pub global activate patrol_cli 4.10.0
patrol test -d chrome --web-workers 1
```

Plik `.github/workflows/flutter.yml` definiuje powyższe kontrole dla push i pull request. Testy Patrol sprawdzają walidację logowania i otwieranie trybu demonstracyjnego.

## Wdrożenie

W Vercel ustaw katalog główny repozytorium jako źródło projektu. Plik `vercel.json` definiuje budowanie Flutter Web i katalog wynikowy `build/web`. Backend wymaga zmiennej **Production** typu **Secret** o nazwie `FIREBASE_ADMIN_SERVICE_ACCOUNT`, zawierającej JSON konta usługi Firebase. Nie umieszczaj klucza ani tokenów w repozytorium. Po zmianie sekretu wykonaj ponowne wdrożenie.

Po połączeniu projektu Vercel z GitHubem można wdrażać zmiany z gałęzi `main`. Ręczne wdrożenie aplikacji wraz z API uruchom z głównego katalogu projektu poleceniem `npx vercel --prod --scope ola-1a41`.
