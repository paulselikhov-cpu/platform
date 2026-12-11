# Статус проекта BabichChat

> Полные таблицы статусов — в [`scenarios/index.md`](../scenarios/index.md).
> Здесь только сводка. Актуализируется после каждой сессии с прогрессом.

### Реализованные сценарии
- №1 Первый вход в дефолтный район ✅
- №1.1 Создание персонажа ✅
- №2 Выборы мэра ✅ (backend + frontend, event-driven)
- Гражданские заявки мэрии 🟡

В Expo-клиенте добавлены горизонтальные переходы между вкладками и при возврате по стеку.
Локальный Android Preview можно устанавливать рядом с dev-сборкой.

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

### Безопасность и границы слоёв

| Задача | Статус |
|--------|--------|
| IDOR: `characterId`/`userId` из query-параметров проверяются на владельца (`ChatUserService.assertCharacterOwnedBy` / `assertAccountIsSelfOrAdmin`), закрытие выборов — только ADMIN | ✅ Реализовано |
| Изоляция данных районов: доступ к локациям, комнатам, сообщениям, unread и presence проверяет район персонажа; STOMP-шаблоны подписок запрещены | ✅ Реализовано; точечные тесты добавлены, не запускались |
| Границы слоёв chat: устранён цикл `engines.poll ↔ features.mayorElection` (константа → `PollCheckType`), `ModuleBoundaryTest` без исключающих фильтров + тесты на исходниках | ✅ Реализовано (см. `architecture/modules/module-boundaries.md`) |
| JWT-секрет и логирование: `jwt.secret` из `${JWT_SECRET}`, в лог не попадает кусок токена | ✅ Реализовано |

