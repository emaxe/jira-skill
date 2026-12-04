# Jira REST API v2: endpoints, поля, JQL

Базовый URL: `<jira-url>/rest/api/2`. Авторизация: `Authorization: Bearer`
(PAT) или `Authorization: Basic base64(email:token)` (Cloud).
Ответы — JSON, ошибки — `errorMessages` и/или `errors`.

## Полезные endpoints

| Метод | Путь | Назначение |
|---|---|---|
| GET | `/myself` | текущий пользователь, проверка токена |
| GET | `/serverInfo` | версия и тип инсталляции (Cloud/Server) |
| GET | `/issue/{key}` | задача |
| GET | `/search?jql=...` | поиск (v3: `/search/jql`, токен пагинации) |
| GET | `/issue/{key}/comment` | комментарии |
| GET | `/issue/{key}/transitions` | доступные переходы |
| POST | `/issue/{key}/transitions` | выполнить переход |
| POST | `/issue/{key}/comment` | добавить комментарий |
| POST | `/issue` | создать задачу |
| PUT | `/issue/{key}` | изменить задачу |
| GET | `/project` | проекты |
| GET | `/field` | поля, включая custom (`customfield_10001`) |

## Параметры задачи

- `fields=key,summary,status` — какие поля вернуть (меньше трафика).
- `expand=renderedFields` — HTML-представление `description` и комментариев.
- `expand=changelog` — история изменений.

Поля-объекты: `status.name`, `assignee.displayName`, `priority.name`,
`issuetype.name`, `project.key`, `parent.key`. Пользователи в Cloud
идентифицируются `accountId`, в Server — `name`/`key`.

## Пагинация

- v2: `startAt`, `maxResults` (обычно до 100), в ответе `total`.
- v3 `/search/jql`: `nextPageToken` и `isLast`; `total` может отсутствовать.
- Скрипт `scripts/jira search` сам выбирает рабочий вариант и листает
  страницы при `--all`.

## JQL-шпаргалка

```jql
project = PROJ AND status != Done
assignee = currentUser() AND resolution = Unresolved
reporter = "user@example.com" ORDER BY created DESC
created >= -7d
updated >= "2026-01-01" AND updated <= "2026-02-01"
labels IN (backend, urgent)
text ~ "оплата"                 -- полнотекстовый поиск
summary ~ "деплой*"
parent = PROJ-100
"Epic Link" = PROJ-50          -- зависит от схемы
sprint IN openSprints()        -- Jira Software
project IN projectsLeadByUser()
```

Операторы: `=`, `!=`, `~` (содержит), `IN`, `NOT IN`, `IS EMPTY`,
`IS NOT EMPTY`, сравнения `>`, `>=`, `<`, `<=`. Функции: `currentUser()`,
`openSprints()`, `startOfWeek()`, `now()`, `-7d`, `4h`.

JQL чувствителен к кавычкам: значения с пробелами и зарезервированные
слова — в двойных кавычках. `ORDER BY` — в конце.

## Переходы (transitions)

Перед сменой статуса читайте `/issue/{key}/transitions` — набор зависит от
текущего статуса, прав и workflow. Тело запроса:

```json
{
  "transition": {"id": "31"},
  "update": {"comment": [{"add": {"body": "Комментарий"}}]}
}
```

Имя статуса и имя перехода могут различаться; скрипт сопоставляет оба.

## Комментарии

```json
{"body": "Текст"}
```

В Cloud API v3 тело комментария и `description` — ADF (JSON-документ), в
v2 обычно принимается строка. Для форматирования в v2 используйте wiki
разметку (`h2.`, `*жирный*`, `{code}...{code}`).

## Создание задачи

```json
{
  "fields": {
    "project": {"key": "PROJ"},
    "issuetype": {"name": "Task"},
    "summary": "Заголовок",
    "description": "Описание",
    "priority": {"name": "High"},
    "labels": ["backend"]
  }
}
```

Обязательные поля зависят от схемы проекта и типа задачи. Если Jira
отвечает `errors: {"customfield_...": "..."}`, добавьте поле через
`--field` или `--json`.

## Ограничения и советы

- Не делайте `GET /issue/{key}` без `fields` на задачах с огромным
  описанием и вложениями — ответ большой.
- Для массовых изменений лучше JQL + точечные вызовы, а не полный дамп.
- Учитывайте rate limit Cloud: при 429 делайте паузу и повторяйте.
- Дата/время — ISO 8601; часовой пояс зависит от настроек Jira.
