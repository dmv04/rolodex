# Этап 6. Авторизация и Local Storage

Ветка: `feature/auth-local-storage`  
Проверено: 15.12.2026

## Быстрый старт

1. [`flutter_secure_storage` — pub.dev](https://pub.dev/packages/flutter_secure_storage) — актуальный API для токенов.
2. [Habr: «Между логином и 401: как устроена JWT-авторизация во Flutter»](https://habr.com/ru/companies/friflex/articles/1005474/) — сохранение, чтение и удаление токенов.
3. [Официальный пример `flutter_login`](https://github.com/felangel/bloc/tree/master/examples/flutter_login) — структура `authentication / login / splash / home` и поток входа/выхода.
4. [Flutter docs: Offline-first support](https://docs.flutter.dev/app-architecture/design-patterns/offline-first) — как репозиторий отдаёт кэш при отсутствии сети.
5. [dev.to: Decorator Pattern для кэша API](https://dev.to/coolbeatz71/offline-first-using-the-decorator-pattern-to-cache-api-responses-in-flutter-1e39) — `CachedContactsRepository` поверх `ContactsApiRepository`.

## По файлам проекта

### `lib/data/auth/token_storage.dart`

| Ссылка | Что взять |
|---|---|
| [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) | `read/write/delete/deleteAll`, актуальные `AndroidOptions`, `minSdk 23`, предупреждение про Auto Backup |
| [Habr: JWT во Flutter](https://habr.com/ru/companies/friflex/articles/1005474/) | Методы `saveTokens`, `getAccessToken`, `getRefreshToken`, `deleteTokens` |
| [LogRocket: Securing local storage in Flutter](https://blog.logrocket.com/securing-local-storage-flutter/) | Пример класса `StorageService`; брать только структуру обёртки, Android-опции устарели |

Реализовано: интерфейс `TokenStorage` + реализация `SecureTokenStorage`; ключи `access_token`, `refresh_token`; `clear()` для logout. В тестах — fake-реализация интерфейса, без плагина.

### `lib/data/auth/auth_api.dart`

| Ссылка | Что взять |
|---|---|
| [dummyjson — Auth docs](https://dummyjson.com/docs/auth) | `POST /auth/login`, `GET /auth/me`, `POST /auth/refresh`; поля ответа `accessToken`, `refreshToken`, `id`, `username`, `email`, `firstName`, `lastName`, `image` |
| [Flutter cookbook: Make authenticated requests](https://docs.flutter.dev/cookbook/networking/authenticated-requests) | Заголовок `Authorization: Bearer <token>` |
| [Habr: JWT во Flutter](https://habr.com/ru/companies/friflex/articles/1005474/) | Пример запроса с Bearer-токеном |

В `ApiClient.get/post` добавлен параметр `headers`, чтобы прокидывать `Authorization`.

### `lib/data/auth/auth_user.dart`

| Ссылка | Что взять |
|---|---|
| [dummyjson — Auth docs](https://dummyjson.com/docs/auth) | Поля пользователя из `/auth/login` и `/auth/me` |
| [Flutter docs: JSON and serialization](https://docs.flutter.dev/data-and-backend/serialization/json) | Ручной `fromJson`/`toJson` в стиле существующего `Contact` |

Токены в `AuthUser` не хранить — только в `TokenStorage`.

### `lib/data/auth/auth_repository.dart`

| Ссылка | Что взять |
|---|---|
| [`flutter_login` — `authentication_repository.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/packages/authentication_repository/lib/src/authentication_repository.dart) | Границы репозитория и идею статусов; там фейк без HTTP и токенов — реализация своя |
| [Habr: JWT во Flutter](https://habr.com/ru/companies/friflex/articles/1005474/) | Сохранение токенов при логине и удаление при логауте |
| [dev.to: Session Persistence with Block Store](https://dev.to/anurag_dev/flutters-hidden-gem-for-session-persistence-with-block-store-epi) | Идеи про восстановление сессии, logout и гонки `restore/logout`; сам Block Store не обязателен |

Реализовано: `login` → `AuthApi.login` → `TokenStorage.saveTokens` и кэш профиля; `restoreSession` → токен → `/auth/me` (при сетевой ошибке — кэш профиля); `logout` → локальная очистка токенов и кэшей → фоновая попытка `/auth/logout`.

### `lib/data/auth_state.dart` и `lib/data/auth_cubit.dart`

| Ссылка | Что взять |
|---|---|
| [`flutter_login` — `authentication_bloc.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/lib/authentication/bloc/authentication_bloc.dart) | Переключение `unknown → authenticated/unauthenticated`, загрузка пользователя после логина |
| [`flutter_login` — `authentication_state.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/lib/authentication/bloc/authentication_state.dart) | Состояния сессии; адаптировать `Bloc` → `Cubit` |
| [`flutter_login` — `login_bloc.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/lib/login/bloc/login_bloc.dart) | Только если понадобится отдельный `LoginCubit` |
| [`bloc_test`](https://pub.dev/packages/bloc_test) | Тесты состояний Cubit: `blocTest`, `expect`, `verify` |

Состояния для `rolodex`: `AuthChecking`, `AuthUnauthenticated(message)`, `AuthLoggingIn`, `AuthAuthenticated(user)`.

### `lib/screens/auth_gate.dart`

| Ссылка | Что взять |
|---|---|
| [`flutter_login` — `app.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/lib/app.dart) | Провайдеры над приложением и прослушивание состояния авторизации |
| [`flutter_login` — `splash_page.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/lib/splash/view/splash_page.dart) | Экран/индикатор, пока идёт проверка сессии |

В примере `BlocListener` + `Navigator.pushAndRemoveUntil`; в `rolodex` проще `BlocBuilder` + `switch`: `AuthChecking` → индикатор, `AuthUnauthenticated/AuthLoggingIn` → `LoginScreen`, `AuthAuthenticated` → `GroupsScreen`.

### `lib/screens/login_screen.dart`

| Ссылка | Что взять |
|---|---|
| [`flutter_login` — `login_page.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/lib/login/view/login_page.dart) | Как экран создаёт Cubit/Bloc и получает репозиторий |
| [`flutter_login` — `login_form.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/lib/login/view/login_form.dart) | Структура формы и обработка submit; переписать под Cupertino и существующие `Validators` |
| [`flutter_login` — `login/models`](https://github.com/felangel/bloc/tree/master/examples/flutter_login/lib/login/models) | Только если понадобится `formz`; для двух полей не обязательно |

### `lib/data/contacts_cache.dart`, `lib/data/shared_preferences_contacts_cache.dart` и `lib/data/contacts_cache_repository.dart`

| Ссылка | Что взять |
|---|---|
| [Flutter docs: Offline-first support](https://docs.flutter.dev/app-architecture/design-patterns/offline-first) | Паттерн «сеть → сохранить в кэш; ошибка сети → вернуть кэш» |
| [dev.to: Decorator Pattern для кэша API](https://dev.to/coolbeatz71/offline-first-using-the-decorator-pattern-to-cache-api-responses-in-flutter-1e39) | `CachedContactsRepository implements ContactsRepository` поверх `ContactsApiRepository` |
| [Habr: Offline First. Кэширование](https://habr.com/ru/companies/friflex/articles/902060/) | Стратегии кэша, инвалидация, сериализация |
| [Flutter cookbook: Store key-value data](https://docs.flutter.dev/cookbook/persistence/key-value) + [`shared_preferences`](https://pub.dev/packages/shared_preferences) | Простой кэш JSON-строкой; использовать актуальные `SharedPreferencesAsync`/`SharedPreferencesWithCache` |
| [LogRocket: Hive](https://blog.logrocket.com/handling-local-data-persistence-flutter-hive/) | Если выбран Hive; для актуальной версии смотреть `hive_ce`/`hive_ce_flutter` |

### `lib/main.dart`

| Ссылка | Что взять |
|---|---|
| [`flutter_login` — `app.dart`](https://github.com/felangel/bloc/blob/master/examples/flutter_login/lib/app.dart) | `RepositoryProvider`/`BlocProvider` для `TokenStorage`, `AuthApi`, `AuthRepository`, `AuthCubit`; `home: AuthGate()` |

`ContactGroupsCubit` создаётся и грузит контакты только в ветке `AuthAuthenticated`.

### Тесты

| Ссылка | Что взять |
|---|---|
| [`bloc_test`](https://pub.dev/packages/bloc_test) | Сценарии `AuthCubit`: нет токена, логин успех/ошибка, 401, офлайн с кэшем, logout |
| [`http` — MockClient](https://pub.dev/packages/http) | `AuthApi` без реальной сети |
| [`flutter_secure_storage`](https://pub.dev/packages/flutter_secure_storage) | Настройки плагина; в юнит-тестах лучше fake `TokenStorage` |

## Общий список ссылок

| Ссылка | Тип | Что это |
|---|---|---|
| [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) | docs | Актуальный API secure storage |
| [shared_preferences](https://pub.dev/packages/shared_preferences) | docs | Key-value кэш, актуальные API |
| [Flutter: JSON and serialization](https://docs.flutter.dev/data-and-backend/serialization/json) | docs | `fromJson`/`toJson` |
| [Flutter: Make authenticated requests](https://docs.flutter.dev/cookbook/networking/authenticated-requests) | docs | `Authorization: Bearer` |
| [Flutter: Offline-first support](https://docs.flutter.dev/app-architecture/design-patterns/offline-first) | docs | Паттерн кэша в репозитории |
| [Flutter: Choose a database](https://docs.flutter.dev/data-and-backend/persistence/choose-a-database) | docs | Выбор `shared_preferences`/SQLite/secure storage |
| [Flutter cookbook: Store key-value data](https://docs.flutter.dev/cookbook/persistence/key-value) | docs | Базовый пример `shared_preferences` |
| [dummyjson Auth](https://dummyjson.com/docs/auth) | api | `/auth/login`, `/auth/me`, `/auth/refresh` |
| [`flutter_login` example](https://github.com/felangel/bloc/tree/master/examples/flutter_login) | code | Структура auth/login/splash/home (фейковый репозиторий) |
| [Habr: JWT-авторизация во Flutter](https://habr.com/ru/companies/friflex/articles/1005474/) | article | Токены + `flutter_secure_storage` |
| [Habr: Обновляем токен через Dio](https://habr.com/ru/articles/1018286/) | article | Refresh-токен, 401, очередь запросов |
| [Habr: Offline First. Кэширование](https://habr.com/ru/companies/friflex/articles/902060/) | article | Стратегии кэширования |
| [Habr: Flutter. Все способы защиты данных](https://habr.com/ru/articles/659999/) | article | Обзор безопасности; детали secure storage устарели |
| [Habr: Hive — быстрая локальная база](https://habr.com/ru/articles/498070/) | article | Основы Hive |
| [LogRocket: Securing local storage in Flutter](https://blog.logrocket.com/securing-local-storage-flutter/) | article | `StorageService` поверх secure storage |
| [LogRocket: Hive persistence](https://blog.logrocket.com/handling-local-data-persistence-flutter-hive/) | article | CRUD в Hive |
| [dev.to: Decorator cache](https://dev.to/coolbeatz71/offline-first-using-the-decorator-pattern-to-cache-api-responses-in-flutter-1e39) | article | Кэширующий репозиторий-декоратор |
| [dev.to: Mastering Auth with Dio](https://dev.to/7twilight/mastering-auth-in-flutter-with-dio-from-simple-access-tokens-to-a-refresh-flow-27cf) | article | Access/refresh, interceptor |
| [dev.to: JWT Token Incident](https://dev.to/devmatrash/the-jwt-token-incident-why-your-flutter-apps-cache-isnt-secure-and-how-to-fix-it-56i5) | article | Почему токены не в `SharedPreferences` |
| [dev.to: Session Persistence with Block Store](https://dev.to/anurag_dev/flutters-hidden-gem-for-session-persistence-with-block-store-epi) | article | Восстановление сессии и гонки при logout (advanced) |
| [GitHub: secure-storage](https://github.com/himanshusharma89/secure-storage) | code | Код к статье LogRocket (старые зависимости) |
| [GitHub: Flutter caching with Bloc & Hive](https://github.com/AmirBayat0/Flutter-caching-data-Bloc-And-Hive) | code | Полный пример кэша API + Hive |
| [hydrated_bloc](https://pub.dev/packages/hydrated_bloc) | docs | Альтернатива: автосохранение состояния Cubit (не для токенов) |

## Что устарело / осторожно

- **LogRocket «Securing local storage» (2022):** использует `AndroidOptions(encryptedSharedPreferences: true)`. В `flutter_secure_storage` v10+ старые опции заменены; актуальные настройки — в pub.dev.
- **Habr «Flutter. Все способы защиты данных» (2022):** обзор полезен, но утверждение «шифрование secure storage выключено по умолчанию» и старые Android-опции не применять.
- **LogRocket «Hive» (2021):** пакет `hive` почти не развивается; для нового кода смотреть `hive_ce`/`hive_ce_flutter` (его же использует `hydrated_bloc 11`).
- **`flutter_login`:** `AuthenticationRepository` фейковый, токены не сохраняет, UI на Material + `formz`. Берём структуру и поток, не код репозитория.
- **`shared_preferences` cookbook:** пример через `SharedPreferences.getInstance()`; в pub.dev для нового кода рекомендуют `SharedPreferencesAsync`/`SharedPreferencesWithCache`.
- **Block Store:** Android-only и заметно сложнее; для минимального этапа 6 не нужен.
