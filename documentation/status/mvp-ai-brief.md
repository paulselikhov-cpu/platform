# Карта кода BabichChat

## Границы

- Spring: `babich-app/src/main/java/com/platform`. `auth` отвечает за аккаунт, JWT и мир. `chat/domain` хранит сущности и порты, `chat/engines` — общие движки, `chat/features` — прикладные механики и подписчики. [Правила зависимостей](../backend/modules/module-boundaries.md)
- Expo: `babich-frontend/src`. `app` подключает маршруты, `bootstrap` связывает модули и провайдеры. `game` содержит игровые функции, `chat` — комнату и общий интерфейс переписки, `direct` — личные диалоги. [Клиентская модель](../frontend/expo-foundation.md)
- `User` — аккаунт, `ChatUser` — один персонаж аккаунта в городе. `LocationUser` хранит постоянное членство и локальную роль, визит хранится отдельно. Идентификатор персонажа в запросе проверяется на принадлежность аккаунту, доступ к игровым данным ограничен городом.

## Точки входа в Spring

В таблице пути относительны к `com/platform/chat`. REST-контроллер или обработчик STOMP задаёт входной контракт. Сервис задаёт правила, транзакции и проверку доступа.

| Зона | Пакеты | Подробности |
|---|---|---|
| Карта и недвижимость | `domain/worldMap`, `features/{worldMap,worldTravel,worldPurchase}` | [Адреса и визиты](../backend/world/city-map.md) |
| Локации и комнаты | `domain/{location,room,city}`, `features/systemLocation` | [Роли и открытие](../backend/world/districts-and-public-locations.md) · [Маршрут комнаты](../backend/chat/location-room-routing.md) · [Действия локации](../backend/chat/location-feature.md) |
| Комнатный чат | `engines/{chatRoom,webSocket}` | [Слои](../backend/chat/chat-room-module-layers.md) · [Read status](../backend/chat/read-status.md) · [Подписки](../backend/websocket/early-topic-subscription.md) |
| Присутствие и общение | `engines/chatRoom`, `features/{social,direct}` | [Онлайн](../backend/presence/online-tracking.md) · [Профили и дружба](../backend/presence/social-directory.md) · [Диалоги](../backend/chat/direct-messages.md) |
| Персонаж и экономика | `domain/{chatUser,wallet}`, `engines/{economy,transactionLog}`, `features/{work,shop,transactionAudit}` | [Кошельки](../backend/economy/wallet-model.md) · [Покупка еды](../backend/shop/purchase-transaction.md) · [Обновления профиля](../backend/reactive-character-updates.md) |
| Мэрия | `engines/{poll,application,scheduledCheck}`, `features/{mayorElection,mayorEngine,application,cityNews}` | [Выборы](../scenarios/2.%20the-first-election.md) · [Заявки](../backend/application/application-module-layers.md) · [Прогресс города](../backend/world/mayor-district-engine.md) |
| События и доставка | `engines/{domainEvent,notification,webSocket}`, `features/domainEvent` | [Ядро и подписчики](../backend/event/domain-event-module-layers.md) · [Подключение сценария](../backend/event/how-to-use-event.md) · [STOMP-аутентификация](../backend/websocket/ws-connect-auth-failure.md) |

[HTTP и STOMP по темам](../backend/front-back-communication.md).
