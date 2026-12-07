# Система районов и системных локаций

## Обзор
Реализация системы районов (Districts) и системных локаций (Public Locations) согласно концепции babichchat (разделы 0.1 и 8).

**Важно:** Системные локации — это те же `Location` со значением `type = SYSTEM` (`LocationType`). Отдельной сущности `PublicLocation` и флага `isSystem` нет.

## Архитектура

### Основные сущности

#### 1. District (Район)
- **Назначение**: Административная единица, вмещающая жителей и содержащая системные локации
- **Поля**:
  - `id` — уникальный идентификатор
  - `code` — уникальный код района (например, 'CENTRAL')
  - `name` — название района
  - `description` — описание района
- **Связи**:
  - `systemLocations` — **только** системные локации района: `@OneToMany(mappedBy = "district")` + `@SQLRestriction("type = 'SYSTEM'")`.
    `mappedBy` сам по себе лишь связывает коллекцию с FK `locations.district_id` и не фильтрует — без `@SQLRestriction`
    коллекция возвращает все локации района, включая пользовательские, и приватные локации чужих игроков утекали
    в `GET /api/districts` (фронт показывает эту коллекцию как блок «системные локации»).
    Ограничение действует и при `LEFT JOIN FETCH d.systemLocations` в `DistrictRepository`.
  - Обратной связи «все локации района» у `District` нет — не фильтруемая коллекция дублировала предыдущую и не использовалась.
    Полный список локаций района берётся из `LocationRepository` (`findByDistrictIdAndType` для системных, `findByDistrictIdOrderByIdAsc` для всех).

#### 2. Location (Локация) — единая сущность
- **Назначение**: Может быть как пользовательской (созданной из шаблона), так и системной (принадлежит району, создаётся автоматически)
- **Поля**:
  - `id` — уникальный идентификатор
  - `template` — шаблон (только для пользовательских)
  - `owner` — владелец-персонаж (только для пользовательских)
  - `district` — район, к которому относится локация
  - `name` — название локации
  - `description` — описание
  - `type` — `LocationType`: `SYSTEM` для системных локаций, `DEFAULT` или `BUSINESS` для пользовательских
  - `xpLocation` (`xp_location`) — накопленный XP локации, включая системные; уровень вычисляется из XP
  - `inviteCode` — код приглашения (только для пользовательских)
  - `isPublic` — публичная/приватная (только для пользовательских)
  - `rooms` — список комнат локации
  - `members` — список участников (LocationUser, таблица `location_users`)

`LocationLevel` использует те же пороги, что и `PersonLevel`: 0, 200, 600, 1500 и 3500 XP. Уровень не хранится отдельно. В текущей реализации XP редактируется администратором района; автоматическое начисление XP локации не реализовано. При максимальном уровне порог прогресс-бара равен порогу текущего уровня, чтобы полоса оставалась заполненной.

#### 3. LocationUser (Членство в локации)
- **Назначение**: Универсальная таблица-мост `ChatUser` ↔ `Location` для обеих категорий локаций (таблица `location_users`)
- **Поля**:
  - `id` — уникальный идентификатор
  - `location` — локация (системная или пользовательская)
  - `character` — персонаж-участник
  - `role` — локальная роль в пользовательской локации: `OWNER`, `MODERATOR`, `MEMBER`; для системной локации всегда `null`
  - `isRegistered` — «прописан» (true у владельца и назначенного модератора)
  - `joinedAt` — когда вступил в локацию
- **Ограничения**:
  - `UNIQUE (location_id, character_id)` — не более одной записи персонажа в локации
- Для **пользовательских** локаций: запись создаётся при создании локации (`OWNER`)
  или при вступлении по invite-коду (`MEMBER`)
- Для **системных** локаций `LocationUser.role` очищается до `null`; полномочия
  игровых ролей хранятся на персонаже в `ChatUser.civicRole`.

### Типы локаций (LocationType)

Enum `LocationType` (`enums/LocationType.java`, зеркало
`models/location/location-type.enum.ts` на фронте) классифицирует локацию по
владению — тремя значениями:

1. **SYSTEM** — системная локация района (доступна всем жителям без приглашения)
2. **DEFAULT** — пользовательская локация без выделенной роли
3. **BUSINESS** — пользовательская бизнес-локация (заведение), резерв

Конкретный вид системной локации задаётся полем `Location.code`, а не типом —
коды из `SystemLocationCode` (`CITY_HALL`, `LENIN_SQUARE`, `POLICE_STATION`,
`PRISON`, `BANK`, `WAREHOUSE`, `GENERAL_MARKET`, `REAL_ESTATE_MARKET`).
Подробнее — `architecture/chat/location-code-addressing.md`.

`LocationService.createLocation` ставит `DEFAULT` всем новым пользовательским
локациям.

