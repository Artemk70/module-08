# Module 08. CI/CD для dummy_exporter

Репозиторий содержит решения упражнений модуля 8:

- `cicd-comparison.md` — сравнение Jenkins, GitLab CI, GitHub Actions и TeamCity;
- `Dockerfile` и `config.yml` — контейнерный образ `dummy_exporter` с тестовыми метриками;
- `.gitlab-ci.yml` — pipeline для проверки, сборки, публикации, сканирования и тестирования образа;
- `.dockerignore` — исключения для контекста Docker-сборки.

## Приложение

Образ создаётся на основе `kobtea/dummy_exporter:0.0.3`. В него добавляется `config.yml` с метриками:

- `dummy_ci_requests`;
- `dummy_ci_random_value`.

Приложение слушает порт `9510`, метрики доступны по пути `/metrics`. Контейнер запускается от непривилегированного пользователя `65534:65534` и содержит `HEALTHCHECK`.

## Pipeline

| Стадия | Job | Назначение |
|---|---|---|
| `lint` | `lint-dockerfile` | Проверяет `Dockerfile` с помощью Hadolint. |
| `build` | `build-image` | Авторизуется в GitLab Container Registry, собирает образ, публикует теги и обновляет кеш `buildcache`. |
| `test-image` | `scan-image` | Сканирует опубликованный образ Trivy и сохраняет отчёт `trivy-report.txt`. |
| `test-image` | `test-image` | Загружает образ из Registry, запускает контейнер и проверяет HTTP endpoint и ожидаемые метрики. Результат сохраняется в `metrics.txt`. |
| `deploy` | `deploy` | Эмулирует развёртывание сообщением в консоль. Запускается вручную и доступен только в `main`. |

Trivy работает в информационном режиме (`--exit-code 0`): уязвимости фиксируются в отчёте, но известные уязвимости старого базового образа не делают учебный pipeline неуспешным.

## Правила запуска и теги

Pipeline создаётся для веток и Merge Request. Повторный branch pipeline отключается, если для ветки уже открыт Merge Request.

| Событие | Публикуемые теги | `latest` | `deploy` |
|---|---|---|---|
| Коммит в `main` | `$CI_COMMIT_SHA`, `latest`, `buildcache` | Да | Ручной |
| Коммит в другую ветку без открытого MR | `$CI_COMMIT_SHA`, `$CI_COMMIT_SHORT_SHA`, `buildcache` | Нет | Недоступен |
| Merge Request | `$CI_COMMIT_SHA`, `$CI_COMMIT_SHORT_SHA`, `buildcache` | Нет | Недоступен |

Полный SHA однозначно идентифицирует каждую сборку, короткий SHA используется для веток и MR, а `latest` публикуется только после попадания коммита в `main`.

## Переменные и секреты

Используются только предопределённые переменные GitLab:

- `CI_REGISTRY`, `CI_REGISTRY_USER`, `CI_REGISTRY_PASSWORD` — доступ к Container Registry;
- `CI_REGISTRY_IMAGE` — базовый путь образа текущего проекта;
- `CI_COMMIT_SHA`, `CI_COMMIT_SHORT_SHA` — теги образов;
- `CI_COMMIT_BRANCH`, `CI_DEFAULT_BRANCH` — определение основной ветки;
- `CI_PIPELINE_SOURCE`, `CI_OPEN_MERGE_REQUESTS` — правила запуска pipeline.

Логины, пароли и токены в коде не сохраняются. Авторизация Docker выполняется через `--password-stdin`. Дополнительные CI/CD Variables для Registry не требуются.

## Требования инфраструктуры

- В проекте должен быть включён **GitLab Container Registry**.
- Runner должен поддерживать Docker-in-Docker и privileged mode для сервиса `docker:27.5.1-dind`.
- На GitLab.com можно использовать shared runners, если они включены и доступны проекту.

## Локальная проверка

```bash
# Собирает локальный образ из Dockerfile.
docker build --tag dummy-exporter:local .

# Запускает контейнер и публикует порт приложения на localhost.
docker run --detach --rm --name dummy-exporter-local --publish 127.0.0.1:9510:9510 dummy-exporter:local

# Запрашивает метрики и проверяет, что приложение отвечает.
curl --fail --silent http://127.0.0.1:9510/metrics

# Останавливает и автоматически удаляет локальный тестовый контейнер.
docker stop dummy-exporter-local

```

## Публикация изменений

Изменения упражнения оформляются отдельными коммитами в ветке `exercise-2-dummy-exporter-ci` и попадают в `main` через Merge Request.
До merge должны успешно завершиться `lint-dockerfile`, `build-image`, `scan-image` и `test-image`.
