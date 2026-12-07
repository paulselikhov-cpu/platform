# Статус проекта BabichChat

> Полные таблицы статусов — в [`scenarios/index.md`](../scenarios/index.md).
> Здесь только сводка. Актуализируется после каждой сессии с прогрессом.

### Реализованные сценарии
- №1 Первый вход в дефолтный район ✅
- №1.1 Создание персонажа ✅
- №2 Выборы мэра ✅ (backend + frontend, event-driven)
- №3.2 Меню работ — черновик, не реализован
- №4 Продуктовый магазин 🟡 Реализованы каталог, покупки, использование еды и админская таблица транзакций; URL вкладок комнаты и общая корзина ещё не реализованы

### Технические задачи (масштабирование — см. architecture/realtime/scale-targets-and-redis.md)

| Задача | Статус |
|--------|--------|
| Реформа модели локаций (LocationUser, без авто-членства; civicRole для системных локаций) | ✅ Реализовано (см. architecture/world/districts-and-public-locations.md) |
| Упрощение игровых ролей: MAYOR/CITIZEN/BUSINESSMAN; системные полномочия определяются civicRole | ✅ Реализовано |
| Карточка локации с XP/уровнем и админское управление XP всех локаций района | ✅ Реализовано |
| Общая сущность кошелька для игровых персонажей и локаций | ✅ Реализовано |
| Отображение и администрирование баланса локации в карточке и таблице района | ✅ Реализовано |
| Replay доменных событий из `event_publication` (JSON-десериализация Jackson) | ✅ Исправлено (см. architecture/event/domain-event-module-layers.md §6) |
| R2: STOMP Broker Relay (RabbitMQ/Artemis) вместо SimpleBroker | ❌ Не начат |
| R3: Presence/online-счётчики/unread → Redis | ❌ Не начат |
| R4: прод-конфиг (show-sql, ddl-auto → миграции, пул HikariCP, индексы) | ❌ Не начат |
| Мобильная раскладка чата (`ChatShell`/`ChatMobile`, вкладки, пузыри, жесты) | ✅ Реализовано, включая общий интерактивный свайп панелей non-ghost вкладок и отдельную карточку настроек района из шапки вкладки персонажа (см. architecture/ui/mobile-shell.md) |

### Безопасность и границы слоёв

| Задача | Статус |
|--------|--------|
| IDOR: `characterId`/`userId` из query-параметров проверяются на владельца (`ChatUserService.assertCharacterOwnedBy` / `assertAccountIsSelfOrAdmin`), закрытие выборов — только ADMIN | ✅ Реализовано |
| Границы слоёв chat: устранён цикл `engines.poll ↔ features.mayorElection` (константа → `PollCheckType`), `ModuleBoundaryTest` без исключающих фильтров + тесты на исходниках | ✅ Реализовано (см. `architecture/modules/module-boundaries.md`) |
| JWT-секрет и логирование: `jwt.secret` из `${JWT_SECRET}`, в лог не попадает кусок токена | ✅ Реализовано |

### Мобильная сборка

| Задача | Статус |
|--------|--------|
| Android debug-прототип на Capacitor для проверки по локальной Wi-Fi сети | ✅ Проект и debug APK собраны; инструкция — [`capacitor.md`](../capacitor.md) |
