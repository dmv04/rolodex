# Rolodex

Учебное приложение «Контакты» на Flutter (Cupertino). Практические задания
индивидуального плана:

- **Этап 3. Flutter Core**: несколько экранов с навигацией и форма ввода
  с валидацией;
- **Этап 4. State Management**: загрузка данных с состояниями «загрузка /
  данные / ошибка» на Cubit (`flutter_bloc`);
- **Этап 5. REST API**: загрузка контактов с сервера, отправка нового
  контакта и обработка сетевых/серверных ошибок;
- **Этап 6. Авторизация и Local Storage**: вход по токену, сохранение сессии,
  выход из аккаунта и локальный кэш для запуска без сети.

## Экраны

| Экран | Файл | Что показывает |
|---|---|---|
| Вход | `lib/screens/login_screen.dart` | форма логина и пароля, ошибки входа и подсказка демо-доступа |
| Переключатель сессии | `lib/screens/auth_gate.dart` | проверка сессии, экран входа или списки |
| Списки | `lib/screens/groups_screen.dart` | группы контактов в двух секциях (системная и «Мои списки») с количеством контактов, кнопка «Выйти» |
| Контакты группы | `lib/screens/contacts_screen.dart` | контакты группы с разбивкой по первой букве фамилии, кнопка «+» для добавления |
| Карточка контакта | `lib/screens/contact_detail_screen.dart` | аватар с инициалами, ряд кнопок действий, поля контакта |
| Новый контакт | `lib/screens/contact_form_screen.dart` | форма с валидацией |

## Скриншоты

| Списки | Контакты группы |
|---|---|
| ![Списки](docs/screenshots/Screenshot_1.png) | ![Контакты группы](docs/screenshots/Screenshot_2.png) |

| Карточка контакта | Новый контакт |
|---|---|
| ![Карточка контакта](docs/screenshots/Screenshot_3.png) | ![Новый контакт](docs/screenshots/Screenshot_4.png) |

Ошибки валидации (пустые имя и фамилия, телефон `abc`, email `test@`):

![Ошибки валидации](docs/screenshots/Screenshot_5.png)

## Навигация

```
Списки ──► Контакты группы ──► Карточка контакта
                │
                └──(+)──► Новый контакт ──(Готово)──► контакт возвращается в список
```

- переходы через `Navigator.push` и `CupertinoPageRoute`;
- данные передаются через конструктор экрана (`groupId`, `contact`);
- форма открывается модально (`fullscreenDialog: true`) и возвращает
  результат через `Navigator.pop(contact)`.

## Форма и валидация

- `Form` + `GlobalKey<FormState>`, поля `CupertinoTextFormFieldRow`;
- `autovalidateMode: AutovalidateMode.onUserInteraction`: ошибка появляется
  сразу при вводе;
- правила проверки вынесены в `lib/utils/validators.dart`:
  - имя и фамилия обязательны, не длиннее 50 символов;
  - телефон необязателен; если заполнен, то только цифры, пробелы, `+ - ( )`,
    от 10 до 15 цифр;
  - email необязателен; если заполнен, то в формате `name@example.com`.

## Управление состоянием (этап 4)

Подход: **Cubit** из пакета `flutter_bloc`, состояния описаны sealed-классом
на `equatable`.

### Схема

```
ContactsRepository ──► ContactGroupsCubit ──emit(state)──► BlocBuilder ──► экраны
 (API или fake)          loadContactGroups()                 GroupsScreen
                         addContact()                        ContactsScreen
                         nextContactId()
```

| Слой | Файл | Ответственность |
|---|---|---|
| Интерфейс | `lib/data/contacts_repository.dart` | `fetchGroups()` и `createContact(Contact)` |
| Реализация API | `lib/data/contacts_api_repository.dart` | `GET /users?limit=0&select=...`, `POST /users/add`, маппинг JSON в `Contact` |
| Фейковая реализация | `lib/data/fake_contacts_repository.dart` | имитирует сеть: задержка и случайная ошибка загрузки/сохранения |
| Состояния | `lib/data/contact_groups_state.dart` | `Loading`, `Loaded(groups, isSaving, saveError)`, `Error(message)` |
| Cubit | `lib/data/contact_groups_cubit.dart` | загрузка групп, добавление контакта, следующий id |
| UI | `lib/screens/groups_screen.dart`, `contacts_screen.dart` | `BlocBuilder`, `BlocListener`, исчерпывающий `switch` по состоянию |

