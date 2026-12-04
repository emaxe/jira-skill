---
name: jira
description: >-
  Работа с Jira через REST API v2 — любая инсталляция Jira Cloud или
  Server/Data Center, без привязки к конкретному хосту. Чтение задач,
  JQL-поиск, комментарии, смена статусов, создание и редактирование задач.
  Включает проверку авторизации и интерактивный мастер настройки (URL,
  email/логин, API token или Personal Access Token). Используй при любом
  упоминании Jira, тикетов, задач, JQL, досок, спринтов, комментариев или
  смены статуса — даже если слово «Jira» не названо явно, например
  «посмотри задачу PROJ-123» или «что там по тикету». Universal Jira skill
  for Cloud and Server/Data Center with configurable URL and token, no
  hardcoded instance. Works on macOS, Linux and Windows (Python 3.7+, token
  kept in the OS user config dir).
---

# Jira (универсальный скилл)

Работает с любой Jira: Cloud (`https://<company>.atlassian.net`) и
Server/Data Center (`https://jira.example.com`). Адрес и способ авторизации
задаются при первом запуске, ничего не зашито под конкретную компанию.

Все команды ниже выполняются скриптом `scripts/jira` из каталога этого скилла
(подставьте полный путь, если текущий каталог другой).

## 0. Платформа

| ОС | Запуск | Конфиг |
|---|---|---|
| macOS / Linux | `scripts/jira` (исполняемый, shebang `python3`) | см. §2 |
| Windows (cmd, PowerShell) | `scripts\jira.cmd` | см. §2 |

`scripts/jira.cmd` — тонкий лаунчер: сам находит `py -3` или `python` в
`PATH`. Эквивалент без лаунчера: `py -3 scripts\jira ...`.
Нужен Python 3.7+ (рекомендуется 3.9+). В примерах ниже для краткости
указан `scripts/jira`; в Windows подставляйте `scripts\jira.cmd`.

## 1. Проверка доступа

Всегда начинайте с неё:

```bash
scripts/jira check
```

- `0` — доступ есть, выводится пользователь, URL, тип авторизации и версия Jira.
- `3` — настройки отсутствуют (нет URL или токена).
- `4` — Jira отклонила учётные данные (401/403) или нет связи.

При ненулевом коде запустите мастер:

```bash
scripts/jira auth
```

## 2. Мастер авторизации

`scripts/jira auth` — интерактивный. Он:

1. Спрашивает URL Jira (можно без схемы, добавит `https://`).
2. Определяет Cloud по домену `*.atlassian.net`:
   - Cloud → Basic: email аккаунта Atlassian + API token;
   - Server/Data Center → выбор: Personal Access Token (Bearer,
     рекомендуется) или логин/пароль (Basic).
3. Показывает инструкцию, как получить токен (полная версия —
   `references/auth.md`).
4. Спрашивает токен скрытым вводом.
5. Проверяет `GET /rest/api/2/myself`, при 401/403 объясняет причину и
   предлагает повторить ввод, изменить URL/способ или выйти.
6. Сохраняет настройки в канонический для ОС каталог с ограниченным
   доступом:

   | ОС | Путь |
   |---|---|
   | Windows | `%LOCALAPPDATA%\jira\config.json` |
   | macOS | `~/Library/Application Support/jira/config.json` |
   | Linux / прочие | `$XDG_CONFIG_HOME/jira/config.json`, иначе `~/.config/jira/config.json` |

   `%LOCALAPPDATA%` выбран намеренно: токен не должен уезжать в
   роуминговый профиль (`%APPDATA%`). Доступ: `0600` на macOS/Linux,
   ACL «только текущий пользователь» (`icacls`) на Windows.
   Старый `~/.config/jira/config.json` по-прежнему читается и при
   следующем сохранении переносится в новый путь автоматически.

Конфиг можно переопределить через `JIRA_CONFIG=/path/to/config.json`,
`XDG_CONFIG_HOME` или флаг `--config`.
`scripts/jira config show` показывает путь, источник и текущие права.

