# jira-skill

[![skills.sh](https://skills.sh/b/emaxe/jira-skill)](https://skills.sh/emaxe/jira-skill)

Универсальный скилл + CLI для Jira REST API v2. Работает с любой инсталляцией:
Jira Cloud (`https://<company>.atlassian.net`) и Jira Server / Data Center
(`https://jira.example.com`). Ничего не зашито под конкретную компанию —
URL и способ авторизации задаются при первом запуске.

Написан как скилл для AI-агента (OpenCode, Claude Code, CoDeX и любых
аналогичных), но `scripts/jira` — обычный самостоятельный CLI на Python 3,
которым можно пользоваться вручную и в скриптах.

## Возможности

- Проверка доступа и интерактивный мастер настройки (Cloud API token,
  Server/Data Center PAT или Basic).
- Чтение задач, JQL-поиск с пагинацией, комментарии, доступные переходы.
- Смена статуса, комментарии, создание и редактирование задач, проекты,
  поля, произвольный запрос к REST API.
- Запись — только по явной просьбе и после `--yes` (`JIRA_ALLOW_WRITE=1`
  для автоматизации).
- Кроссплатформенность: macOS, Linux, Windows.

## Установка

### Через skills.sh (одной командой)

```bash
# в текущий проект (OpenCode: .agents/skills/jira)
npx skills add emaxe/jira-skill

# глобально для OpenCode, без интерактивных вопросов
npx skills add emaxe/jira-skill --skill jira -g -a opencode -y

# другой агент (claude-code, codex, cursor, copilot, …)
npx skills add emaxe/jira-skill --skill jira -g -a claude-code
```

Нужен Node.js 22.20+. Полезное: `--list` — показать скиллы в репозитории,
`--all` — все скиллы всем агентам, `--copy` — копировать вместо symlink,
`--skill '*'` — все скиллы выбранному агенту. Список поддерживаемых агентов
и путей установки — в
[документации CLI](https://github.com/vercel-labs/skills/blob/main/docs/agents.md).

### Как скилл

Склонируйте репозиторий и скопируйте каталог `skills/jira` в папку скиллов
вашего агента:

```bash
git clone https://github.com/emaxe/jira-skill.git /tmp/jira-skill
cp -R /tmp/jira-skill/skills/jira ~/.config/opencode/skills/jira
```

Для проекта — в каталог скиллов агента, например `.agents/skills/jira`
(путь OpenCode). Содержимое каталога `skills/jira` — это и есть скилл:
`SKILL.md` описывает сценарии, `scripts/jira` исполняет.

### Как CLI

```bash
git clone https://github.com/emaxe/jira-skill.git
cd jira-skill
skills/jira/scripts/jira --version
```

Нужен Python 3.7+ (рекомендуется 3.9+), внешних зависимостей нет.

## Быстрый старт

```bash
# macOS / Linux
skills/jira/scripts/jira check    # 0 — доступ есть, 3 — не настроено, 4 — 401/403
skills/jira/scripts/jira auth     # мастер: URL, тип авторизации, токен

# Windows (cmd или PowerShell)
skills\jira\scripts\jira.cmd check
skills\jira\scripts\jira.cmd auth
```

Примеры работы:

```bash
scripts/jira get PROJ-123
scripts/jira search 'project = PROJ AND status != Done ORDER BY updated DESC'
scripts/jira comments PROJ-123
scripts/jira transitions PROJ-123
scripts/jira transition PROJ-123 "In Progress" --yes
scripts/jira comment PROJ-123 --text "Готово" --yes
scripts/jira create --project PROJ --type Task --summary "Заголовок" --yes
```

## Где хранится токен

Путь зависит от ОС (это пользовательские каталоги, а не каталог скилла):

| ОС | Файл |
|---|---|
| Windows | `%LOCALAPPDATA%\jira\config.json` |
| macOS | `~/Library/Application Support/jira/config.json` |
| Linux / прочие | `$XDG_CONFIG_HOME/jira/config.json`, иначе `~/.config/jira/config.json` |

- macOS/Linux: файл `0600`, каталог `0700`.
- Windows: `icacls` — наследование снято, доступ только у текущего
  пользователя (по SID). `%LOCALAPPDATA%` выбран вместо `%APPDATA%`,
  чтобы секрет не уезжал с роуминговым профилем.
- Переопределение: `--config PATH` → `JIRA_CONFIG` → `XDG_CONFIG_HOME` →
  путь ОС.
- Старый `~/.config/jira/config.json` читается и при следующем сохранении
  переносится в канонический путь.
- Переменные `JIRA_URL`, `JIRA_TOKEN`, `JIRA_EMAIL`/`JIRA_USER`,
  `JIRA_AUTH_TYPE` перекрывают файл (CI).

Проверить путь, источник и права: `scripts/jira config show`.
Токен никогда не выводится в лог.

## Структура

```
skills/jira/
├── SKILL.md            # инструкции для агента: команды, безопасность, диагностика
├── references/
│   ├── api.md          # endpoints, поля, JQL-шпаргалка
│   └── auth.md         # как получить API token / PAT, разбор ошибок
└── scripts/
    ├── jira            # CLI (macOS/Linux, она же — исходник для Windows)
    └── jira.cmd        # лаунчер Windows: py -3 / python
```

## Безопасность

Токен хранится только в файле с ограниченным доступом или приходит из
переменных окружения. Скилл не пишет токен в логи, не цитирует его и не
создаёт тестовые задачи для проверки связи — для этого достаточно
`scripts/jira check`.

## Лицензия

MIT, см. [LICENSE](LICENSE).