### Состояния экрана «Списки»

| Состояние | Что видит пользователь |
|---|---|
| `ContactGroupsLoading` | индикатор загрузки |
| `ContactGroupsError` | сообщение из `ApiFailure` и кнопка «Повторить» |
| `ContactGroupsLoaded` | группы контактов со счётчиками |

| Загрузка | Ошибка | Данные |
|---|---|---|
| ![Загрузка](docs/screenshots/Screenshot_6.png) | ![Ошибка](docs/screenshots/Screenshot_7.png) | ![Данные](docs/screenshots/Screenshot_1.png) |

### Решения

- **Cubit, а не Bloc**: событий немного (загрузить, добавить контакт),
  отдельные классы событий были бы лишним кодом.
- **Sealed-состояния**: невозможные комбинации (одновременно «загрузка»
  и «ошибка») исключены типами, а `switch` в UI проверяется компилятором
  на полноту.
- **`Equatable`**: состояния сравниваются по значению, поэтому одинаковые
  состояния не перерисовывают UI, а тесты сравнивают их напрямую.
- **Внедрение зависимостей**: репозиторий передаётся в cubit через
  конструктор, а в приложение — через
  `RolodexApp(authRepository: ..., contactsRepository: ...)`. В тестах
  подставляется детерминированный фейк (`delay: Duration.zero`,
  `shouldFail: () => true/false`).
- **`BlocProvider` над `CupertinoApp`**: cubit доступен на всех экранах,
  открытых через `Navigator.push`.
- **Проверка `isClosed` после `await`**: если cubit закрыли во время загрузки,
  `emit` не вызывается.
- **Повтор после ошибки** снова показывает индикатор загрузки:
  `loadContactGroups()` начинается с `emit(Loading)`.

### Как воспроизвести ошибку

Ошибка выпадает примерно при каждом третьем запуске. Чтобы получить её
гарантированно, временно поменяй в `lib/main.dart`:

```dart
runApp(RolodexApp(repository: FakeContactsRepository(shouldFail: () => true)));
```

После изменения `main()` нужен hot restart (`R`), hot reload его не применит.
С этапа 5 основной репозиторий — `ContactsApiRepository` (с этапа 6 он
обёрнут в `CachedContactsRepository`); этот способ остаётся для проверки
сценария с fake.

## Работа с REST API (этап 5)

