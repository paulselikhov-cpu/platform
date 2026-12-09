# BabichChat

Ролевой мессенджер в сеттинге постсоветского пространства с социальной экономикой.
Жители общаются в текстовых локациях, зарабатывают монеты, прокачивают персонажа,
создают бизнес, вступают в группировки.

**Текущая реализация:** Java (Spring) backend + Angular (`platform-ui`) +
PostgreSQL + Redis. Целевой продукт — только BabichChat на React Native + Expo
для iOS/Android и React Native Web; отдельная Platform-оболочка не планируется.
`platform-ui`, Angular и Capacitor сохраняются; их удаление возможно только по
отдельному решению пользователя.

---

## Быстрые ссылки

| Раздел | Файл | Кто пишет/обновляет | Описание |
|--------|------|----------------------|----------|
| **Статус проекта** | [`status/project-status.md`](status/project-status.md) | AI | Сводка прогресса, техзадачи масштабирования |
| **Сценарии (индекс)** | [`scenarios/index.md`](scenarios/index.md) | Гибрид | Все сценарии и их статусы |
| **Полная концепция** | [`vision/concept.md`](vision/concept.md) | Человек | Игровые механики, роли, экономика (читать по необходимости) |
| **Системная модель (карта кода)** | [`system-model/mvp-ai-brief.md`](system-model/mvp-ai-brief.md) | AI | Что реально есть в коде: модули, сущности, где искать |
| **Шпаргалка фронт↔бэк** | [`architecture/front-back-communication.md`](architecture/front-back-communication.md) | AI | Все REST-ручки и WS-топики |
| **Команды** | [`commands.md`](commands.md) | AI (актуализирует) | Сборка/запуск backend, frontend, Docker |
| **Android / Capacitor** | [`capacitor.md`](capacitor.md) | AI | LAN-debug приложение, сборка, синхронизация и запуск на телефоне |
| **React Native + Expo** | [`../babich-frontend/README.md`](../babich-frontend/README.md) | AI | Новый отдельный клиент BabichChat для iOS/Android/Web; миграция начата |
| **План миграции на React Native + Expo** | [`migrations/react-native-expo-migration-plan.md`](migrations/react-native-expo-migration-plan.md) | AI | Поэтапный переход Angular-клиента на native iOS/Android и React Native Web |

## Архитектурные заметки (AI, "как реализовано")

| Тема | Файл |
|------|------|
| Expo: подача и модерация гражданских заявок мэрии | [`architecture/ui/react-native-civic-applications.md`](architecture/ui/react-native-civic-applications.md) |
| Общие кошельки персонажей и локаций: владельцы, типы и блокировки баланса | [`architecture/economy/wallet-model.md`](architecture/economy/wallet-model.md) |
| Event-driven архитектура (концепция и паттерны) | [`architecture/event/babichchat-event-architecture.md`](architecture/event/babichchat-event-architecture.md) |
| Как пользоваться event-архитектурой (инструкция) | [`architecture/event/how-to-use-event-architecture.md`](architecture/event/how-to-use-event-architecture.md) — ментальная модель, рецепт нового сценария, DoD |
| Доменные события: ядро шины и подписчики | [`architecture/event/domain-event-module-layers.md`](architecture/event/domain-event-module-layers.md) |
| Покупка и использование еды: транзакции, блокировки и атомарность | [`architecture/shop/purchase-transaction.md`](architecture/shop/purchase-transaction.md) |
| Read status / seen-by | [`architecture/chat/read-status.md`](architecture/chat/read-status.md) |
| Лавина планировщиков при clock leap (fixedRate → fixedDelay) | [`architecture/chat/scheduler-clock-leap-fixed-rate-avalanche.md`](architecture/chat/scheduler-clock-leap-fixed-rate-avalanche.md) |
| LocationFeature — главное меню локации, разделы и действия | [`architecture/chat/location-feature.md`](architecture/chat/location-feature.md) |
| Роутинг локации/комнаты (URL как источник истины), контроль доступа и разделение логики сессии (`ChatShellState`) и раскладок | [`architecture/chat/location-room-routing.md`](architecture/chat/location-room-routing.md) |
| Синхронизация LocationUsersMenu | [`architecture/presence/location-users-menu-sync.md`](architecture/presence/location-users-menu-sync.md) |
| Слайс «чат комнаты» (сообщения, непрочитанное, присутствие) | [`architecture/chat/chat-room-module-layers.md`](architecture/chat/chat-room-module-layers.md) |

