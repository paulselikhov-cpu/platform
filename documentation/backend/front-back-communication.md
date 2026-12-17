# HTTP и STOMP BabichChat

Серверные входы находятся в `babich-app`. Клиентские пути `features/...` и
`layout/...` в таблицах относятся к Angular в `platform-ui`. Код Expo ищи по
пути запроса или топику в `babich-frontend/src`. [Устройство Expo](../frontend/expo-foundation.md#сессия-и-сеть)

- REST: [сессия](#11-аутентификация-и-сессия) · [персонажи](#13-персонажи-chatuser) · [город](#14-города-и-системные-локации) · [карта и визиты](#15-карта-визиты-и-локации) · [присутствие](#16-участники-локации-присутствие-rest-непрочитанное) · [история чата](#17-сообщения-http--история-и-удаление) · [экономика](#19-экономика-и-гражданские-заявки) · [выборы](#110-выборы) · [магазин](#4-магазин)
- STOMP: [соединение](#20-соединение-и-инфраструктура) · [комнаты](#21-чат-сообщения-комнаты) · [присутствие](#22-присутствие-presence) · [непрочитанные](#23-непрочитанные-unread) · [уведомления](#24-уведомления) · [карта и личное общение](#25-карта-дружба-и-личные-диалоги)

## 1. Методы, которые фронт вызывает на бэке

### 1.1. Аутентификация и сессия

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `authService.login(req)` | `features/auth/login/login.ts` | `POST /api/auth/login`, `AuthController.login` | Авторизация; сохраняет `token`+`user` в localStorage, ставит сигнал `currentUser`. |
| `authService.register(req)` | `features/auth/register/register.ts` | `POST /api/auth/register`, `AuthController.register` | Регистрация; сохраняет сессию (аналогично login). |
| `authService.logout()` | `features/city-select/city-select.ts`, `shared/components/modals/settings-modal/settings-modal.ts`, `shared/components/user-menu/user-menu.ts` | — (клиентская очистка, REST-ручки нет) | Чистит localStorage и сессию, редирект на `/login`. |

### 1.2. Пользователи (legacy CRUD)

> `UserService` (`services/backend-services/base/user-service.ts`) объявлен, но в текущем UI ни один его метод не вызывается.

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `userService.getUsers()` | не используется в UI | `GET /api/users`, `UserController.getAllUsers` | Список всех User. |
| `userService.getUser(id)` | не используется в UI | `GET /api/users/{id}`, `UserController.getUserById` | User по id. |
| `userService.createUser(u)` | не используется в UI | `POST /api/users`, `UserController.createUser` | Создать User. |
| `userService.updateUser(id, u)` | не используется в UI | `PUT /api/users/{id}`, `UserController.updateUser` | Обновить User. |
| `userService.deleteUser(id)` | не используется в UI | `DELETE /api/users/{id}`, `UserController.deleteUser` | Удалить User. |

### 1.3. Персонажи (ChatUser)

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `chatUserService.getChatUserByUserIdAndCity(userId, cityId)` | `features/city-select/city-select.ts`; `features/sidebar/sidebar/sidebar.ts`; `services/current-chat-user.service.ts` | `GET /api/chat/users/{userId}/characters?cityId=`, `ChatUserController.getChatUserByUserIdAndCity` | Персонаж юзера в конкретном городе. **204 No Content**, если персонажа в городе ещё нет — для онбординга это нормальное состояние, а не ошибка (фронт трактует как `null`). `userId` из запроса обязан быть своим (или вызывающий — ADMIN), иначе 403. |
| `chatUserService.getChatUserById(id)` | legacy | `GET /api/chat/users/{id}?characterId=…`, `ChatUserController.getChatUserById` | Собственный персонаж по ID или публичный профиль другого персонажа того же города. |
| `social.profile` | Expo `bootstrap/SocialRoutes.tsx` | `GET /api/characters/{id}/profile?characterId=…` | Публичная карточка персонажа. [Контракты друзей и посетителей](presence/social-directory.md). |
| `chatUserService.createChatUser(userId, req)` | `services/current-chat-user.service.ts` (из `features/character-create/character-create.ts`) | `POST /api/chat/users/{userId}/characters`, `ChatUserController.createChatUser` | Создать персонажа в городе и назначить текущим. `userId` — свой аккаунт или ADMIN (иначе 403). |
| `chatUserService.getChatUserLevel(userId)` | `services/current-chat-user.service.ts` (`loadUserLevel`) | `GET /api/chat/users/{id}/level`, `ChatUserController.getChatUserLevelById` | Текущий уровень персонажа. |
| `chatUserService.getXpThreshold(characterId)` | `services/current-chat-user.service.ts` | `GET /api/chat/users/{id}/xp-threshold`, `ChatUserController.getChatUserXpThreshold` | Порог XP следующего уровня (для прогресс-бара). |
| `chatUserService.getCityCharacters(cityId)` | `shared/components/city-users-table/city-users-table.ts` | `GET /api/chat/users/city/{cityId}`, `ChatUserController.listCityCharacters` | Список персонажей города (админская таблица, роль ADMIN). |
| `chatUserService.getCityMayor(cityId)` | `shared/menu/city-info-menu/city-info-menu.ts` | `GET /api/chat/users/city/{cityId}/mayor`, `ChatUserController.getCityMayor` | Имя и id мэра города; если мэра нет — `204 No Content`. |
| `chatUserService.updateRole(characterId, role)` | не используется в UI | `PUT /api/chat/users/{characterId}/role`, `ChatUserController.updateRole` | Сменить роль персонажа (ADMIN; свою роль менять нельзя). |
| `chatUserService.updateCharacterSettings(characterId, body)` | `shared/components/city-users-table/city-users-table.ts` | `PUT /api/chat/users/{characterId}/settings`, `ChatUserController.updateCharacterSettings` | Пач-обновление полей персонажа (глобальная и гражданская роли, профессия, монеты, энергия, рейтинг, XP; ADMIN; `null` — не менять). |

### 1.4. Города и системные локации

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `districtService.getAllCities()` | `features/city-select/city-select.ts`; `features/sidebar/sidebar/sidebar.ts` | `GET /api/cities`, `CityController.getAllCities` | Список всех городов. |
| `districtService.getCityById(id, characterId?)` | `layout/mobile/chat-mobile/chat-mobile.ts` | `GET /api/cities/{id}`, `CityController.getCityById` | Мобильная шапка запрашивает имя города. Для списка открытых системных локаций своего города нужен query-параметр `characterId`. |
| `districtService.getSystemLocations(cityId)` | `shared/components/modals/city-info-modal/city-info-modal.ts` | `GET /api/cities/{id}/system-locations`, `CityController.getSystemLocations` | Системные локации города (мэрия, площадь Ленина и т.д.). |
| `districtService.getSettings(cityId)` | `shared/menu/city-settings-menu/city-settings-menu.ts` | `GET /api/cities/{cityId}/settings`, `CitySettingsController.getSettings` | Настройки города (админ-панель, ADMIN/MODERATOR). |
| `districtService.updateSettings(cityId, body)` | `shared/menu/city-settings-menu/city-settings-menu.ts` | `PUT /api/cities/{cityId}/settings`, `CitySettingsController.updateSettings` | Обновить настройки города (ADMIN/MODERATOR). |
| `districtSystemLocationService.getOverview(cityId)` | Управление системными локациями города | `GET /api/cities/{cityId}/system-locations/management` | Состояние всех системных локаций, правила открытия и ответственные; персонаж должен быть из города. |
| `districtSystemLocationService.open(cityId, locationCode)` | Управление городом | `POST /api/cities/{cityId}/system-locations/management/{locationCode}/open` | Открывает настраиваемую системную локацию действующим мэром; проверяет уровень и атомарно списывает стоимость из казны. Сейчас настроены магазин и склад. |
| `districtSystemLocationService.assignDirector(cityId, locationCode, characterId)` | Управление магазином или складом | `PUT /api/cities/{cityId}/system-locations/management/{locationCode}/director` | Назначить директора; мэр или текущий ответственный выбирает жителя того же города. |
| `districtSystemLocationService.getDirectorCandidates(cityId, locationCode, namePrefix)` | Управление магазином или складом | `GET /api/cities/{cityId}/system-locations/management/{locationCode}/director-candidates?namePrefix=` | Не более 20 жителей по префиксу имени, без действующего мэра. |
| `districtService.getTransactions(cityId, characterId, filters)` | `shared/components/city-transactions-table/city-transactions-table.ts` | `GET /api/cities/{cityId}/transactions?characterId={id}&page=&size=&from=&to=&characterQuery=&resourceType=&reason=&direction=&relatedEntityId=`, `CityTransactionController.getTransactions` | Страница аудита изменений баланса персонажей города; доступ ADMIN/MODERATOR, фильтры по дате, персонажу/аккаунту, ресурсу, причине, направлению и связанной сущности. |
| `mayorEngineService.getOverview(cityId)` | `features/location-feature/city-hall/views/mayor-engine-view/mayor-engine.view.ts` | `GET /api/cities/{cityId}/mayor-engine`, `MayorEngineController.getOverview` | XP/уровень города, цена следующего уровня, баланс мэрии, активность мэра и поручения текущего уровня; доступ только мэру этого города. |
| `mayorEngineService.levelUp(cityId, targetLevel)` | `features/location-feature/city-hall/views/mayor-engine-view/mayor-engine.view.ts` | `POST /api/cities/{cityId}/mayor-engine/level-up/{targetLevel}`, `MayorEngineController.levelUp` | Проверяет XP и обязательные поручения, списывает стоимость из кошелька мэрии и вручную повышает указанный уровень города в одной транзакции. |
| `mayorEngineService.collectTaxes(cityId)` | `features/location-feature/city-hall/views/mayor-office-view/mayor-admin-menu/mayor-admin-menu.ts` | `POST /api/cities/{cityId}/mayor-engine/daily-actions/collect-taxes` | После открытия магазина перечисляет настроенный процент кассы в казну мэрии; настраиваемый cooldown, +3 XP и до +2% активности. |
| `mayorEngineService.distributeBread(cityId)` | `features/location-feature/city-hall/views/mayor-office-view/mayor-admin-menu/mayor-admin-menu.ts` | `POST /api/cities/{cityId}/mayor-engine/daily-actions/distribute-bread` | Массово начисляет настроенное количество хлеба всем персонажам города, кроме мэра; cooldown, XP и активность задаются настройками города. |
| `cityNewsService.publish(cityId, content)` | `features/location-feature/city-hall/views/mayor-office-view/mayor-admin-menu/mayor-admin-menu.ts` | `POST /api/cities/{cityId}/mayor-engine/daily-actions/publish-news` | Проверяет мэра и cooldown, сохраняет новость через отдельную feature `cityNews` и начисляет +3 XP/до +2% активности в одной транзакции. |
| `cityNewsService.getNews(cityId)` | `shared/components/city-news-feed/city-news-feed.ts` | `GET /api/cities/{cityId}/news`, `CityNewsController.getCityNews` | Последние 50 новостей с именем и civicRole автора на момент публикации; читать может только персонаж указанного города. |

### 1.5. Карта, визиты и локации

[Модель карты и перемещения](world/city-map.md)

Expo загружает `GET /api/map?characterId=…`. При наличии снимка передаёт
`layoutVersion` и `revisions` в формате `зона:ревизия` через запятую. Ответ
содержит UUID мира, город, версию карты, стартовый участок и `sectors`.
Совпавшие геометрия и списки участков возвращаются как `null` в полях
`layout` и `sectors[zone].places`. Ревизия сектора охватывает только видимые
персонажу данные. Подписка `/topic/city.{cityId}.map-updated` инициирует
повторную загрузку снимка.

`GET /api/position` восстанавливает физическую позицию. `POST /api/journeys/preview`
рассчитывает путь, а `POST /api/journeys` фиксирует его. Команды
`POST /api/visits/enter`, `/exit` и `/room` проверяют адрес, права и версию
визита. Дом выдаёт помещения через `GET /api/places/{placeId}/locations`.
Для управления используются `PUT /api/locations/{locationId}/director` (имя или null),
`/employee` (имя и employed) и `/settings` (объект `privacy` с флагами приватности по ID всех комнат).
Все три требуют characterId и активный визит.

Адресный поиск использует `GET /api/places/search`, а переход по коду локации —
`GET /api/places/by-location/{code}`. Приглашение принимается через
`POST /api/places/invitations`. Предложения адреса доступны через
`GET /api/places/{placeId}/offers`, покупка — через `POST /api/purchases`.
Управление домом использует `GET /api/places/{placeId}/building` и
`PUT /api/places/{placeId}/units/{unitId}`.

Каталоговые запросы ниже использует Angular-клиент в `platform-ui`.

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `locationService.getPublicLocations()` | `features/location/find-location/find-location.ts` | `GET /api/locations`, `LocationController.getPublicLocations` | Список публичных локаций. |
| `locationService.getMyLocations(characterId)` | `features/location/find-location/find-location.ts`; `features/sidebar/sidebar/sidebar.ts` | `GET /api/locations/my/{characterId}`, `LocationController.getMyLocations` | Локации, в которых состоит персонаж (сайдбар «мои локации»). |
| `locationService.getTemplates()` | `features/location/create-location/create-location.ts` | `GET /api/location-templates`, `LocationTemplateController.getAllTemplates` | Шаблоны для создания локации. |
| `purchase.offers`, `purchase.purchase` | Expo `bootstrap/CreateLocationRoute.tsx` | `GET /api/places/{placeId}/offers?characterId=&unitId=`, `POST /api/purchases?characterId=` | Предложения по участку или помещению. Команда покупки проверяет позицию, цену, баланс и доступность. |
| `purchase.building`, `purchase.list` | Expo `bootstrap/ManagedBuildingRoute.tsx` | `GET /api/places/{placeId}/building?characterId=`, `PUT /api/places/{placeId}/units/{unitId}?characterId=` | Владелец дома просматривает и выставляет свободные помещения. |
| `map.search`, `map.invite` | Expo `bootstrap/MapAddressSearchRoute.tsx` | `GET /api/places/search?characterId=&q=`, `POST /api/places/invitations?characterId=` | Поиск доступных адресов и принятие приглашения. Результат содержит участок и локацию. |
| `locationService.joinLocation(inviteCode, characterId)` | `features/location/find-location/find-location.ts` | `POST /api/locations/join/{inviteCode}?characterId=`, `LocationController.joinLocation` | Вступить в локацию по invite-коду. |
| `location.joinPublic(locationId, characterId)` | Серверный контракт членства | `POST /api/locations/{locationId}/join?characterId=`, `LocationController.joinPublicLocation` | Вступить в публичную пользовательскую локацию своего города. Контроллер проверяет владельца персонажа, сервис возвращает существующее или новое членство. |
| `locationService.getRooms(locationId)` | `layout/desktop/chat-desktop/chat-desktop.ts` (`loadRooms`) | `GET /api/locations/{locationId}/rooms`, `LocationController.getRooms` | Список комнат локации при действующем визите. |
| `locationService.getLocationByCode(code, characterId)` | `layout/chat-shell/chat-shell-state.ts` (`openLocation`, маршрут `/chat/location/:code/...`) | `GET /api/locations/by-code/{code}?characterId=`, `LocationController.getLocationByCode` | Локация по коду в городе персонажа. Сервер проверяет тип доступа и активный визит. Ответ включает баланс кошелька, XP, вычисленный уровень, порог следующего уровня и URL изображения шаблона. |
| `locationService.getLocation(locationId, characterId)` | Не используется в UI | `GET /api/locations/{locationId}?characterId=`, `LocationController.getLocationById` | Локация по id с проверкой доступа; ответ включает баланс кошелька и прогресс; нет локации — 404. |
| `locationService.getCityLocations(cityId)` | `shared/components/city-locations-table/city-locations-table.ts` | `GET /api/locations/city/{cityId}`, `LocationController.getCityLocations` | Список всех локаций города для админской таблицы (только ADMIN); каждая строка содержит баланс кошелька, XP, вычисленный уровень и порог. |
| `locationService.updateCityLocationXp(cityId, locationId, xpLocation)` | `shared/components/city-locations-table/city-locations-table.ts` | `PUT /api/locations/city/{cityId}/{locationId}/xp`, `LocationController.updateCityLocationXp` | Установить неотрицательный XP локации (только ADMIN; локация должна принадлежать указанному городу). |
| `locationService.updateCityLocationWalletBalance(cityId, locationId, walletBalance)` | `shared/components/city-locations-table/city-locations-table.ts` | `PUT /api/locations/city/{cityId}/{locationId}/wallet-balance`, `LocationController.updateCityLocationWalletBalance` | Установить неотрицательный баланс кошелька локации (только ADMIN; локация должна принадлежать указанному городу, кошелёк блокируется на время транзакции). |
| `locationService.leaveLocation(locationId, characterId)` | `features/sidebar/sidebar/sidebar.ts` | `DELETE /api/locations/{locationId}/leave?characterId=`, `LocationController.leaveLocation` | Покинуть локацию. |
| `location.remove(locationId, characterId)` | Expo `bootstrap/GameLocationRoutes.tsx` | `DELETE /api/locations/{locationId}?characterId=`, `LocationController.deleteLocation` | Владелец удаляет локацию. Посетители возвращаются на улицу. |

### 1.6. Участники локации, присутствие (REST), непрочитанное

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `locationUsersService.getLocationUsers(locationId, params)` | `features/location/room-view/location-users-menu/location-users-menu.ts` | `GET /api/location-users/{locationId}/users?page&size&filter&query`, `LocationUsersController.getLocationUsers` | Paged-список участников локации (поиск + фильтр по присутствию). |
| `locationUsersService.getUnreadCounts(locationIds, characterId)` | `features/sidebar/service/unread-tracking-sidebar.service.ts` | `GET /api/location-users/unread-counts?locationIds&characterId`, `LocationUsersController` → `RoomStateController.getUnreadCounts` | Суммарные непрочитанные по локациям (бейджи сайдбара); `characterId` — только свой, иначе 403. |
| `locationUsersService.getUnreadSummary(locationId, characterId)` | `features/sidebar/service/unread-tracking-sidebar.service.ts` (`loadRoomBreakdown`) | `GET /api/location-users/{locationId}/unread?characterId`, `LocationUsersController` → `RoomStateController.getUnreadSummary` | Разбивка непрочитанных по комнатам локации; `characterId` — только свой, иначе 403. |
| `locationUsersService.getOnlineCount(locationId)` | помечен `@not_used` | `GET /api/location-users/{locationId}/online-count`, `LocationUsersController.getOnlineCount` | Число онлайн в локации (не используется, см. WS). |
| `locationUsersService.getOnlineCharacterIds(locationId)` | помечен `@not_used` | `GET /api/location-users/{locationId}/online-ids`, `LocationUsersController.getOnlineCharacterIds` | Список онлайн-персонажей локации (не используется, см. WS). |

### 1.7. Сообщения (HTTP — история и удаление)

> Отправка новых сообщений — не REST, а через WebSocket (`/app/chat.history.send`), см. раздел 2.

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `messageService.getMessageHistory(roomId, characterId, page, size)` | `features/chat/chat-area/services/chat-room-history.service.ts` | `GET /api/messages/room/{roomId}?page&size&characterId`, `MessageController.getHistory` | История сообщений комнаты с пагинацией (+ помечает прочитанным; `characterId` — только свой, иначе 403). |
| `messageService.deleteMessage(messageId)` | `features/chat/chat-area/services/chat-messages.service.ts` (`deleteSingle`) | `DELETE /api/messages/{id}`, `MessageController.deleteMessage` | Удалить одно сообщение (soft delete). |
| `messageService.deleteMessages(messageIds)` | `features/chat/chat-area/services/chat-messages.service.ts` (`deleteSelected`) | `DELETE /api/messages/batch`, `MessageController.deleteMessages` | Удалить несколько сообщений разом. |

### 1.8. Гражданские роли

Гражданская роль хранится в `ChatUser.civicRole`. Доступ к действиям системных
локаций определяется этой ролью; для пользовательских локаций продолжает
использоваться `LocationUser.role`. Получение имени мэра описано в таблице
методов персонажа выше.

### 1.9. Экономика и гражданские заявки

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `workService.workAsDvornik()` | `features/economy/work-page/work-page.ts` | `POST /api/work/dvornik`, `WorkController.workAsDvornik` | Тап-фарм работы «дворник» (награда монетами/XP, кулдаун). |
| `applicationService.registerPassport()` | `features/location-feature/city-hall/views/city-services-view/reception-menu/reception-menu.ts` | `POST /api/applications/register-passport`, `ApplicationController.registerPassport` | Подать заявку на паспорт (создаётся PENDING; дубль документа и вторая незакрытая заявка того же типа отклоняются). |
| `applicationService.approveApplication(id)` | `shared/menu/employee-applications-menu/employee-applications-menu.ts` | `POST /api/applications/{id}/approve`, `ApplicationController.approveApplication` | Модерация: ADMIN, MODERATOR или директор мэрии одобряет заявку; стратегия выдаёт паспорт. |
| `applicationService.rejectApplication(id, reason?)` | `shared/menu/employee-applications-menu/employee-applications-menu.ts` | `POST /api/applications/{id}/reject?reason=`, `ApplicationController.rejectApplication` | Модерация: отклонить заявку с причиной (по умолчанию «Отклонено по решению сотрудника мэрии»). |
| `applicationService.getMyApplications()` | не используется в UI | `GET /api/applications/my`, `ApplicationController.getMyApplications` | Список своих заявок (DTO `ApplicationSummary`). |
| `applicationService.getAllApplications()` | `shared/menu/employee-applications-menu/employee-applications-menu.ts` | `GET /api/applications/all`, `ApplicationController.getAllApplications` | Все заявки с именами заявителей (DTO `ApplicationView`); доступен директору мэрии и сотрудникам платформы. Для директора выдаются заявки только его города. |

### 1.10. Выборы

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `electionService.getOverview(cityId)` | `features/location-feature/lenin-square/lenin-square.feature.ts` | `GET /api/elections/city/{cityId}/overview`, `ElectionController.getOverview` | Состояние выборов города (активные или результат последних) — мини-таблица. |
| `electionService.initiate(cityId)` | `features/location-feature/lenin-square/lenin-square.feature.ts` | `POST /api/elections/initiate?cityId=`, `ElectionController.initiate` | Шаг 1 — начать выборы; инициатор — первый кандидат (гейт уровня 3). |
| `electionService.join(pollId)` | `features/location-feature/lenin-square/lenin-square.feature.ts` | `POST /api/elections/{pollId}/join`, `ElectionController.join` | Шаг 2 — стать кандидатом в идущих выборах. |
| `electionService.vote(pollId, candidateId)` | `features/location-feature/lenin-square/lenin-square.feature.ts` | `POST /api/elections/{pollId}/vote?candidateId=`, `ElectionController.vote` | Шаг 3 — проголосовать за кандидата. |
| `electionService.close(pollId)` | `features/location-feature/lenin-square/lenin-square.feature.ts` | `POST /api/elections/{pollId}/close`, `ElectionController.close` | Досрочно завершить выборы, подсчёт голосов + результат. Только ADMIN (403 для остальных) — кнопка на фронте видна только админу. |
| `electionService.getStatus(pollId)` | не используется в UI | `GET /api/elections/{pollId}`, `ElectionController.getStatus` | Статус голосования. |
| `electionService.getCandidates(pollId)` | не используется в UI | `GET /api/elections/{pollId}/candidates`, `ElectionController.getCandidates` | Список кандидатов. |

### 1.11. Уведомления

| Метод фронта | Где вызывается | Ручка на бэке | Что делает |
|---|---|---|---|
| `notificationService.list()` | `shared/components/modals/notification-info-modal/notification-info-modal.ts` | `GET /api/notifications`, `NotificationController.list` | Все уведомления текущего персонажа (свежие сверху). |
| `notificationService.unreadCount()` | `services/notification-unread.service.ts` (`refresh`) | `GET /api/notifications/unread-count`, `NotificationController.unreadCount` | Число непрочитанных (бейдж колокольчика). |
| `notificationService.markRead(id)` | `shared/components/modals/notification-info-modal/notification-info-modal.ts` | `POST /api/notifications/{id}/read`, `NotificationController.markRead` | Отметить уведомление прочитанным. |
| `notificationService.accept(id)` | `shared/components/modals/notification-info-modal/notification-info-modal.ts` | `POST /api/notifications/{id}/accept`, `NotificationController.accept` | Подтвердить действие по уведомлению. |
| `notificationService.decline(id)` | `shared/components/modals/notification-info-modal/notification-info-modal.ts` | `POST /api/notifications/{id}/decline`, `NotificationController.decline` | Отклонить действие по уведомлению. |

---

## 2. WebSocket-события

> Два направления: **слушание** (фронт подписан на STOMP-топик) и **публикация** (фронт шлёт команду на `/app/...`).
> Для полноты указаны и те, и другие, сгруппированные по смыслу.

Легенда колонок (слушание):
1. **Топик / событие** — STOMP-дестинейшн, на который подписан фронт.
2. **Где фронт слушает** — файл/сервис на фронте.
3. **Откуда шлёт бэк** — место на бэкенде, где происходит `convertAndSend` / `convertAndSendToUser`.
4. **Кто его вызывает** — сервис/метод на бэке, который инициирует публикацию.

### 2.0. Соединение и инфраструктура

| Топик/событие | Где фронт «слушает» | Где на бэке | Кто вызывает |
|---|---|---|---|
| Установка WS-соединения `wss://<host>/ws` | `services/backend-services/base/stomp-connection.service.ts` (`Client.activate`) | `WebSocketConfig` (endpoint `/ws`) | Сам фронт: `ensureClient()` от `StompConnectionService` (через `ChatWebSocketService.connect` и пр.) |
| Публикация heartbeat `/app/presence.heartbeat` | (шлёт фронт) `stomp-connection.service.ts` (`startHeartbeat`, каждые 10 сек) | `ChatWebSocketController.heartbeat` → `OnlineSessionService.heartbeat` | Фронт (`StompConnectionService`) |
| Ошибка auth (401) при WS | `stomp-connection.service.ts` (`handleAuthError`) | STOMP-брокер возвращает ошибку | Бэк отклоняет сессию (неверный токен) |

### 2.1. Чат: сообщения комнаты

> Основной канал реалтайм-сообщений. Фронт и слушает топик комнаты, и публикует команды на `/app/...`.

| Топик/событие | Где фронт слушает / шлёт | Где на бэке | Кто вызывает |
|---|---|---|---|
| Слушает `/topic/room.{roomId}` | `services/backend-services/webSocket/chat-websocket.service.ts` (`subscribeToRoom`) | `ChatWebSocketController.sendMessage` (convertAndSend), `MessageService.deleteMessage` (после коммита) | `ChatWebSocketController` (`CHAT`, `JOIN`), `MessageService` (`DELETE`) |
| Слушает `/user/exchange/amq.direct/chat-acks.{characterId}` | Expo `chat/realtime/roomSession.ts` | `ChatWebSocketController.sendMessage` | Возвращает сохранённое сообщение при повторе `clientMessageId` |
| Слушает `/topic/typing.{roomId}` | `chat-websocket.service.ts` (`subscribeToTyping`) | `ChatWebSocketController.typing` (convertAndSend) | `ChatWebSocketController.typing` |
| Шлёт `/app/chat.history.send` | `chat-websocket.service.ts` (`sendMessageWithSaveHistory`) ← `features/chat/chat-area/chat-area.ts` | `ChatWebSocketController.sendMessage` | Фронт (отправка сообщения) |
| Шлёт `/app/chat.join` | `chat-websocket.service.ts` (`notifyJoin`, вызывается из `connect`) | `ChatWebSocketController.joinChat` | Фронт (вход в комнату) |
| Шлёт `/app/chat.typing` | `chat-websocket.service.ts` (`sendTyping`) ← `shared/components/message-input/message-input.ts` | `ChatWebSocketController.typing` | Фронт (индикатор печати) |
| Шлёт `/app/chat.leave` | `chat-websocket.service.ts` (`leaveRoom`) ← `chat-area.ts` | `ChatWebSocketController.leaveChat` | Фронт (выход из комнаты) |
| Шлёт `/app/chat.read` | `chat-websocket.service.ts` (`notifyRead`) | `ChatWebSocketController.markRead` → `UnreadService.markRead` | Фронт (пометить прочитанным) |

### 2.2. Присутствие (Presence)

| Топик/событие | Где фронт слушает | Где на бэке | Кто вызывает |
|---|---|---|---|
| Слушает `/topic/location.{locationId}.presence` | `features/location/room-view/services/online-tracking.service.ts` | `PresenceService.broadcastPresenceDetail` | `PresenceService` (`enterRoom`, `leaveRoom`, `onTick` по heartbeat-таймауту) |
| Слушает `/topic/location.{locationId}.presence-counts` | `features/sidebar/service/online-tracking-sidebar.service.ts` | `PresenceService.broadcastPresenceCount` | `PresenceService` (`enterRoom`, `leaveRoom`, `onTick`) |

### 2.3. Непрочитанные (Unread)

| Топик/событие | Где фронт слушает | Где на бэке | Кто вызывает |
|---|---|---|---|
| Слушает `/user/exchange/amq.direct/unread-updates.{characterId}` | `features/sidebar/service/unread-tracking-sidebar.service.ts` | `UnreadService` (convertAndSendToUser `/exchange/amq.direct/unread-updates.{characterId}`) | `UnreadService.notifyRoomUnreadChanged` / `notifySelfRoomRead` |

### 2.4. Уведомления

| Топик/событие | Где фронт слушает | Где на бэке | Кто вызывает |
|---|---|---|---|
| Слушает `/user/exchange/amq.direct/notifications.{characterId}` | `services/backend-services/http/notification.service.ts` (`live$`), `services/notification-unread.service.ts`, `shared/components/modals/notification-info-modal/notification-info-modal.ts` | `NotificationEventListener` (convertAndSendToUser `/exchange/amq.direct/notifications.{characterId}`) | `NotificationEventListener.onElectionStarted`, `.onElectionClosed`, `.onApplicationResolved` |

---

### 2.5. Карта, дружба и личные диалоги

- `/topic/city.{cityId}.map-updated` — версия снимка карты для жителей города.
- `/user/exchange/amq.direct/social.{characterId}` — сигнал обновить свой социальный снимок.
- `/user/exchange/amq.direct/direct.{characterId}` — сигнал участнику перечитать диалог или счётчик.
- Внешний STOMP relay и параметры отдельного стенда описаны в [заметке о масштабировании](realtime/scale-targets-and-redis.md).

## 3. Заметки по выявленному состоянию кода

- Сервис `UserService` (legacy CRUD `/api/users`) и ряд методов (`getCityById`, `getStatus`/`getCandidates`, `getMyApplications`, `updateRole`, `getChatUserById`, `getOnlineCount`/`getOnlineCharacterIds`) объявлены на фронте, но в текущем UI не вызываются — помечены «не используется в UI».
- Отсутствие онбординг-сущности отдаётся как **204 No Content**, а не 404: `GET /api/chat/users/{userId}/characters?cityId=` возвращает 204, если персонажа в городе ещё нет (фронт превращает это в `null`). Так «ещё не создан» не путается ни с ошибкой доступа (403), ни с сетевым сбоем.
- Игровые события (монеты, XP, покупка локации, выборы) доходят до фронта не напрямую, а через механизм **DomainEvent → NotificationEventListener → WS-пуш** в `/user/exchange/amq.direct/notifications.{characterId}`.
- Реализация присутствия в реальном времени идёт в основном через WS (`/topic/location.{id}.presence`, `/topic/location.{locationId}.presence-counts`); REST-эндпоинты `online-count`/`online-ids` помечены на фронте `@not_used`.

## 4. Магазин

Backend API реализован в `ShopController` (`babich-app`, `/api/shops`).
При первом открытии товаров или корзины для пары магазин/персонаж клиент
загружает товары и баланс, повторно запрашивает актуальные остатки и баланс
перед подтверждением оплаты, а покупку отправляет из корзины через
`ShopApiService`. Корзина остаётся в `localStorage`; `GET /catalog` не
используется UI. Экран инвентаря загружает общий инвентарь персонажа, а
использование еды обновляет остаток и энергию из ответа backend.

| Метод и путь | Назначение |
|---|---|
| `GET /api/shops/catalog` | Общий каталог `CatalogItem`; пищевые поля есть у товаров типа `FOOD`. |
| `GET /api/shops/{locationId}/items?characterId={id}` | `ShopProductsService.load` загружает товары и остатки выбранного магазина. |
| `GET /api/shops/{locationId}/balance?characterId={id}` | `ShopProductsService.load` загружает начальный баланс; `ShopProductsService.refreshForPayment` повторно загружает баланс и товары перед подтверждением покупки. |
| `GET /api/shops/inventory?characterId={id}` | `InventoryPage` загружает типы и предметы инвентаря персонажа. |
| `POST /api/shops/inventory/{catalogItemId}/use?characterId={id}` | Использует одну единицу еды; возвращает остаток количества, фактически восстановленную и текущую энергию. |
| `POST /api/shops/{locationId}/purchase?characterId={id}` | `BacketPanelComponent` отправляет `{ items: [{ itemId, quantity }] }`; списание монет, уменьшение остатков, обновление инвентаря и кошелька магазина атомарны. |
| `PUT /api/shops/{locationId}/stock?characterId={id}` | Ручное изменение остатков/цен `{ catalogItemId, quantity, unitPrice }`; только ADMIN. |
| `GET /api/shops/{locationId}/warehouse-restock-quote?characterId={id}` | Стоимость партии пополнения со склада и баланс кассы; мэр, владелец или директор магазина. |
| `POST /api/shops/{locationId}/warehouse-restock?characterId={id}` | Пополнить магазин партией каждого товара за счёт кошелька магазина; нужны открытые магазин и склад. |
| `GET /api/shops/warehouses/{locationId}/catalog?characterId={id}` | Каталог виртуального склада с неограниченными остатками; склад должен быть открыт. |

Для всех запросов с `characterId` контроллер проверяет, что персонаж принадлежит аутентифицированному пользователю. Покупка дополнительно ограничена городом системного магазина. Успешная покупка публикует `ItemPurchasedEvent` и `CharacterUpdatedEvent`; использование предмета публикует `CharacterUpdatedEvent`.
