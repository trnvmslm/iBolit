# iBolit: гайд для iOS-разработчика

Здесь всё, что нужно, чтобы запустить сервер у себя и подключить к нему приложение. Деплоя у проекта нет, сервер работает локально.

Примеры ответов сняты с работающего сервера 27 декабря 2026 года, длинные места сокращены до `…`. Все данные в проекте вымышленные.

**Содержание**

1. [Быстрый старт](#1-быстрый-старт)
2. [Аккаунты и пароли](#2-аккаунты-и-пароли)
3. [Gemini: нужен ли ключ](#3-gemini-нужен-ли-ключ)
4. [Подключение приложения](#4-подключение-приложения)
5. [Что сейчас не сходится с сервером](#5-что-сейчас-не-сходится-с-сервером)
6. [Общие правила API](#6-общие-правила-api)
7. [Вход и регистрация](#7-вход-и-регистрация)
8. [AI-помощник](#8-ai-помощник)
9. [Врачи и запись](#9-врачи-и-запись)
10. [Консультации](#10-консультации)
11. [Видеозвонок](#11-видеозвонок)
12. [Медкарта](#12-медкарта)
13. [Главная и кнопка 103](#13-главная-и-кнопка-103)
14. [Чат с врачом](#14-чат-с-врачом)
15. [Что не делать](#15-что-не-делать)
16. [Порядок работы и чек-лист](#16-порядок-работы-и-чек-лист)
17. [Если что-то не работает](#17-если-что-то-не-работает)

---

## 1. Быстрый старт

Нужен Mac с Xcode и [Docker Desktop](https://www.docker.com/products/docker-desktop/). Python и PostgreSQL ставить не надо, они внутри Docker.

```bash
cd backend
cp .env.example .env
docker compose up -d --build
docker compose exec web python manage.py migrate
docker compose exec web python manage.py seed_demo
```

Проверка: открой http://localhost:8000/api/docs. Если видишь Swagger, сервер работает.

| Что | Адрес |
|---|---|
| API | `http://localhost:8000/api/v1/` |
| Swagger | http://localhost:8000/api/docs (без слэша в конце) |
| Страница врача для звонков | http://localhost:8000/doctor/ |
| Тестовая страница пациента | http://localhost:8000/patient/ |
| Записи клиники | http://localhost:8000/clinic/ |
| Админка с базой | http://localhost:8000/admin/ |

**Полезные команды** (из папки `backend`)

| Задача | Команда |
|---|---|
| Остановить | `docker compose down` |
| Запустить снова | `docker compose up -d` |
| Применить изменения в `.env` | `docker compose up -d` |
| Обновить после `git pull` | `docker compose up -d --build`, затем `migrate` и `seed_demo` |
| Посмотреть логи | `docker compose logs -f web` |

`seed_demo` создаёт врачей, пациентов, медкарту и подтверждённую видеоконсультацию на ближайшие 16:30 по Алматы. Когда она пройдёт, запусти команду ещё раз, и появится новая.

**Swagger.** Там перечислены все методы и поля запросов. Поля ответов у большинства методов не расписаны: смотри их в этом гайде или нажми **Try it out** → **Execute**. Для закрытых методов сначала вызови `POST /api/v1/auth/login`, скопируй `access` и вставь его в **Authorize**.

**Postman.** Импортируй `backend/postman/iBolit.postman_collection.json`. В коллекции 21 запрос: запись, ошибки и AI.

---

## 2. Аккаунты и пароли

Аккаунты создаёт `seed_demo`. Они работают только на локальном сервере.

| Кто | Телефон (логин) | Пароль | Для чего |
|---|---|---|---|
| Пациент Ilkhan Karimov | `+77012345678` | `Demo-Ibolit-2026!` | Основной: есть медкарта, запись и чат |
| Пациент Aigerim Kassymova | `+77019990001` | `Demo-Ibolit-2026!` | Второй пациент, например для проверки занятого времени |
| Невролог Amina Sadykova | `+77010000001` | `Demo-Doctor-2026!` | Видеозвонок и чат с основным пациентом |
| Терапевт Timur Bekov | `+77010000002` | `Demo-Doctor-2026!` | |
| Кардиолог Dina Karimova | `+77010000003` | `Demo-Doctor-2026!` | |
| Офтальмолог Saule Abenova | `+77010000004` | `Demo-Doctor-2026!` | |
| Невролог Arman Ospanov | `+77010000005` | `Demo-Doctor-2026!` | Не проверен клиникой, поэтому в списке врачей его нет |
| Стоматолог Aliya Nurlanova | `+77010000006` | `Demo-Doctor-2026!` | |
| Травматолог Daniyar Akhmetov | `+77010000007` | `Demo-Doctor-2026!` | |
| Администратор | `admin` | `admin` | `/clinic/` и `/admin/` |

В приложение входят только пациенты. Врач работает в браузере на странице `/doctor/`.

---

## 3. Gemini: нужен ли ключ

**Для работы приложения ключ не нужен.** Приложение обращается только к нашему серверу, а сервер уже сам к Gemini. В код приложения ключ не добавляй.

| | Без ключа | С ключом |
|---|---|---|
| Кто отвечает | Правила по ключевым словам | Модель Gemini |
| Подбирает врача | Да | Да |
| Объясняет своими словами и разбирает анализы | Нет | Да |
| Опасные симптомы → 103 | Да | Да |
| Формат ответа | Одинаковый | Одинаковый |

Для вёрстки и проверки экрана ключа не требуется. Если хочешь видеть ответы Gemini:

1. Создай свой бесплатный ключ в [Google AI Studio](https://aistudio.google.com/apikey).
2. Впиши его в `backend/.env`:
   ```
   AI_PROVIDER=gemini
   AI_API_KEY=твой_ключ
   AI_MODEL=gemini-3.5-flash-lite
   ```
3. Выполни `docker compose up -d`.
4. Отправь жалобу. В ответе поле `provider_mode` покажет, кто ответил: `gemini`, `mock` (правила по словам) или `rules` (опасный симптом).

- `.env` не попадает в git. Не отправляй ключ в чат и не коммить его.
- Бесплатный Gemini иногда перегружен. Если он не ответил за 4,5 секунды, сервер сам отвечает правилами, приложению ничего делать не надо.
- Текст жалобы уходит в Google, поэтому пиши только вымышленные жалобы.

---

## 4. Подключение приложения

### Выключить демо-режим

Сейчас приложение не обращается к серверу. В `App/AppContainer.swift` стоит:

```swift
static let useMockAPI = true
```

Поменяй на `false`. Ключ `USE_MOCK_API` в `Info.plist` ни на что не влияет: код его не читает.

После этого выйди из аккаунта или удали приложение с симулятора. Иначе в Keychain останется токен от демо-режима.

### Симулятор

Адрес по умолчанию `http://localhost:8000` уже подходит: в симуляторе это твой Mac.

### Настоящий iPhone

На телефоне `localhost` означает сам телефон, поэтому нужен адрес компьютера с сервером.

1. Подключи iPhone и компьютер к одной Wi-Fi сети.
2. Узнай IP компьютера: на Mac `ipconfig getifaddr en0`, на Windows `ipconfig`. Например, `192.168.1.20`.
3. Добавь его в `backend/.env` и выполни `docker compose up -d`:
   ```
   ALLOWED_HOSTS=localhost,127.0.0.1,web,0.0.0.0,192.168.1.20
   ```
4. Открой в Safari на телефоне `http://192.168.1.20:8000/api/docs`. Если страница не открылась, проверь сеть и брандмауэр.
5. Укажи адрес в `Info.plist`, приложение читает его оттуда.

### Info.plist

```xml
<key>API_BASE_URL</key>
<string>http://192.168.1.20:8000</string>
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsLocalNetworking</key>
    <true/>
</dict>
<key>NSCameraUsageDescription</key>
<string>Камера нужна для видеозвонка с врачом</string>
<key>NSMicrophoneUsageDescription</key>
<string>Микрофон нужен для видеозвонка с врачом</string>
<key>NSLocalNetworkUsageDescription</key>
<string>Приложение подключается к серверу в вашей сети</string>
```

Для симулятора `API_BASE_URL` не нужен. Если iOS всё равно блокирует `http`, на время демо замени `NSAllowsLocalNetworking` на `NSAllowsArbitraryLoads`.

---

## 5. Что сейчас не сходится с сервером

Список составлен по коду приложения из репозитория (последний коммит в `app/` от 6 ноября 2026) и ответам сервера. Приложение при этом не запускалось. **Если у тебя есть незапушенный код, часть пунктов могла устареть.**

`MockAPIClient` возвращает не те поля, что сервер. Поэтому в демо-режиме всё выглядит правильно, а с сервером ломается.

| Экран, файл | Что произойдёт | Что исправить |
|---|---|---|
| Регистрация, `Endpoint.swift` | 422: сервер не знает `accepted_documents`, `device_id`, `device_name` | Отправлять только `phone`, `password`, `full_name`, `accepted_terms: true` |
| AI-чат, `AIChatModels.swift` | Вместо ответа помощника показывается повтор сообщения пациента: в ответе есть и `message`, и `answer`, а код берёт `message` | Брать `answer` |
| AI → врачи, `AIChatModels.swift` | Список врачей пустой: передаётся название `Neurologist`, а нужен код `neurologist` | Хранить `slug` для запроса и `name` для показа |
| Список врачей, `DoctorsFeature.swift` | Вместо имени врача показывается специальность: код ищет `full_name` или `name`, а имя лежит в `display_name` | Читать `display_name` |
| Консультации, `ConsultationsFeature.swift` | Все карточки называются «Consultation», а время показано как `2026-12-28T11:30:00Z` | Брать `service`, `doctor.display_name`, `when.short` |
| Медкарта, `MedCardFeature.swift` | Нет лекарств и документов, аллергии и прививки без текста | См. [раздел 12](#12-медкарта) |
| Услуги, `ServicesModels.swift` | Нет цены и описания | Брать `price.display` и `tagline` |
| Главная, `HomeModels.swift`, `HomeService.swift` | Нет напоминаний и статьи: `reminders` в ответе нет, статьи лежат в `picked_articles.data` | Читать `sections.<имя>.data`; напоминания и статьи в план не входят |
| Консультация, запись, видеозвонок | Стоит заглушка `ComingSoonView` | Сделать экраны |

В проекте есть и старый сетевой слой: `Network Layer/NetworkService.swift` и `Token Storage/TokenStorage.swift`. Он ходит на `/api`, а не на `/api/v1`. Используй `Core/Network/APIClient.swift`.

**Совет:** `JSONValue.find` ищет ключ на всех уровнях ответа и легко находит чужое поле, как с именем врача. Надёжнее описать `Decodable`-модели и использовать `APIClient.send(_:as:)`. Он уже переводит `snake_case` в `camelCase`. Сейчас `send` есть только у `APIClient`, поэтому добавь его и в `APIClientProtocol`.

---

## 6. Общие правила API

- Все пути ниже идут после `http://localhost:8000/api/v1/`. Слэша в конце нет.
- Почти везде нужен заголовок `Authorization: Bearer <access>`.
- Тело запроса — JSON. **Лишнее поле в запросе даёт 422.**
- Списки приходят как `{"items": […], "next_cursor": null}`. Следующая страница: `?cursor=<next_cursor>&limit=20`.
- Время приходит в UTC: `2026-12-28T11:30:00Z`. Рядом есть готовый текст по времени Алматы (`when`, `label`), показывай его.
- Цена: `{"amount_minor": 1200000, "currency": "KZT", "display": "12,000 ₸"}`. Показывай `display`.
- Язык названий и ошибок задаёт заголовок `Accept-Language: ru`, `kk` или `en`. Приложение его уже отправляет.

### Ошибки

```json
{
  "type": "https://docs.ibolit.kz/problems/validation_error",
  "title": "Some fields are invalid.",
  "status": 422,
  "code": "validation_error",
  "errors": [
    {"field": "password", "message": "This password is too short. It must contain at least 8 characters.", "code": "weak_password"}
  ]
}
```

В коде проверяй `code`, пользователю показывай `title`. Модель `Problem` в приложении для этого подходит.

| Статус | `code` | Что делать |
|---|---|---|
| 401 | `authentication_failed` | Неверный пароль или истёк токен |
| 402 | `payment_declined` | Показать «Оплата не прошла», дать повторить |
| 403 | `permission_denied` | Метод не для этой роли |
| 404 | `not_found` | Нет такой записи или она чужая |
| 409 | `slot_unavailable` | Время заняли, обновить список времени |
| 409 | `patient_overlap` | У пациента уже есть запись на это время |
| 409 | `hold_expired` | Прошло 10 минут, выбрать время заново |
| 409 | `video_window_closed` | Звонок ещё не открыт или уже закрыт |
| 422 | `validation_error` | Показать ошибки полей из `errors` |
| 429 | `rate_limited` | Слишком часто, подождать минуту |

---

## 7. Вход и регистрация

**Регистрация.** СМС-кода нет, аккаунт создаётся сразу.

```
POST auth/signup
{"phone": "+77017770011", "password": "My-Password-2026!", "full_name": "Имя Фамилия", "accepted_terms": true}
```

**Вход.** `device_id` и `device_name` необязательны.

```
POST auth/login
{"phone": "+77012345678", "password": "Demo-Ibolit-2026!", "device_id": "…", "device_name": "iPhone"}
```

Ответ у обоих одинаковый:

```json
{
  "access": "…",
  "refresh": "…",
  "user": {"id": "01a14e7f-…", "role": "patient", "full_name": "Ilkhan Karimov", "first_name": "Ilkhan", "phone": "+7 701 234 56 78", "date_of_birth": "1997-05-12", "age": 29, "language": "en", "timezone": "Asia/Almaty"}
}
```

**Токены**

- `access` живёт 15 минут, `refresh` 30 дней.
- При 401 вызови `POST auth/token/refresh {"refresh": "…"}`. Придёт новая пара `access` и `refresh`.
- **Сохраняй оба токена:** старый `refresh` после обновления перестаёт работать. В `APIClient` это уже сделано.

**Выход:** `POST auth/logout` без тела, ответ 204. **Профиль:** `GET me`.

---

## 8. AI-помощник

1. `POST ai/conversations` без тела → `id` и `greeting`. Приветствие покажи первым сообщением.
2. `POST ai/conversations/{id}/messages` с телом `{"text": "Болит голова второй день"}`.
3. Открыть старый разговор: `GET ai/conversations/{id}` → `messages`.

Ответ на сообщение. Поле `message` повторяет текст пациента, **ответ помощника лежит в `answer`**:

```json
{
  "message": {"id": "…", "role": "user", "text": "Болит голова второй день", "result": null, "time_label": "23:53"},
  "answer": {
    "id": "…",
    "role": "assistant",
    "text": "Головная боль может быть связана с переутомлением…",
    "result": {
      "headline": "A neurologist may help",
      "recommended_specialty": {"slug": "neurologist", "name": "Neurologist", "blurb": "Headaches, dizziness, nerve health"},
      "suggested_doctors": [{"id": "…", "display_name": "Dr. Amina Sadykova", "rating": 4.9}],
      "urgency": "routine",
      "red_flag_warning": "Sudden severe headache, weakness or fainting? Call Emergency 103 now.",
      "suggested_actions": [{"type": "book_consultation", "label": "Book consultation"}],
      "disclaimer": "AI provides preliminary guidance and does not replace a medical professional.",
      "provider_mode": "gemini"
    }
  }
}
```

**Три случая для экрана**

| Случай | Как узнать | Что показать |
|---|---|---|
| Совет врача | `recommended_specialty` не `null` | Текст, карточку специалиста, врачей из `suggested_doctors`, кнопку записи |
| Непонятный или немедицинский текст | `recommended_specialty` = `null`, `urgency` = `routine` | Только текст: помощник просит описать симптомы |
| Опасный симптом | `urgency` = `emergency` | Текст из `answer.text` и кнопку звонка 103. Врачей и записи нет |

При опасном симптоме приходит:

```json
{
  "urgency": "emergency",
  "recommended_specialty": null,
  "suggested_doctors": [],
  "red_flag_warning": "Срочные симптомы? Не ждите ИИ. Звоните 103.",
  "red_flags": [{"id": "chest_pain", "label": "Chest pain or pressure"}],
  "suggested_actions": [{"type": "call_emergency", "label": "Позвонить 103", "number": "103"}],
  "provider_mode": "rules"
}
```

- `red_flag_warning` приходит всегда, поэтому срочность проверяй только по `urgency`.
- Кнопка «Показать врачей» вызывает `GET doctors?specialty=<slug>`.
- Помощник отвечает на языке сообщения: русском, казахском или английском.
- Ответ может идти до 5 секунд, покажи индикатор.
- Лимит: 20 сообщений в минуту, дальше 429. Пустой текст даёт 422.

**Чем проверить:** «Болит голова второй день» → невролог, «Болит зуб» → стоматолог, `asdf qwer` → просьба описать симптомы, «Сильная боль в груди» → 103.

---

## 9. Врачи и запись

**Список врачей:** `GET doctors?specialty=neurologist`

Коды специальностей: `neurologist`, `therapist`, `cardiologist`, `ophthalmologist`, `dentist`, `traumatologist`. Список с названиями: `GET specialties`.

Главное в карточке:

```json
{
  "id": "01a14e7f-b651-…",
  "display_name": "Dr. Amina Sadykova",
  "specialty": {"slug": "neurologist", "name": "Neurologist"},
  "rating": 4.9,
  "rating_display": "★ 4.9 · 12 years of experience",
  "languages": {"codes": ["en", "kk", "ru"], "display": "English · Kazakh · Russian"},
  "from_price": {"display": "12,000 ₸"},
  "next_available": {"starts_at": "2026-12-28T04:00:00Z", "label": "Tomorrow · 09:00", "offering_id": "01a14e7f-b666-…", "mode": "video"},
  "review_count": 128
}
```

**Страница врача:** `GET doctors/{id}`. Дополнительно приходят `bio`, `education`, `clinic`, `stats`, `top_review` и `offerings` — варианты приёма с ценой:

```json
{"id": "01a14e7f-b673-…", "mode": "in_clinic", "label": "In-clinic visit", "price": {"display": "15,000 ₸"}, "duration_minutes": 30}
```

`id` из `offerings` — это `offering_id` для записи. Для видеозвонка бери вариант с `mode: "video"`.

### Запись по шагам

**1. Дни:** `GET providers/{id врача}/availability/days?offering={offering_id}`

```json
{"month_label": "December 2026", "days": [{"date": "2026-12-28", "weekday": "Mon", "day": 28, "has_availability": true, "available_count": 21}]}
```

**2. Время:** `GET providers/{id врача}/availability/slots?date=2026-12-28&offering={offering_id}`

```json
{"day_parts": [{"key": "morning", "label": "Morning", "slots": [{"starts_at": "2026-12-28T04:00:00Z", "ends_at": "2026-12-28T04:30:00Z", "label": "09:00"}]}]}
```

**3. Занять время на 10 минут:** `POST bookings/hold`

```
{"offering_id": "…", "starts_at": "2026-12-28T04:00:00Z"}
```

Ответ 201 со статусом `held`. Для экрана подтверждения есть `doctor`, `when`, `total`, `hold_expires_at` и `cancellation.policy`. Если время уже заняли, придёт 409 `slot_unavailable`: обнови список времени.

**4. Подтвердить и «оплатить»:** `POST bookings/{id}/confirm` с заголовком `Idempotency-Key: <новый UUID>`

```
{"payment_token": "demo"}
```

Ответ: статус `confirmed` и `consultation_id`. Оплата ненастоящая, карта не нужна. Подходит любой токен, а `tok_declined` даёт отказ 402. При повторе того же запроса после обрыва сети отправляй тот же `Idempotency-Key`, тогда второй оплаты не будет.

**5. Посмотреть запись:** `GET bookings/{id}`.

На сервере есть отмена (`POST bookings/{id}/cancel`, `reason`: `schedule_conflict`, `feeling_better`, `booked_by_mistake` или `other`) и перенос. На экранах мы их не планируем.

---

## 10. Консультации

`GET consultations?tab=upcoming` и `GET consultations?tab=past`. Одна консультация: `GET consultations/{id}`.

```json
{
  "id": "01a2b8c9-0bb5-…",
  "status": "scheduled",
  "booking_status": "confirmed",
  "service": "Neurology consultation",
  "doctor": {"id": "…", "display_name": "Dr. Amina Sadykova", "specialty": "Neurologist"},
  "mode": "video",
  "subtitle": "Neurologist · Video consultation",
  "starts_at": "2026-12-28T11:30:00Z",
  "when": {"date": "28 December 2026", "time_range": "16:30–17:00", "short": "Mon, 28 Dec · 16:30–17:00", "relative": "Tomorrow · 16:30"},
  "join": {"available": false, "opens_at": "2026-12-28T11:25:00Z", "closes_at": "2026-12-28T12:15:00Z", "hint": "Join 5 minutes early to check your camera and microphone."},
  "thread_id": "01a2b8c9-0bc2-…"
}
```

- Кнопка «Войти в звонок» активна, когда `join.available` = `true`. До этого показывай `join.hint`.
- Пустой список — это нормальный ответ с `items: []`.

---

## 11. Видеозвонок

Звонок свой, на WebRTC. ZEGO и других сервисов нет, токены не нужны. Сервер только передаёт служебные сообщения, видео и звук идут напрямую между устройствами.

**Врач всегда предлагает соединение (`offer`), приложение всегда отвечает (`answer`).** Рабочий пример обеих сторон: `backend/src/ibolit/core/templates/staff/calls.html`, функции `sendOffer`, `sendAnswer` и обработка сигналов.

Для iOS нужна библиотека WebRTC, например пакет [stasel/WebRTC](https://github.com/stasel/WebRTC) через Swift Package Manager. Мы её с этим сервером ещё не проверяли.

### Шаги

1. Запроси доступ к камере и микрофону, создай локальные аудио и видео.
2. `POST consultations/{id}/video/join` без тела → `{"role": "…", "last_signal_id": …, "session_status": "…"}`. Слишком рано или поздно — 409 `video_window_closed`, в ответе есть `opens_at` и `closes_at`.
3. Каждую секунду вызывай `GET consultations/{id}/video/signals?after_id=<id>`. Начни с `last_signal_id`, потом бери `id` последнего полученного сигнала.
   ```json
   {"items": [{"id": 0, "type": "offer", "mine": false, "call_id": "…", "sdp": "…"}]}
   ```
   Если нового нет, придёт `{"items": []}`.
4. Обрабатывай сигналы по порядку:

| `type` | `mine` | Что делает приложение |
|---|---|---|
| `offer` | `false` | Закрыть старое соединение, создать новое и ответить (см. ниже) |
| `leave` | `false` | Врач завершил звонок: всё закрыть |
| `ready` | `true` | Этот же пациент вошёл с другого устройства: закрыть звонок здесь |
| остальное | | Пропустить |

5. Завершить: закрыть соединение и вызвать `POST consultations/{id}/video/end`. Вернуться в звонок можно снова с шага 2.

### Как ответить на offer

1. Создай новый `RTCPeerConnection` без ICE-серверов и добавь локальные аудио и видео.
2. Установи полученный `sdp` как remote description с типом `offer`.
3. Создай answer и установи его как local description.
4. **Дождись, пока `iceGatheringState` станет `complete`.** Отдельных сообщений для ICE-кандидатов нет, они должны быть внутри `sdp`.
5. Отправь `sdp` из **текущего** `localDescription`, а не тот, что вернул `createAnswer`:
   ```
   POST consultations/{id}/video/signals
   {"type": "answer", "call_id": "<тот же, что в offer>", "sdp": "…"}
   ```

Новый `offer` может прийти и во время разговора: врач обновил страницу или связь прервалась. Обрабатывай его так же.

### Как проверить

1. По умолчанию войти можно за 5 минут до приёма и до 15 минут после его конца. Чтобы не ждать, поставь в `backend/.env` запас в двое суток и выполни `docker compose up -d`:
   ```
   VIDEO_JOIN_EARLY_MINUTES=2880
   ```
2. На компьютере с сервером открой http://localhost:8000/doctor/, войди как `+77010000001` и зайди в консультацию.
3. В приложении войди как `+77012345678` и зайди в ту же консультацию.

- Сначала убедись, что звонок работает без приложения: открой `/doctor/` и `/patient/` в двух разных браузерах.
- Врач должен сидеть за компьютером, где запущен сервер: по IP-адресу браузер не даёт странице камеру.
- Проверяй на настоящем iPhone: в симуляторе камеры нет.
- iPhone и компьютер должны быть в одной Wi-Fi сети. Гостевые и университетские сети иногда не пропускают связь между устройствами, тогда поможет раздача интернета с телефона.

Что уже проверено: звонок между двумя браузерами на одном компьютере с имитацией камеры, включая обрыв и повторный вход. С iPhone звонок ещё не проверяли.

---

## 12. Медкарта

`GET medcard` возвращает всё сразу. В приложении карту можно только смотреть.

| Раздел | Где в ответе | Что показать |
|---|---|---|
| Пациент | `patient` | `full_name`, `display` |
| Группа крови | `blood_type` | `display` |
| Аллергии | `allergies[]` | `substance`, `severity` |
| Хронические болезни | `chronic_conditions` | `display`, `items[]` |
| Лекарства | **`current_medications[]`** | `title`, `instructions` |
| Диагнозы | `diagnoses[]` | У тестового пациента пусто |
| Анализы | `lab_results[]` | `title`, `lab_name` |
| Прививки | `vaccinations[]` | `display` |
| Документы | `documents` | Это объект `{"count": 3, "display": "…"}`, а не список. Сами файлы: `GET medcard/documents` |

**Прошлые визиты:** `GET medcard/timeline?kind=visits`

```json
{"kind": "visit", "date_label": "30 SEP 2026", "title": "Therapist consultation", "subtitle": "Routine review. Vitamin D3 plan added…", "clinician": "Dr. Timur Bekov"}
```

**Значения анализа:** `GET medcard/lab-results/{id}` → `values`

```json
{"analyte": "Haemoglobin", "value": 148, "unit": "g/L", "ref_low": 130, "ref_high": 170, "flag": "normal"}
```

---

## 13. Главная и кнопка 103

**Главная:** `GET home` → `sections`. У каждой секции есть `status` и `data`. Показывай только те, где `status` = `ok`.

| Секция | Что внутри |
|---|---|
| `greeting` | `first_name`, `text`, `date_label` |
| `emergency` | `number`, `label`, `banner` |
| `next_appointment` | Ближайшая консультация, формат как в [разделе 10](#10-консультации) |
| `recommended_doctors` | Карточки врачей |
| `ai_prompt` | Заголовок и подсказка для AI |

Остальные секции (`care_plan`, `picked_articles`, `recommended_checkups` и другие) в план не входят.

**103:** `GET emergency`, вход не нужен. Тексты приходят на языке из `Accept-Language`:

```json
{"number": "103", "dial_uri": "tel:103", "title": "Нужна скорая помощь?", "call_label": "Позвонить 103", "body": "…", "dialer_note": "…"}
```

Кнопка открывает `dial_uri`. Она должна работать и без сервера, поэтому `tel:103` держи и в приложении. На симуляторе звонок не откроется, проверяй на iPhone. **Сам вызов при проверке не нажимай: это настоящая скорая.**

---

## 14. Чат с врачом

> В плане проекта чата с врачом нет, но на сервере он готов и работает. Сначала договорись с командой, нужен ли этот экран.

1. Список чатов: `GET threads`. Чат консультации также лежит в её поле `thread_id`.
2. Сообщения: `GET threads/{id}/messages`. Приходят **от новых к старым**.
3. Отправить: `POST threads/{id}/messages {"text": "Здравствуйте"}`.
4. Новые сообщения: каждые 3–5 секунд `GET threads/{id}/messages?after_id=<id последнего>`. Приходят **от старых к новым**.

```json
{"id": "…", "author_type": "clinician", "is_mine": false, "kind": "text", "text": "Здравствуйте, вижу ваше сообщение", "time_label": "23:50"}
```

Сторону сообщения определяй по `is_mine`.

**Как проверить одному.** На странице врача чата нет, поэтому отвечай через Swagger:

1. В приложении войди как `+77012345678`, открой чат с Dr. Amina и напиши сообщение.
2. В Swagger войди как врач `+77010000001`, вставь `access` в **Authorize**.
3. Вызови `POST /api/v1/threads/{id}/messages` с тем же `id` чата.
4. Через несколько секунд ответ должен появиться в приложении.

---

## 15. Что не делать

В Swagger эти методы пока есть, но в проект они не входят:

- аптека: `medicines`, `cart`, `orders`, `prescriptions`;
- анонимные вопросы: `inquiries`;
- статьи: `articles`;
- напоминания и уведомления: `reminders`, `notifications`;
- лаборатории, вакцинация, ветеринария;
- вход через Apple, загрузка файлов, геолокация;
- отмена и перенос записи, отзывы, PDF медкарты, доступ врача к медкарте.

Аптеку, вопросы и статьи с сервера удалим. Лишние кнопки и вкладки на экранах лучше убрать.

---

## 16. Порядок работы и чек-лист

**До начала:** если у тебя есть незапушенный код, запушь его и напиши команде.

- [ ] Сервер запущен, Swagger открывается
- [ ] `useMockAPI = false`, вход тестовым пациентом проходит
- [ ] Регистрация нового пациента проходит, неверный пароль показывает ошибку
- [ ] Через 15 минут приложение само обновляет токен, а не выкидывает на вход
- [ ] AI: совет врача, просьба описать симптомы и 103 показаны по-разному
- [ ] Из AI открывается список нужных врачей
- [ ] Страница врача, дни, время, подтверждение записи
- [ ] Занятое время (409) и отказ оплаты (402) показаны понятно
- [ ] Новая запись видна в списке консультаций
- [ ] Видеозвонок на iPhone: видно и слышно в обе стороны
- [ ] Видеозвонок: врач обновил страницу, связь восстановилась
- [ ] Медкарта показывает все разделы
- [ ] Кнопка 103 есть на главной и в AI-чате
- [ ] Лишние вкладки и кнопки убраны

---

## 17. Если что-то не работает

| Проблема | Решение |
|---|---|
| `docker compose` пишет, что не может подключиться | Запусти Docker Desktop |
| Порт 8000 или 5433 занят | Останови программу, которая его заняла |
| Swagger даёт 404 | Адрес без слэша в конце: `/api/docs` |
| Ошибка сервера 500 после обновления | Выполни `migrate`, посмотри `docker compose logs web` |
| 401 при правильном пароле | Выполни `seed_demo`: аккаунтов ещё нет в базе |
| 401 на всех запросах после демо-режима | Выйди из аккаунта: в Keychain токен от `MockAPIClient` |
| 400 с iPhone | Добавь IP компьютера в `ALLOWED_HOSTS` и выполни `docker compose up -d` |
| С iPhone сервер не открывается | Проверь, что сеть одна и брандмауэр пропускает порт 8000 |
| 422 `Unknown field` | В запросе лишнее поле, его имя указано в `errors` |
| Нет предстоящей консультации | Выполни `seed_demo` ещё раз |
| Звонок даёт `video_window_closed` | Увеличь `VIDEO_JOIN_EARLY_MINUTES` ([раздел 11](#11-видеозвонок)) |
| Звонок подключается, но видео нет | Проверь, что answer отправлен после `iceGatheringState == complete`, а устройства в одной сети |
| AI отвечает шаблонно, `provider_mode` = `mock` | Нет ключа или Gemini перегружен ([раздел 3](#3-gemini-нужен-ли-ключ)) |

Ещё документы: `backend/README.md` (устройство сервера и таблица «экран → методы», на английском) и `ABOUT_PROJECT.md` (о проекте простыми словами).