| Presence-архитектура | [`architecture/presence/online-tracking.md`](architecture/presence/online-tracking.md) |
| Ранняя подписка на WS-топики | [`architecture/websocket/early-topic-subscription.md`](architecture/websocket/early-topic-subscription.md) |
| Stomp/Chat сервисы | [`architecture/websocket/stomp-and-chat-service.md`](architecture/websocket/stomp-and-chat-service.md) |
| Отказ WS-CONNECT по аутентификации (401 в STOMP-ERROR) | [`architecture/websocket/ws-connect-auth-failure.md`](architecture/websocket/ws-connect-auth-failure.md) |
| Целевой масштаб 100k+ и Redis; этапы R1–R5 | [`architecture/realtime/scale-targets-and-redis.md`](architecture/realtime/scale-targets-and-redis.md) |
| Районы, системные локации и civicRole | [`architecture/world/districts-and-public-locations.md`](architecture/world/districts-and-public-locations.md) |
| Реактивное обновление персонажа (character-updated push) | [`architecture/reactive-character-updates.md`](architecture/reactive-character-updates.md) |
| Модуль заявок: ядро процесса и исполнители | [`architecture/application/application-module-layers.md`](architecture/application/application-module-layers.md) |
| Границы модулей: двухплоскостная проверка (байткод Modulith + исходники) | [`architecture/modules/module-boundaries.md`](architecture/modules/module-boundaries.md) |
| Выборы мэра: условия, API и обработка результата | [`scenarios/2. the-first-election.md`](scenarios/2.%20the-first-election.md) |
| Двигатель района: 24-часовая активность, ежедневные действия и новости | [`scenarios/5. mayor district engine.md`](scenarios/5.%20mayor%20district%20engine.md) |
| Покупка магазина и склада мэром, налоги и выдача хлеба | [`scenarios/6. district expansion.md`](scenarios/6.%20district%20expansion.md) |
| Архитектура прогрессии района, активности, новостей и экономики инфраструктуры | [`architecture/world/mayor-district-engine.md`](architecture/world/mayor-district-engine.md) |
| Мобильный shell: раскладки, навигация в URL, один список пунктов, `⋮`, touch-жесты | [`architecture/ui/mobile-shell.md`](architecture/ui/mobile-shell.md) |
| Expo: основная мобильная навигация по вкладкам | [`architecture/ui/react-native-main-navigation.md`](architecture/ui/react-native-main-navigation.md) |
| Expo: меню действий и состояние фич системных локаций | [`architecture/ui/react-native-location-feature-actions.md`](architecture/ui/react-native-location-feature-actions.md) |
| Expo: настройки района и административные таблицы | [`architecture/ui/react-native-district-settings.md`](architecture/ui/react-native-district-settings.md) |
| Темизация UI: 4 темы, скин через design tokens | [`architecture/ui/theming.md`](architecture/ui/theming.md) |
| Сессия клиента Expo: вход, восстановление и платформенное хранение токена | [`architecture/ui/react-native-auth-session.md`](architecture/ui/react-native-auth-session.md) |
| Expo: регистрация аккаунта и сохранение сессии | [`architecture/ui/react-native-registration.md`](architecture/ui/react-native-registration.md) |
| Expo: загрузка районов, персонажей и обработка `204 No Content` | [`architecture/ui/react-native-district-selection.md`](architecture/ui/react-native-district-selection.md) |
| Expo: создание персонажа в выбранном районе | [`architecture/ui/react-native-character-creation.md`](architecture/ui/react-native-character-creation.md) |
| Expo: REST/STOMP комната, история, unread, typing и presence | [`architecture/ui/react-native-room-chat.md`](architecture/ui/react-native-room-chat.md) |

### Статусы сценариев

| Сценарий | Статус |
|----------|--------|
| №1, №1.1 и №2 | Реализованы; после входа/регистрации пользователь сразу попадает к выбору района |
| Гражданские заявки мэрии | Expo: подача заявки на паспорт и обработка заявок мэром; native/web-проверки не выполнены |
| №5 Двигатель развития района | Три шаблона уровней, задачи по заявкам, платное повышение, 24-часовая шкала активности, ежедневные действия и новости района. Expo: экран связи с системой, подтверждённое повышение уровня, лента/публикация новости, сбор магазинных налогов, выдача хлеба и открытие магазина/склада; native/web-проверки не выполнены |
| №6 Расширение района мэром | Открытие магазина и склада через `Location.isOpen`, владелец/директор через `Location.owner`, пополнение со склада, магазинный налог и выдача хлеба. Expo: панель мэра открывает магазин/склад; отдельные фичи позволяют назначать директоров, пополнять магазин и просматривать каталог склада. Другие системные локации пока без правил открытия |
| №3.2 Меню работ | Черновик |
| №4 Продуктовый магазин | Angular: каталог, покупки, использование еды и админская таблица транзакций. Expo: каталог, фильтры, URL-вкладки продуктов/корзины, покупка, назначение директора и пополнение магазина со склада; авторизованные native/web flows не проверены. Корзина остаётся внутри торгового зала согласно сценарию. ADMIN-only stock API не имеет Angular UI и не входит в объём миграции |