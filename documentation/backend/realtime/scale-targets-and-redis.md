# Целевой масштаб (100k+ онлайн) и Redis как realtime-инфраструктура

> Зафиксировано: 2026-09-11 (решение владельца проекта).
> **Продукт:** ролевой онлайн-мессенджер — десктоп сейчас, мобильный клиент в будущем
> (React Native, те же REST/WebSocket эндпоинты — см. concept.md §9).
> **Целевой одновременный онлайн — 100 000+ пользователей** (уровень мессенджеров).
> **Скорость и оптимизация — приоритет разработки.**

---

## Как реализовано сейчас (факты)

| Компонент | Реализация |
|---|---|
| Web-стек | Spring Boot 4.0.7, `spring-boot-starter-webmvc` (Tomcat, блокирующая модель) |
| Realtime | STOMP over WebSocket (`spring-boot-starter-websocket`), эндпоинт `/ws` |
| Брокер | По умолчанию SimpleBroker. При включённом relay `WebSocketConfig` использует общий RabbitMQ со STOMP-плагином. |
| Fan-out | `SimpMessagingTemplate.convertAndSend / convertAndSendToUser` — `MessageService`, `UnreadService`, `PresenceService`, `NotificationEventListener` |
| Presence | Общие временные таблицы PostgreSQL `app_presence` и `character_presence`, периодическая очистка через TickHandler. |
| События | Spring Modulith `events-jpa` — персистентный registry (`event_publication`) в PostgreSQL |
| Redis | Compose содержит Redis. Код присутствия и комнатных счётчиков работает через PostgreSQL. |
| Heartbeat | STOMP 10s/10s, `ThreadPoolTaskScheduler` с пулом = 1 (`WebSocketConfig`) |
| HTTP | nginx (reverse proxy, `docker-compose`) перед приложением |

---

## Многосерверный тестовый контур

Тестовый мир создаётся один раз в общей БД. Для первого запуска используется
обычная инициализация. Остальные узлы и все последующие запуски этого стенда
используют Spring-профиль `cluster-peer`. Он проверяет схему и не выполняет
`data.sql` и dev-инициализатор. Узлы используют один JWT-секрет и один
UUID мира из общей БД. Каждый тестовый мир использует отдельную БД и
отдельный RabbitMQ vhost.

Для RabbitMQ в Compose есть профиль `cluster` с включённым `rabbitmq_stomp`.
Зависимость транспорта Reactor Netty включается Maven-профилем
`stomp-relay`. Relay на обоих узлах включается через
`BABICH_REALTIME_RELAY_ENABLED=true`. Настройки подключения передаются через
`BABICH_REALTIME_RELAY_HOST`, `BABICH_REALTIME_RELAY_PORT`,
`BABICH_REALTIME_RELAY_VIRTUAL_HOST`, `BABICH_REALTIME_RELAY_USERNAME`
и `BABICH_REALTIME_RELAY_PASSWORD`. Брокерский порт Compose доступен с
локального хоста.

Личные подписки используют `/user/exchange/amq.direct/…` с временной очередью
RabbitMQ на подписку. Spring маршрутизирует получателя через общий реестр
сессий и внутреннюю пересылку неразрешённых адресатов. Клиенты подписываются
на разрешённые адреса и публикуют через `/app/…`. Исходящий перехватчик
проверяет действующий визит перед доставкой комнаты и списка посетителей.
После восстановления связи Expo догружает историю по курсору и перечитывает
социальный снимок и карту.