### Гражданские роли и доступ к системным локациям

`ChatUser.civicRole` хранит гражданскую роль персонажа района:

| Значение | Назначение |
|---|---|
| `CITIZEN` | Значение по умолчанию |
| `MAYOR` | Мэр района; определяется выборами или назначается администратором |
| `BUSINESSMAN` | Предприниматель; используется для доступа к функциям системного магазина |

У персонажа одна гражданская роль. Проверки доступа к действиям системных
локаций используют `civicRole`; глобальный `ChatRole` остаётся отдельной
ролью платформы. Для пользовательских локаций права по-прежнему определяются
`LocationUser.role`. Отдельного хранилища и enum системных должностей нет.

## База данных

### Таблицы

#### districts
```sql
CREATE TABLE districts (
    id BIGSERIAL PRIMARY KEY,
    code VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(100) NOT NULL,
    description TEXT
);
```

#### locations (единая таблица)
```sql
CREATE TABLE locations (
    id BIGSERIAL PRIMARY KEY,
    template_id BIGINT REFERENCES location_templates(id),
    owner_id BIGINT REFERENCES chat_users(id),
    district_id BIGINT NOT NULL REFERENCES districts(id),
    name VARCHAR(100) NOT NULL,
    description TEXT,
    code VARCHAR(50) NOT NULL,
    type VARCHAR(30),
    xp_location BIGINT NOT NULL DEFAULT 0,
    gang_id BIGINT,
    invite_code VARCHAR(20) UNIQUE,
    is_public BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP
);
```

#### location_users (членство в локациях, обе категории + должность)
```sql
CREATE TABLE location_users (
    id BIGSERIAL PRIMARY KEY,
    location_id BIGINT NOT NULL REFERENCES locations(id),
    character_id BIGINT NOT NULL REFERENCES chat_users(id),
    role VARCHAR(20),                             -- OWNER / MODERATOR / MEMBER; null для SYSTEM
    is_registered BOOLEAN NOT NULL DEFAULT FALSE,
    joined_at TIMESTAMP,
    UNIQUE (location_id, character_id)
);
```

### Начальные данные

При запуске приложения автоматически создаётся:
- Дефолтный район **"Центральный"** (код: CENTRAL)
- 8 системных локаций с `type = 'SYSTEM'` для этого района
- Базовые комнаты для каждой системной локации

Особенности:
- Площадь Ленина содержит 2 комнаты: "Площадь" и "Тёплые трубы" (для временного ночлега)
- Все остальные системные локации содержат по 1 базовой комнате
- У системных локаций нет локальных ролей участников; доступ к их функциям
  определяется гражданской ролью персонажа.

## Backend API

### Endpoints

#### GET /api/districts
Получить список всех районов.

**Response:**
```json
[
  {
    "id": 1,
    "code": "CENTRAL",
    "name": "Центральный район",
    "description": "Первый район города...",
    "systemLocations": [...]
  }
]
```

#### GET /api/districts/{id}
Получить район по ID со списком его системных локаций.

#### GET /api/districts/{id}/system-locations
Получить только системные локации конкретного района.

#### GET /api/locations/district/{districtId}
Получить все системные и пользовательские локации района для админской таблицы. Доступно только `ADMIN`. В ответе у каждой локации есть `xpLocation`, вычисленный `locationLevel` и `xpThreshold`.

#### PUT /api/locations/district/{districtId}/{locationId}/xp
Установить неотрицательный `xpLocation` локации района. Доступно только `ADMIN`; сервис проверяет принадлежность локации указанному району. `xp_location` уже является полем модели и столбцом таблицы, поэтому отдельная миграция для этого изменения не нужна.

#### GET /api/chat/users/district/{districtId}/mayor
Получить имя и идентификатор мэра района; если мэр не назначен, возвращается `204 No Content`.

## Структура кода

```
com/platform/chat/
├── domain/chatUser/
│   ├── entity/ChatUser.java
│   └── enums/CivicRole.java       # MAYOR / CITIZEN / BUSINESSMAN
├── domain/location/
│   ├── entity/LocationUser.java   # Членство; локальная роль для пользовательских локаций
│   └── enums/                     # LocationType, LocationUserRole
├── domain/district/               # Район и его настройки
├── engines/poll/                  # Универсальное ядро голосований
└── features/mayorElection/        # Выборы мэра
```

## Примечания

- Районы создаются только администраторами платформы
- Системные локации нельзя удалить или изменить пользователям
- Каждый район имеет фиксированный набор из 8 типов локаций
- Приватные локации (жильё) также относятся к району через поле `district_id`
- Гражданская роль принадлежит `ChatUser`, а не `LocationUser`; в пределах района
  может быть назначен не более чем один мэр.
- В `location_users` поле `role` nullable, потому что entity принудительно
  обнуляет его при сохранении членства в системной локации.