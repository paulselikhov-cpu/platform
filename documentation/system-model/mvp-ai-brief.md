# Системная модель — карта кода BabichChat

> Файл про **факты**: что реально есть в коде (babich-app, Spring Boot) и где искать.
> При изменении сущностей/модулей — актуализировать соответствующие разделы.
> Намерение и игровые механики — в [`vision/concept.md`](../vision/concept.md).

## Структура backend

```
com/platform/
├── auth/                       # User, JWT, Spring Security (не игровая логика)
└── chat/
    ├── config/                 # GlobalExceptionHandler
    ├── domain/                 # 1: онтология мира (фундамент)
    │   ├── chatUser/           # ChatUser (персонаж), EnergyService, ChatUserService
    │   ├── district/           # District, DistrictSettings
    │   ├── location/           # Location, LocationUser, шаблоны локаций, порты
    │   ├── room/               # Room, статусы прочтения, порты чистки
    │   └── wallet/             # Wallet, WalletType, WalletRepository
    ├── engines/                # 2: универсальные платформенные движки
    │   ├── application/        # ядро процесса заявки (Application, HandlerRegistry)
    │   │                       # (см. architecture/application/application-module-layers.md)
    │   ├── chatRoom/           # движок комнат чата: сообщения, непрочитанное, присутствие, STOMP
    │   │                       # (см. architecture/chat/chat-room-module-layers.md)
    │   ├── domainEvent/        # ядро событий: DomainEvent, EventType, ScopeType, events/, DomainEventPublisher
    │   │                       # (см. architecture/event/domain-event-module-layers.md)
    │   ├── economy/            # CoinService — единая точка изменений монет/XP + адаптер оплаты локаций
    │   ├── notification/       # Notification: хранение + REST
    │   ├── poll/               # Poll/PollCandidate/PollVote, PollResultDispatcher
    │   ├── scheduledCheck/     # SchedulerGateway + ScheduledCheck (таймеры, тики)
    │   ├── transactionLog/     # TransactionLog + enum CoinUpdateReason (аудит)
    │   └── webSocket/          # инфраструктура STOMP/WS (WebSocketConfig, JwtChannelInterceptor)
    └── features/               # 3: прикладные сценарии и игровые механики
        ├── application/        # исполнители заявок (стратегии) + REST мэрии
        ├── domainEvent/        # подписчики на события — доставка (нотификации, WS, аудит)
        ├── gang/               # минимальная сущность Gang (без модели участников)
        ├── mayorElection/      # ElectionService, ElectionResult + REST выборов
        ├── shop/               # каталог, склад, инвентарь, покупка и REST `/api/shops`
        ├── transactionAudit/  # админский журнал изменений баланса района
        └── work/               # WorkService (тап-фарм)
```

## Ключевые факты по персонажу и экономике

- **ChatUser** (персонаж, один на район у User) ссылается на `Wallet` типа
  `USER_WALLET` через `wallet_id`; XP и другие игровые характеристики остаются
  на `ChatUser`. Баланс хранится только в `Wallet`.
  `Location` также ссылается на `Wallet` типа `LOCATION_WALLET`.
  `Wallet` хранит `id`, `balance` и `wallet_type`.
  `ChatUser` также несёт: `xpUser`,
  `xpGang`, `energy` + `energyLastUpdated`,
  `profession` (enum, по умолчанию DVORNIK), `civicRole` (enum CivicRole:
  MAYOR, CITIZEN по умолчанию, BUSINESSMAN), `passportId`, `districtId`.
  Глобальная роль `ChatRole` по умолчанию USER.
- **Экономика**: все начисления через `CoinService` (`giveCoins`/`takeCoins`/`giveXp`,
  reason-enum `CoinUpdateReason` в ядре аудита) → блокирует и меняет
  `Wallet` персонажа, затем публикует событие `CoinsChangedEvent`/
  `XpChangedEvent` из ядра событий → `TransactionLogEventListener` пишет аудит
  в `TransactionLog`. API продолжает возвращать баланс персонажа как `coinBalance`.