[Spring STOMP broker relay](https://docs.spring.io/spring-framework/reference/web/websocket/stomp/handle-broker-relay-configure.html)
· [Личные адресаты Spring](https://docs.spring.io/spring-framework/reference/web/websocket/stomp/user-destination.html)
· [RabbitMQ STOMP](https://www.rabbitmq.com/docs/stomp)

## Узкие места этой схемы при 100k+

1. **SimpleBroker не масштабируется.** Живёт в памяти одного инстанса: fan-out
   (одно сообщение → N подписчиков комнаты) выполняется в той же JVM, а несколько
   инстансов приложения не видят подписки друг друга — горизонтально не расширяется.
2. **Presence в PostgreSQL.** При 100k+ онлайн каждая смена комнаты/локации — это
   запись в БД + broadcast. Hot-path нагружает PostgreSQL постоянно.
3. **Modulith `events-jpa` пишет каждое событие в PostgreSQL.** Для MVP корректно;
   при росте темпа событий транспорт заменяется без переписывания контракта
   `DomainEvent` и подписчиков (событие — неизменяемый контракт, транспорт меняется
   конфигурацией).
4. **Блокирующий JPA/JDBC.** WebFlux сам по себе это не лечит; ограничителем становится
   пул соединений к БД.

---

## Принятое целевое решение

1. **Внешний STOMP-брокер через `enableStompBrokerRelay`** — нативный путь Spring:
   **RabbitMQ (со STOMP-плагином) или ActiveMQ Artemis** как внешний STOMP-брокер.
   Redis сам по себе STOMP-брокером **не является** — он не умеет STOMP-протокол,
   поэтому как шина для fan-out не годится напрямую. Код контроллеров и
   `SimpMessagingTemplate` **не меняется** — меняется только конфигурация брокера
   (`WebSocketConfig`). Снимает ограничение «все подписчики на одном инстансе»,
   даёт горизонтальное масштабирование.
2. **Presence, online-счётчики, unread-счётчики — в Redis** (сейчас в PostgreSQL).
   Контракт для клиента не меняется: те же WS-топики (`/topic/location.{id}.presence`,
   `/topic/location.{locationId}.presence-counts`) и те же REST-эндпоинты.
3. **Кулдауны / энергия / квоты — Redis TTL** (заложено в `concept.md` §9) —
   реализуется тем же подключением Redis, что и п.2.
4. **Горизонтальное масштабирование:** несколько инстансов `babich-app` за nginx;
   WS-соединения sticky; общий брокер и общий Redis делают инстансы взаимозаменяемыми.
5. **WebFlux/Netty — опциональный этап, не решение.** Он дёшево держит много
   простаивающих WS-соединений на одном инстансе, но не решает fan-out и нагрузку на
   БД. Рассматривается только после пп. 1–4 и только если профилирование покажет,
   что потоки Tomcat на удержании соединений — реальное узкое место.

---

## Порядок внедрения

| Этап | Что | Статус |
|---|---|---|
| R1 | Контейнер Redis в `docker-compose.yml` (порт 6379) | ✅ 2026-09-11 |
| R2 | STOMP Broker Relay (RabbitMQ/Artemis) вместо SimpleBroker | 🟡 Код relay доступен, многосерверная приёмка открыта |
| R3 | Presence / online-счётчики / unread → Redis | ❌ Не начат |
| R4 | Прод-конфиг: `show-sql: false`, `ddl-auto` → миграции, пул HikariCP, индексы горячих запросов | ❌ Не начат |
| R5 | (опционально, по профилированию) WebFlux/Netty | ❌ Не начат |

---

## Почему не WebFlux первым шагом

WebFlux меняет модель исполнения запросов, но не меняет архитектуру рассылки:
SimpleBroker остался бы in-JVM, JPA остался бы блокирующим. Основные затраты при
100k+ — fan-out сообщений и записи presence, а не удержание простаивающих
соединений. Поэтому сначала внешний брокер + Redis, потом реактивный транспорт —
и только по данным профилирования.

---

## Связанные документы

- [`backend/presence/online-tracking.md`](../presence/online-tracking.md) — текущая presence-схема (PostgreSQL)
- [`backend/event/babichchat-event.md`](../event/babichchat-event.md) — событийная архитектура
- [`vision/concept.md`](../../vision/concept.md) §9 — Redis TTL для кулдаунов/энергии (пишется человеком)