Данные загружаются с [dummyjson.com](https://dummyjson.com), новый контакт
отправляется POST-запросом. HTTP-слой отделён от Cubit: UI не знает про
`http`, статусы и `statusCode`.

### Endpoint'ы

| Метод | URL | Назначение | Успешный ответ |
|---|---|---|---|
| `GET` | `/users?limit=0&select=id,firstName,lastName,phone,email` | все контакты | `200`, объект с массивом `users` |
| `POST` | `/users/add` | создать контакт | `201`, созданный контакт с `id` |

Базовый URL по умолчанию — `https://dummyjson.com`. Его можно переопределить:

```bash
flutter run --dart-define=API_BASE_URL=https://dummyjson.com
```

### Слои

| Файл | Ответственность |
|---|---|
| `lib/data/api/api_client.dart` | транспорт: URL, timeout, заголовки, статусы, JSON, `utf8.decode` |
| `lib/data/api/api_failure.dart` | `sealed ApiFailure`: `NetworkFailure`, `TimeoutFailure`, `ServerFailure`, `RequestFailure`, `ParseFailure` |
| `lib/data/contacts_api_repository.dart` | `ContactsRepository` поверх `ApiClient`; плоский список `users` превращает в группу «Все контакты» |
| `lib/data/contact.dart` | `fromJson`, `toJson`, `toCreateJson` (без `id`) |
| `lib/data/contact_groups_cubit.dart` | `loadContactGroups`, `addContact`, `isSaving`, `saveError` |

### Обработка ошибок

| Ситуация | Исключение | Что видит пользователь |
|---|---|---|
| нет сети / соединение оборвалось | `NetworkFailure` | «Нет соединения с интернетом» |
| истёк timeout | `TimeoutFailure` | «Сервер не ответил вовремя» |
| ответ 5xx | `ServerFailure` | «Сервер временно недоступен» |
| ответ 4xx | `RequestFailure` | сообщение сервера или «Запрос отклонён сервером» |
| некорректный JSON/структура | `ParseFailure` | «Сервер вернул неожиданный ответ» |

При сохранении Cubit не заменяет список ошибкой: он оставляет
`ContactGroupsLoaded`, выставляет `isSaving: false` и заполняет `saveError`.
`ContactsScreen` показывает диалог, а данные остаются на экране.

### Ограничения dummyjson

- `POST /users/add` не сохраняет контакт на сервере: ответ приходит с `id: 209`,
  но после перезапуска/повторной загрузки его там нет;
- групп «Друзья» и «Работа» в API нет — они остаются локальными;
- при каждом добавлении dummyjson возвращает один и тот же `id`, поэтому
  уникальность id в учебном приложении не гарантируется.

### Как проверить ошибки

- сеть: отключи интернет и нажми «Повторить»;
- сервер/timeout: подмени `ApiClient`/`MockClient` в тестах;
- сохранение: в тестах используй `FakeContactsRepository` с
  `shouldFailCreate: () => true`.

### Скриншоты этапа 5

| Загрузка | Данные с API |
|---|---|
| ![Загрузка](docs/screenshots/Screenshot_8.png) | ![Данные](docs/screenshots/Screenshot_9.png) |

| Контакты из API | Ошибка загрузки |
|---|---|
| ![Контакты](docs/screenshots/Screenshot_10.png) | ![Ошибка](docs/screenshots/Screenshot_11.png) |

| Успешное сохранение | Ошибка сохранения |
|---|---|
| ![Сохранение](docs/screenshots/Screenshot_12.png) | ![Ошибка сохранения](docs/screenshots/Screenshot_13.png) |

## Авторизация и Local Storage (этап 6)

Приложение требует входа, хранит токены в защищённом хранилище, а профиль
и контакты — в локальном кэше. Если сеть пропала после успешного входа,
сессия и контакты восстанавливаются из кэша.

### Демо-доступ

```text
Логин:  emilys
Пароль: emilyspass
```

### Поток авторизации

```
POST /auth/login ──► токены в Secure Storage + профиль в кэш
                         │
GET /auth/me (Bearer) ◄──┴── проверка при запуске
      ├─ 200 ──► AuthAuthenticated ──► Списки
      ├─ 401 ──► очистка сессии ──► Вход
      └─ нет сети / timeout / 5xx ──► кэшированный профиль ──► Списки
```

| Состояние `AuthCubit` | Что видит пользователь |
|---|---|
| `AuthChecking` | индикатор проверки сессии |
| `AuthUnauthenticated(message)` | экран входа, при необходимости с сообщением об ошибке |
| `AuthLoggingIn` | экран входа с индикатором в кнопке «Войти» |
| `AuthAuthenticated(user)` | экран «Списки» и кнопка «Выйти» |

### Endpoint'ы

| Метод | URL | Назначение | Успешный ответ |
|---|---|---|---|
| `POST` | `/auth/login` | вход по `username` и `password` | `200`, профиль + `accessToken`, `refreshToken` |
| `GET` | `/auth/me` | проверка сессии по `Authorization: Bearer <token>` | `200`, профиль пользователя |
| `POST` | `/auth/logout` | уведомить сервер о выходе | `200` |

### Что и где хранится

| Данные | Хранилище | Ключ | Очищается при выходе |
|---|---|---|---|
| `accessToken`, `refreshToken` | `flutter_secure_storage` (`SecureTokenStorage`) | `access_token`, `refresh_token` | да |
| Профиль `AuthUser` (без токенов) | `SharedPreferencesAsync` (`SharedPreferencesAuthUserCache`) | `auth_user_cache_v1` | да |
| Список контактов | `SharedPreferencesAsync` (`SharedPreferencesContactsCache`) | `contacts_cache_v1` | да |

Пароль нигде не сохраняется. Токены не попадают в обычный кэш
`SharedPreferences`. `refreshToken` сохраняется на будущее, но автообновление
токена в рамках этапа не реализовано: при `401` сессия очищается и
приложение возвращает на экран входа.

### Офлайн-режим

- `AuthRepository.restoreSession()` читает `accessToken`, вызывает
  `/auth/me`; при `NetworkFailure`, `TimeoutFailure` или `ServerFailure`
  возвращает профиль из кэша. `ParseFailure` и прочие ошибки не маскируются
  кэшем, а `401` очищает токены, профиль и контакты.
- `CachedContactsRepository` оборачивает `ContactsApiRepository`: при
  успешной загрузке сохраняет контакты, при сетевых ошибках отдаёт
  закэшированный список, а `401` и ошибки парсинга пробрасывает наружу.
- После успешного `POST /users/add` новый контакт добавляется в кэш, если
  кэш уже существует.
- Выход («Выйти» → подтверждение) сначала очищает токены, профиль и
  контакты локально, затем в фоне отправляет `POST /auth/logout`; ошибка
  сервера локальный выход не отменяет.
- Битый JSON в кэше очищается, приложение ведёт себя так, как будто кэша
  нет.

### Ограничения dummyjson

- `POST /auth/logout` не отзывает токен на сервере: dummyjson не хранит
  серверные сессии, поэтому выход выполняется локальной очисткой;
- `POST /users/add` не сохраняет контакт на сервере, поэтому после
  перезагрузки списка с сервера добавленный контакт исчезнет и из кэша;
- `GET /users` с `select` возвращает только нужные поля контакта и работает
  заметно быстрее полного ответа `/users`.

### Скриншоты этапа 6

| Экран входа | Ошибка входа |
|---|---|
| ![Вход](docs/screenshots/Screenshot_14.png) | ![Ошибка входа](docs/screenshots/Screenshot_15.png) |

| Списки после входа | Подтверждение выхода |
|---|---|
| ![Списки после входа](docs/screenshots/Screenshot_16.png) | ![Подтверждение выхода](docs/screenshots/Screenshot_17.png) |

| Офлайн-запуск: кэш контактов | Офлайн-запуск: список контактов |
|---|---|
| ![Офлайн-кэш](docs/screenshots/Screenshot_18.png) | ![Офлайн-контакты](docs/screenshots/Screenshot_19.png) |

## Структура

```
lib/
  main.dart
  data/       модели, репозитории, состояния, cubit и кэши
  data/api/   HTTP-клиент и типы ошибок
  data/auth/  AuthApi, AuthRepository, AuthUser и TokenStorage
  screens/    экраны
  widgets/    строки списков
  utils/      валидаторы
test/         unit-, widget- и API-тесты
```

## Запуск

```bash
flutter pub get
flutter run
```

## Тесты

```bash
flutter test
```

- `validators_test.dart`: все ветки валидаторов;
- `api_client_test.dart`: GET/POST, query, заголовки, 4xx/5xx, timeout,
  ошибка транспорта, битый JSON и пустое тело (`MockClient`);
- `contacts_api_repository_test.dart`: `/users?limit=0&select=...`, разбор
  `users`, POST `/users/add` без `id`, ошибки структуры ответа;
- `contact_groups_cubit_test.dart`: последовательности состояний при загрузке,
  ошибке сервера, повторе, закрытии cubit, успешном и неуспешном
  `addContact`, `nextContactId` (`bloc_test`);
- `groups_screen_test.dart`: экран «Списки» в состояниях загрузки, ошибки
  и данных, кнопка «Повторить»;
- `contact_form_test.dart`: ошибки валидации, сохранение и отмена формы;
- `app_flow_test.dart`: сквозной сценарий добавления контакта в группу;
- `auth_repository_test.dart`: вход, сохранение токенов и профиля, `/auth/me`,
  `401`, офлайн-кэш, `ParseFailure` без маскировки, logout и очистка кэшей
  (`MockClient`, fake-хранилища);
- `auth_cubit_test.dart`: состояния `AuthCubit` при проверке сессии, входе,
  ошибке и выходе (`bloc_test`);
- `auth_flow_test.dart`: экран входа, успешный вход, ошибка, подтверждение и
  отмена выхода;
- `cached_contacts_repository_test.dart`: запись в кэш, fallback при сетевых
  ошибках, проброс `401`/`ParseFailure`, обновление кэша после создания
  контакта;
- `local_caches_test.dart`: сериализация, очистка и битые данные в
  `SharedPreferencesAsync`-кэшах профиля и контактов.