- **Магазин**: `chat.features.shop` хранит общий каталог `CatalogItem` с
  типовыми деталями `Food`, остатки `LocationItem` и инвентарь `UserItem`.
  Кошелёк магазина — общий `Wallet` типа `LOCATION_WALLET`.
  `LocationItem` и `UserItem` ссылаются на `CatalogItem`;
  `CatalogItem` использует JPA `JOINED`-наследование, у `Food` отдельная
  таблица характеристик с общим PK/FK каталога.
  `ShopService.purchase` блокирует строки склада, списывает монеты через
  `CoinService` и в одной транзакции обновляет склад, инвентарь и кошелёк;
  после покупки публикует `ItemPurchasedEvent` и `CharacterUpdatedEvent`.
  REST API `/api/shops` доступен владельцу персонажа;
  покупать могут персонажи своего района, пополнять склад — персонаж с
  `civicRole = BUSINESSMAN`. Каталог и стартовые остатки засеиваются в `data.sql`. Frontend
  загружает товары и баланс через `ShopApiService`, обновляет их перед
  подтверждением покупки; покупка проводится backend, корзина остаётся в
  `localStorage`. `GET /api/shops/inventory` возвращает предметы персонажа;
  `POST /api/shops/inventory/{catalogItemId}/use` атомарно использует одну
  единицу еды, возвращает фактически восстановленную и текущую энергию и
  публикует `CharacterUpdatedEvent`. Использование недоступно при полной
  энергии, предмет в таком случае не списывается. URL инвентаря задаётся
  query-параметрами `inventory=1` и `inventoryType`; мобильный shell показывает
  полноэкранную страницу, desktop — модальное окно. Администраторский модуль
  `chat.features.transactionAudit` предоставляет `GET
  /api/districts/{districtId}/transactions`: постраничный журнал изменений
  монет/XP персонажей района с фильтрами по датам, персонажу/аккаунту,
  ресурсу, причине, направлению и ID связанной сущности. Аудит хранит
  изменение баланса персонажа, а не универсальные стороны перевода.
- **Энергия**: `EnergyService`, вычисление регенерации от `energyLastUpdated`;
  восстановление и списание блокируют строку `ChatUser`, чтобы конкурентные
  изменения энергии не теряли обновления.
  Redis пока не подключён (план — см. architecture/realtime/scale-targets-and-redis.md).
- **Уровень**: `PersonLevel` — enum с XP-порогами (`PersonLevel.fromXp`),
  сервис `PersonLevelService` (гейты: `hasMinLevel`, порог следующего уровня для UI).
  Сейчас заданы пять уровней с порогами 0, 200, 600, 1500 и 3500 XP; отдельной
  таблицы уровней или конфигурируемых шаблонов нет.
- **Прогресс локации**: XP хранится в `locations.xp_location`, уровень вычисляется через
  `LocationLevel` по тем же порогам, что и у персонажа; отдельная таблица уровня не нужна.
  `LocationResponse` отдаёт XP, уровень, порог следующего уровня и изображение шаблона.
  `LocationResponse` также отдаёт баланс кошелька; таблица локаций администратора
  показывает его с возможностью редактирования баланса и XP для ADMIN.
  В настройках района ADMIN может просматривать локации и задавать их XP;
  автоматическое начисление XP локациям пока не реализовано.
- **Заявки**: ядро процесса — `chat.engines.application` (`Application`,
  `ApplicationType`, `ApplicationStatus`, порт `ApplicationHandler`, решение
  `ApplicationDecision`, реестр `ApplicationHandlerRegistry`, команды
  `ApplicationService`, чтения `ApplicationQueryService`, DTO `ApplicationSummary`);
  исполнители — `chat.features.application` (стратегия `RegisterPassport`
  выдаёт паспорт через `ChatUserService`). Решение по заявке принимает мэр,
  ADMIN или MODERATOR.
  При resolve публикуются `ApplicationResolvedEvent` (ядро) и
  `CharacterUpdatedEvent` (стратегия, через решение) — см.
  architecture/application/application-module-layers.md.
- **Выборы**: `ElectionService` → `PollService` → по истечении `endsAt`
  `PollCloseCheckHandler` (через SchedulerGateway) → `PollResultDispatcher` →
  `ElectionResult` назначает победителя мэром через `ChatUser.civicRole = MAYOR`.
  Настройки выборов — в `district_settings` (DistrictSettings). Автоматического
  запуска выборов из-за отсутствия мэра или бездействия действующего мэра нет.
- **Комнатные фичи**: `RoomFeatureStore` и `resolveRoomFeature`
  поддерживают локальные вкладки для конкретного `room.code`. Для
  `GENERAL_MARKET_MAIN` есть вкладки «Продукты» и «Корзина». Корзина привязана
  к `characterId` и хранится в `localStorage` по ключу
  `babich_market_cart_{characterId}`; товары в корзине используют код продукта
  как стабильный ключ, а цены синхронизируются при загрузке каталога.

## Что из концепции ещё НЕ реализовано

В `features.gang` есть только минимальная сущность `Gang`; модели участников,
ролей и игровых операций группировок нет. Не реализованы полиция (PoliceRecord),
банк (Deposit), Charter, PostRank, квоты и рынок недвижимости.

Также не реализованы уровень и `criminal_level` района, пул задач и обязанности
мэра, автоматический запуск переизбрания по бездействию, открытие системных
локаций по уровням и шаблоны для расширяемой прогрессии района или персонажа.
Текущие уровни персонажа и локации ограничены пятью значениями enum.
Общего механизма переводов между кошельками персонажей и локаций нет: реализованы
отдельные операции экономики и зачисление выручки системному магазину при покупке.
Целевое направление описано в [`vision/concept.md`](../vision/concept.md).

## Приоритет источников истины

1. Код
2. `vision/concept.md` (намерение, пишет человек)
3. Этот файл и `architecture/*` (факты, пишет AI — при расхождении править документ)