### Настройка без TTY (агент, CI)

Если интерактивный ввод недоступен, спросите URL и токен у пользователя
в чате и выполните:

```bash
scripts/jira auth --non-interactive \
  --url https://company.atlassian.net \
  --user user@example.com \
  --token -            # токен читается из stdin, не попадает в argv/history
```

Для Server/DC с PAT: `--auth-type bearer --token -` (email/логин не нужен).
Для Basic на старом Server: `--auth-type basic --user <логин> --token -`.

В Windows: `scripts\jira.cmd auth --non-interactive ... --token -`, после
ввода токена нажмите `Ctrl+Z` и `Enter` (признак конца stdin).
Файлы для `--file`/`--json` читаются как UTF-8 (в том числе с BOM),
иначе — в системной кодировке или cp1251.

Не просите пользователя присылать токен, если он может сам запустить
`scripts/jira auth` в терминале. Никогда не пересказывайте и не цитируйте
токен в ответе.

## 3. Чтение задач

```bash
scripts/jira get PROJ-123
scripts/jira get PROJ-123 --fields key,summary,status,assignee
scripts/jira get PROJ-123 --all-fields          # всё, включая description
scripts/jira get PROJ-123 --rendered             # + renderedFields (HTML)
```

`description` в Jira Cloud может приходить в ADF (JSON-дерево), в
Server — строкой. Если нужен текст для чтения, используйте `--rendered`
или разбирайте ADF.

### JQL-поиск

```bash
scripts/jira search 'project = PROJ AND status != Done ORDER BY updated DESC' --limit 20
scripts/jira search 'assignee = currentUser() AND resolution = Unresolved' --all --max 200
scripts/jira search 'text ~ "оплата"' --fields key,summary,status
```

- JQL можно передавать одним аргументом или несколькими — они склеятся.
- `--limit` — сколько вернуть (по умолчанию 25).
- `--all` — листать страницы до `--max` (по умолчанию 500).
- Скрипт сам обходит пагинацию: сначала `/rest/api/2/search`, при
  404/410 переключается на `/rest/api/3/search/jql` (Cloud).
- Синтаксис и полезные функции — `references/api.md`.

### Остальное чтение

```bash
scripts/jira comments PROJ-123
scripts/jira transitions PROJ-123
scripts/jira projects [подстрока]
scripts/jira fields [подстрока]
scripts/jira config show
scripts/jira api GET /rest/api/2/issue/PROJ-123
```

## 4. Запись — только по явной просьбе

Комментарии, смена статуса, создание и редактирование задач изменяют
данные. Выполняйте их, только если пользователь прямо попросил.
Перед записью покажите, что именно изменится (задача, статус, текст).

Скрипт требует подтверждения `--yes` (или `JIRA_ALLOW_WRITE=1` для
автоматизации) — это защита от случайной записи, а не формальность.

### Смена статуса

Сначала прочитайте доступные переходы, не угадывайте:

```bash
scripts/jira transitions PROJ-123
scripts/jira transition PROJ-123 "In Progress" --yes
scripts/jira transition PROJ-123 Done --comment "Готово, проверено" --yes
```

Совпадение ищется по имени перехода или имени целевого статуса
(без учёта регистра); можно передать точный `id`. Если совпало несколько —
скрипт покажет кандидатов и попросит уточнить.

### Комментарий

```bash
scripts/jira comment PROJ-123 --text "Текст комментария" --yes
scripts/jira comment PROJ-123 --file ./note.md --yes
printf 'текст' | scripts/jira comment PROJ-123 --file - --yes
```

### Создание и редактирование

```bash
scripts/jira create --project PROJ --type Task \
  --summary "Заголовок" --description "Описание" --yes

scripts/jira create --project PROJ --type Bug --summary "..." \
  --field priority='{"name":"High"}' \
  --field labels='["backend","urgent"]' \
  --json ./fields.json --yes

scripts/jira edit PROJ-123 --field summary="Новый заголовок" --yes
scripts/jira edit PROJ-123 --json ./fields.json --yes
```

