# BabichChat

Ролевой мессенджер в сеттинге постсоветского пространства с социальной экономикой.
Жители общаются в текстовых локациях, зарабатывают монеты, прокачивают персонажа,
создают бизнес, вступают в группировки.

**Текущая реализация:** Java (Spring) backend, PostgreSQL и Redis, клиент Angular
(`platform-ui`) и клиент Expo (`babich-frontend`) с онбордингом, игровыми вкладками и офлайн-демо.
Целевой продукт — только BabichChat на React Native + Expo
для iOS/Android и React Native Web; отдельная Platform-оболочка не планируется.
`platform-ui`, Angular и Capacitor сохраняются; их удаление возможно только по
отдельному решению пользователя.

---

## Быстрые ссылки

| Раздел | Файл | Кто пишет/обновляет | Описание |
|--------|------|----------------------|----------|
| **Статус проекта** | [`status/project-status.md`](../status/project-status.md) | AI | Сводка прогресса, техзадачи масштабирования |
| **Сценарии (индекс)** | [`scenarios/index.md`](../scenarios/index.md) | Гибрид | Все сценарии и их статусы |
| **Полная концепция** | [`vision/concept.md`](../vision/concept.md) | Человек | Игровые механики, роли, экономика (читать по необходимости) |
| **Системная модель (карта кода)** | [`mvp-ai-brief.md`](../status/mvp-ai-brief.md) | AI | Что реально есть в коде: модули, сущности, где искать |
| **Шпаргалка фронт↔бэк** | [`backend/front-back-communication.md`](../backend/front-back-communication.md) | AI | Все REST-ручки и WS-топики |
| **Команды** | [`commands.md`](../commands.md) | AI (актуализирует) | Сборка/запуск backend, frontend, Docker |
| **Этап 1 Expo** | [План миграции](../migrations/react-native-migration.md), [план демо](../migrations/stage-1.md) | Гибрид | Вход, выбор района, создание персонажа и офлайн-навигация |
| **Этап 2 Expo** | [План оболочки](../migrations/stage-2.md) | Гибрид | Игровая сессия, три вкладки, сведения о районе и счётчик уведомлений |
| **React Native + Expo** | [Статус миграции](../migrations/MIGRATION_STATUS.md) | AI | Реализация и приёмка этапов миграции клиента BabichChat |

## Архитектурные заметки (AI, "как реализовано")

| Тема | Файл |
|------|------|
| Фундамент Expo-клиента, сессия, HTTP/STOMP и настройки | [`frontend/expo-foundation.md`](../frontend/expo-foundation.md) |
| Общие кошельки персонажей и локаций: владельцы, типы и блокировки баланса | [`backend/economy/wallet-model.md`](../backend/economy/wallet-model.md) |
| Event-driven архитектура (концепция и паттерны) | [`backend/event/babichchat-event.md`](../backend/event/babichchat-event.md) |
| Как пользоваться event-архитектурой (инструкция) | [`backend/event/how-to-use-event.md`](../backend/event/how-to-use-event.md) — ментальная модель, рецепт нового сценария, DoD |
| Доменные события: ядро шины и подписчики | [`backend/event/domain-event-module-layers.md`](../backend/event/domain-event-module-layers.md) |
| Покупка и использование еды: транзакции, блокировки и атомарность | [`backend/shop/purchase-transaction.md`](../backend/shop/purchase-transaction.md) |
| Read status / seen-by | [`backend/chat/read-status.md`](../backend/chat/read-status.md) |
| Лавина планировщиков при clock leap (fixedRate → fixedDelay) | [`backend/chat/scheduler-clock-leap-fixed-rate-avalanche.md`](../backend/chat/scheduler-clock-leap-fixed-rate-avalanche.md) |
| LocationFeature — главное меню локации, разделы и действия | [`backend/chat/location-feature.md`](../backend/chat/location-feature.md) |
| Роутинг локации/комнаты (URL как источник истины), контроль доступа и разделение логики сессии (`ChatShellState`) и раскладок | [`backend/chat/location-room-routing.md`](../backend/chat/location-room-routing.md) |
| Синхронизация LocationUsersMenu | [`backend/presence/location-users-menu-sync.md`](../backend/presence/location-users-menu-sync.md) |
| Слайс «чат комнаты» (сообщения, непрочитанное, присутствие) | [`backend/chat/chat-room-module-layers.md`](../backend/chat/chat-room-module-layers.md) |
| Presence-архитектура | [`backend/presence/online-tracking.md`](../backend/presence/online-tracking.md) |
| Ранняя подписка на WS-топики | [`backend/websocket/early-topic-subscription.md`](../backend/websocket/early-topic-subscription.md) |
| Stomp/Chat сервисы | [`backend/websocket/stomp-and-chat-service.md`](../backend/websocket/stomp-and-chat-service.md) |
| Отказ WS-CONNECT по аутентификации (401 в STOMP-ERROR) | [`backend/websocket/ws-connect-auth-failure.md`](../backend/websocket/ws-connect-auth-failure.md) |
| Целевой масштаб 100k+ и Redis; этапы R1–R5 | [`backend/realtime/scale-targets-and-redis.md`](../backend/realtime/scale-targets-and-redis.md) |
| Районы, системные локации и civicRole | [`backend/world/districts-and-public-locations.md`](../backend/world/districts-and-public-locations.md) |
| Реактивное обновление персонажа (character-updated push) | [`backend/reactive-character-updates.md`](../backend/reactive-character-updates.md) |
| Модуль заявок: ядро процесса и исполнители | [`backend/application/application-module-layers.md`](../backend/application/application-module-layers.md) |
| Границы модулей: двухплоскостная проверка (байткод Modulith + исходники) | [`backend/modules/module-boundaries.md`](../backend/modules/module-boundaries.md) |
| Выборы мэра: условия, API и обработка результата | [`scenarios/2. the-first-election.md`](../scenarios/2.%20the-first-election.md) |
| Двигатель района: 24-часовая активность, ежедневные действия и новости | [`scenarios/5. mayor district engine.md`](../scenarios/5.%20mayor%20district%20engine.md) |
| Покупка магазина и склада мэром, налоги и выдача хлеба | [`scenarios/6. district expansion.md`](../scenarios/6.%20district%20expansion.md) |
| Архитектура прогрессии района, активности, новостей и экономики инфраструктуры | [`backend/world/mayor-district-engine.md`](../backend/world/mayor-district-engine.md) |
