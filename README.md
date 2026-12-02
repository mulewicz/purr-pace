# Health Tracker UI — Flutter

Aplikacja Flutter z logowaniem Firebase Authentication, onboardingiem, pulpitem zdrowotnym, kalendarzami, rejestrowaniem treningów i sesjami Focus Flora.

## Uruchomienie

Projekt zawiera już katalogi platform i ich własną konfigurację. W katalogu projektu uruchom:

```sh
flutter pub get
flutter run
```

Nie trzeba ponownie generować katalogów platform poleceniem `flutter create`.

Firebase Authentication jest skonfigurowane dla iOS i Flutter Web w tym samym projekcie Firebase. Android i macOS wymagają konfiguracji dla swoich platform.

Apple Health i natywny krokomierz obsługiwane są wyłącznie na iOS. Odczyty zdrowotne i komunikaty zgód należy sprawdzić na fizycznym iPhonie. Pogoda korzysta z lokalizacji oraz sieci; Android ma uprawnienie do lokalizacji przybliżonej, wystarczającej do prognozy pogody. Prognoza wymaga także udzielenia zgody w systemie.

## Flutter Web i Vercel

`vercel.json` konfiguruje kompilację Fluttera i publikuje katalog `build/web`. Po zaimportowaniu repozytorium do Vercel kolejne wdrożenia powstają z podpiętej gałęzi Git.

Lokalny build można przygotować poleceniem `flutter build web --release`. Gotowy katalog można wdrożyć także jednorazowo po zalogowaniu do Vercel, poleceniem `npx vercel --prod build/web` wykonanym z katalogu projektu. W konfiguracji Firebase Authentication dodaj końcową domenę Vercel do listy Authorized domains.

Na iPhonie otwórz wdrożenie w Safari i wybierz **Udostępnij → Dodaj do ekranu początkowego → Otwórz jako aplikację internetową**. Wersja web korzysta z tych samych kont Firebase. Wpisy zapisują się w przeglądarce, a pomiary Apple Health pozostają funkcją aplikacji natywnej.

## Kontrola jakości

```sh
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
TZ=Europe/Warsaw flutter test --no-pub --coverage
flutter build web --no-pub
```

Testy obejmują m.in. onboarding, motyw ciemny, odtwarzanie danych, zmianę konta, nieprawidłowe odpowiedzi pogody, liczenie kalorii i sesje skupienia. Strefa `Europe/Warsaw` pozwala odtworzyć przypadek zmiany czasu letniego w testach kalendarza.

## Przechowywanie danych

Profil i ustawienia aplikacji są przypisane do identyfikatora konta. Kalendarz, Focus Flora i ustawienia modułów kalendarza są obecnie lokalne dla urządzenia; nie stanowią oddzielnego magazynu dla każdego konta. Dane lokalne nie są synchronizowane z chmurą. Używane obecnie SharedPreferences nie jest szyfrowanym magazynem danych.

Funkcja usuwania lokalnych danych czyści SharedPreferences i wylogowuje użytkownika; nie usuwa konta Firebase. To odrębna operacja od usunięcia konta na serwerze.

## Dokumentacja

Przegląd i poprawki opisano w [REVIEW_NOTES.md](REVIEW_NOTES.md).

## HealthySync na Vercelu

Integracja korzysta z istniejącego Firebase Authentication i prywatnej kolekcji
`purrPaceHealthSync` w Cloud Firestore. W projekcie Firebase
`health-tracker-ui-ola-2026` utwórz domyślną bazę Firestore w trybie
produkcyjnym, jeśli jeszcze jej nie ma. Dostęp kliencki do tej kolekcji ma być
zablokowany regułami Firestore. Odczyt i zapis wykonuje wyłącznie funkcja Vercel
za pomocą Firebase Admin.

W **Vercel → Settings → Environment Variables** ustaw
`FIREBASE_ADMIN_SERVICE_ACCOUNT` na JSON konta usługi z tego projektu,
z uprawnieniami do odczytu użytkowników Firebase Authentication i odczytu/zapisu
Firestore. Klucz należy zapisać tylko jako zmienną **Production** w Vercelu.
Następnie wdróż **katalog główny repozytorium**, ponieważ folder `build/web`
zawiera wyłącznie pliki Flutter Web i nie zawiera funkcji `api/`.

Użytkownik zalogowany do Purr & Pace otwiera **Settings → Data sources →
HealthySync → Create token**, a następnie w HealthySync wybiera **My own backend**
i wpisuje URL bazowy oraz token wyświetlone w oknie. HealthySync sam dodaje
ścieżkę `/api/apple-health/sync`. Po pierwszym przesłaniu danych wybierz
**Refresh data** albo wróć do Purr & Pace. Token pozwala wyłącznie przesyłać dane
do tego konta. **Replace token** unieważnia stary token, a **Disconnect and
delete data** usuwa zapis z serwera.
