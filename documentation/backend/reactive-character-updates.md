# Реактивное обновление персонажа (без F5)

Spring отправляет владельцу ID изменённого персонажа. Клиент получает
актуальные данные отдельным запросом профиля.

## Бэкенд

1. **Событие** `CharacterUpdatedEvent` (`engines.domainEvent.events`, `EventType.CHARACTER_UPDATED`)
   - зарегистрировано в `@JsonSubTypes` базового `DomainEvent` (нужно для
     replay из `event_publication`);
   - `targetId = scopeId = characterId` (внутренний ChatUser.id);
   - payload пуст — слушателю достаточно id, полный профиль фронт
     перезапрашивает сам по REST.
2. **Публикация.** При выдаче паспорта `RegisterPassport` возвращает событие
   в составе решения, а `ApplicationService` публикует события решения.
   В магазине событие публикуют `ShopService.purchase` и `useInventoryItem`.
   В `ChatUserService.updateCharacterSettings` публикации этого события нет.
3. **Подписчик** `features.domainEvent.listeners.CharacterUpdatedEventListener`
   использует `@ApplicationModuleListener` после фиксации транзакции.
   - по `characterId` находит `ChatUser` → у него есть `username`;
   - WS-пуш `SimpMessagingTemplate.convertAndSendToUser(username,
     "/exchange/amq.direct/character-updated", new CharacterUpdatedResponse(character.getId()))`;
   - `CharacterUpdatedResponse(Long id)` сериализуется как `{"id":42}`.

Клиент подписывается на `/user/exchange/amq.direct/character-updated` без суффикса.
У аккаунта может быть несколько персонажей по одному на город.
Поле `id` в сообщении соответствует `ChatUser.id`.

## Angular

`CurrentChatUserService` подписан через `StompConnectionService`.
Тип события в Angular указывает `characterId`, но обработчик не читает
тело сообщения и вызывает `refresh()` для выбранного города при любом сигнале.
После получения профиля клиент запрашивает уровень и порог XP по ID персонажа.
`CharacterPanel` показывает имя, логин, монеты, уровень, энергию и XP.

## Связь с уведомлением о заявке

Отдельно в `/user/exchange/amq.direct/notifications.{characterId}` уходит уведомление
APPLICATION_RESULT с контекстом `data={applicationType, applicationStatus}`
— фронт использует его для отображения в колокольчике и точечных реакций на
конкретный тип заявки. Канал `character-updated` — общий «факт изменения
профильных данных» и не требует разбора типа заявки на фронте.
