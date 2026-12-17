# BabichChat

Ролевой мессенджер с городской картой и социальной экономикой. Игрок управляет персонажем, ходит по адресам, общается в комнатах и личных диалогах, работает, покупает недвижимость или участвует в управлении городом.

- `babich-app` — Java 21, Spring Boot/Modulith, PostgreSQL, REST и STOMP. Сервер хранит игровое состояние и проверяет права.
- `babich-frontend` — TypeScript, React Native, Expo Router. Основные платформы iOS и Android, дополнительная React Native Web.
- `platform-ui` — Angular-клиент. Для задач Expo смотри `babich-frontend`.

Далее прочитай [статус](status/project-status.md). Для задачи открой один нужный раздел или заметку.

| Задача | Куда смотреть |
|---|---|
| Найти модуль и его границы | [Карта кода](status/mvp-ai-brief.md) |
| Понять пользовательский путь или замысел | [Сценарии](scenarios/index.md) · [Концепция](vision/concept.md) |
| Карта, адреса, перемещение, покупка, визит | [Модель городской карты](backend/world/city-map.md) |
| Навигация, сессия, экран Expo | [Фундамент Expo](frontend/expo-foundation.md) |
| REST, STOMP и права на запрос | [Контракты](backend/front-back-communication.md) |
| Запуск и проверка | [Команды](commands.md) · [Проверка Expo](testing/testFrontend.md) |

История переноса клиента — [миграция Expo](migrations/MIGRATION_STATUS.md) и [архив Angular-документов](frontend-old/).
