# Babich Chat для Android через Capacitor

## Что уже настроено

Angular-клиент можно собрать как отдельное Android-приложение с Capacitor. Это
не меняет обычный веб-деплой: файл `deploy-babich-chat-standalone.bat` по-прежнему
собирает сайт и копирует его в Nginx. Android-приложение получает Angular-файлы
внутрь APK и обращается по сети только к backend и статическим файлам.

Для текущего тестирования используются:

- App ID: `ru.company.babichchat`.
- Android SDK Platform 36.
- LAN-адрес компьютера: `192.168.0.105`.
- REST API и статические файлы: `http://192.168.0.105`.
- WebSocket: `ws://192.168.0.105/ws`.
- HTTP разрешён только в Android debug manifest. Это настройка для разработки,
  не для публикации.
- Backend разрешает Capacitor-origin для CORS; WebSocket использует тот же
  список разрешённых origin, а не wildcard.

Мобильные адреса находятся в
`platform-ui/projects/babich-chat-ui/src/environments/environment.mobile.ts`.
Если IP компьютера изменится, обнови там `apiBaseUrl` и `webSocketUrl`, а также
LAN-адрес в этой инструкции и сообщении deploy-скрипта.

Для Capacitor добавлена отдельная Angular-конфигурация `mobile`: она собирает
приложение с корневым `baseHref: "/"` в
`platform-ui/dist/babich-chat-mobile/browser`. Обычная standalone-сборка остаётся
с `baseHref: "/babich-chat/"`.
Повторные одинаковые toast-уведомления используют лёгкий haptic impact через
`@capacitor/haptics`; в мобильном браузере используется `navigator.vibrate`,
если браузер поддерживает эту возможность.

## Первый запуск Android-проекта

run-babich-chat-android.bat

Перед запуском BAT при необходимости самостоятельно выбери Node 22 командой
`nvm use 22`. Angular CLI проекта требует Node 22 или новее.

Что делают scripts:

- `cap:add:android` — один раз создаёт нативную папку `android/`. Повторно её
  запускать не нужно.
- `cap:sync:android:lan` — запускает мобильную production-сборку Angular, затем
  копирует её файлы в `android/app/src/main/assets/public` и синхронизирует
  Capacitor-плагины/Gradle. Script выбирает локальный Android scheme `http`;
  HTTP для backend разрешён debug manifest.
- `cap:open:android` — открывает существующий Android-проект в Android Studio.

## Как установить обновление на Samsung

1. Компьютер и Samsung Galaxy A37 должны быть в одной Wi-Fi сети.
2. Убедись, что телефон открывает
   `http://192.168.0.105/babich-chat/login`. Это проверяет доступность Nginx с
   телефона; адрес backend из APK — тот же компьютер и порт 80.
3. Включи на телефоне Wireless debugging и свяжи его с Android Studio. ADB Wi-Fi
   v1 может показывать предупреждение о возможностях сопряжения, но само по себе
   не мешает запуску debug-приложения.
4. После изменений в Angular выполни:

   ```powershell
   cd D:\babich\platform-ui
   nvm use 22
   npm.cmd run cap:sync:android:lan
   ```

5. В Android Studio открой проект `D:\babich\platform-ui\android`, выбери
   `SM-A376E` в списке устройств и нажми **Run** для конфигурации `app`.
   Android Studio соберёт и установит новую debug-версию приложения.


Wireless debugging

Настройки → О телефоне → Сведения о ПО → 7 раз нажать «Номер сборки», затем Настройки → Параметры разработчика → Отладка по USB

Убедись, что телефон и компьютер в одной Wi‑Fi сети.
На телефоне: Настройки → Параметры разработчика → Беспроводная отладка — включи и выбери сопряжение по коду или QR.
В Android Studio открой меню устройств и выбери Pair Devices Using Wi‑Fi, затем подтверди сопряжение на телефоне.
Если пункта «Беспроводная отладка» нет, временно отключи Настройки → Безопасность и конфиденциальность → Auto Blocker, включи USB debugging и подтверди запрос на телефоне. После теста отключи отладку и включи Auto Blocker обратно.

## Ограничения текущего тестового режима

- Телефон должен иметь сетевой доступ к компьютеру по адресу
  `192.168.0.105`; адрес может измениться при смене Wi-Fi или DHCP lease.
- HTTP и `ws://` подходят только для локальной разработки в доверенной сети.
- Перед релизом нужно настроить публичные HTTPS/WSS адреса в mobile environment
  и собирать/синхронизировать приложение с защищённой конфигурацией. Не
  распространяй LAN debug APK как production-версию.
- В backend сейчас намеренно используется dev-настройка `ddl-auto: create`.
  Она пересоздаёт схему при запуске backend; это ожидаемо для текущего режима
  разработки.