`--field key=value`: значение, начинающееся с `{` или `[`, разбирается как
JSON; иначе остаётся строкой. `--json` — объект полей Jira (или полный
объект с ключом `fields`).

Windows и кавычки: в `cmd` JSON-кавычки экранируются обратной косой чертой
(`--field priority={\"name\":\"High\"}`), в PowerShell удобнее одинарные
кавычки (`--field priority='{"name":"High"}'`). Надёжнее всего — файл:
`--json fields.json`. Вместо `printf ... |` используйте
`type note.md | scripts\jira.cmd comment PROJ-123 --file - --yes`.

### Произвольный запрос

```bash
scripts/jira api GET /rest/api/2/myself
scripts/jira api POST /rest/api/2/issue/PROJ-123/comment \
  --data '{"body":"..."}' --yes
```

Для не-GET методов тоже нужен `--yes`.

## 5. Безопасность

- Токен хранится только в конфиг-файле с ограниченным доступом (`0600`
  на macOS/Linux, ACL «только текущий пользователь» на Windows) либо
  приходит из переменных `JIRA_*`. Не выводите его, не цитируйте,
  не коммитьте.
- На Windows конфиг лежит в `%LOCALAPPDATA%`, а не в `%APPDATA%`:
  роуминговый профиль не должен разносить токен по другим машинам.
- Не копируйте конфиг в репозиторий, `AGENTS.md`, логи или память.
- Не используйте `curl -v`, `set -x` и дампы заголовков при отладке.
- Чтение (`check`, `get`, `search`, `comments`, `transitions`) безопасно;
  запись — только по явной просьбе и после `--yes`.
- Не создавайте тестовые задачи и комментарии для проверки связи —
  для этого достаточно `scripts/jira check`.
- Если файл внезапно доступен другим пользователям,
  `scripts/jira config show` покажет это в строке «Права доступа»;
  повторное сохранение (`auth`) снова выставит `0600`/ACL.

## 6. Диагностика

| Симптом | Что делать |
|---|---|
| `3`, «нет URL/токена» | `scripts/jira auth` |
| `4`, HTTP 401 (Cloud) | Basic = email владельца токена + API token; токен не отозван |
| `4`, HTTP 401 (Server) | Bearer требует PAT (Jira 8.14+), не пароль; проверьте срок |
| `4`, HTTP 403 | Учётные данные верны, но нет прав/scopes |
| `0`, «Сетевая ошибка» | Проверьте URL, VPN, прокси; при прямом доступе `--no-proxy` |
| SSL-ошибка | Проверьте системные сертификаты и корпоративный прокси |
| Basic не работает | SSO/CAPTCHA могут запрещать пароль — используйте PAT |
| Windows: «jira не является внутренней или внешней командой» | Запускайте `scripts\jira.cmd`, а не `scripts\jira` |
| Windows: `Python 3 not found in PATH` | Установите Python 3 с python.org или запустите `py -3 scripts\jira ...` |
| Кракозябры в консоли Windows | Скрипт сам включает UTF-8; при старом `cmd` выполните `chcp 65001` |

Сервер за корпоративным прокси: по умолчанию скрипт уважает
`HTTPS_PROXY`/`NO_PROXY`. Флаг `--no-proxy` (или `JIRA_NO_PROXY=1`)
отключает прокси полностью.

## 7. Файлы скилла

| Путь | Назначение |
|---|---|
| `scripts/jira` | CLI: авторизация, чтение, запись, произвольный API (macOS/Linux) |
| `scripts/jira.cmd` | Лаунчер для Windows (`py -3` / `python`) |
| `references/auth.md` | Как получить API token (Cloud) и PAT (Server/DC), разбор ошибок |
| `references/api.md` | Полезные endpoints, поля, JQL-шпаргалка |
