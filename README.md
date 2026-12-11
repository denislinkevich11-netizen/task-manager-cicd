# task-manager-cicd

Учебное REST-приложение для лабораторной работы по непрерывной интеграции
(Java 21, Spring Boot 3.5.16, Apache Maven).

## Назначение

Приложение управляет задачами: создаёт, читает, фильтрует по приоритету,
изменяет статус и приоритет, удаляет задачи. Данные хранятся в оперативной
памяти, внешняя база данных не используется.

REST API:

| Метод | Путь | Назначение |
|---|---|---|
| GET | `/api/tasks[?priority=...]` | Список задач или фильтр по приоритету |
| GET | `/api/tasks/{id}` | Задача по идентификатору |
| POST | `/api/tasks` | Создание задачи (по умолчанию NORMAL) |
| PATCH | `/api/tasks/{id}/status` | Изменение статуса |
| PATCH | `/api/tasks/{id}/priority` | Изменение приоритета |
| DELETE | `/api/tasks/{id}` | Удаление задачи |

## Сборка и тесты

```powershell
mvn -B -ntp clean verify
```

Команда выполняет:

- компиляцию 13 основных классов;
- 14 модульных тестов `TaskServiceTest` (Maven Surefire);
- 11 интеграционных тестов `TaskControllerIT` (Maven Failsafe);
- формирование отчёта JaCoCo;
- проверку минимального покрытия строк 80 % (JaCoCo Check);
- упаковку исполняемого JAR `target/task-manager-cicd-1.0.0.jar`.

## Индивидуальное задание, вариант 7

### Часть 1. Jenkins: минимальное покрытие кода

В `pom.xml` настроен `jacoco-maven-plugin`:

- `prepare-agent` записывает данные в `target/jacoco.exec`;
- `report` формирует HTML-отчёт;
- `check` на фазе `verify` проверяет покрытие строк не ниже
  `${jacoco.line.coverage}` (по умолчанию `0.80`).

В `Jenkinsfile` добавлен этап `Coverage Gate`, который печатает метрики и
повторно выполняет `jacoco:check`.

Проверка положительного сценария:

```powershell
mvn -B -ntp clean verify -Djacoco.line.coverage=0.80
```

Проверка отрицательного сценария:

```powershell
mvn -B -ntp clean verify -Djacoco.line.coverage=0.99
```

Во втором случае Maven завершает сборку ошибкой `Rule violated ...`, а
Jenkins фиксирует статус `FAILURE`.

### Часть 2. GitHub Actions: диагностический артефакт при ошибке

В `.github/workflows/ci.yml` добавлены шаги:

- `Collect failure diagnostics` (`if: failure()`) — запускает
  `scripts/collect-diagnostics.ps1`;
- `Upload failure diagnostics` (`if: failure()`) — публикует артефакт
  `test-failure-diagnostics`.

В артефакт входят журнал Maven, XML-отчёты Surefire/Failsafe, отчёт JaCoCo,
сведения об окружении и список упавших тестов.

## Jenkins

Требования:

- Jenkins с меткой агента `windows-java21-agent`;
- Java 21 и Maven 3.10.0 в окружении агента;
- плагины Pipeline, Git, JUnit, JaCoCo, HTML Publisher, Timestamper.

Задание типа Pipeline script from SCM указывает на этот репозиторий, ветку
`main` и файл `Jenkinsfile`. Для первого запуска базового примера используется
`Jenkinsfile.base`.

## GitHub Actions

Workflow `Java Application CI` запускается при `push` в `main` и
`feature/**`, при `pull_request` в `main`, а также вручную через
`workflow_dispatch`. Используется `windows-latest`, JDK 21 Temurin и
кеширование Maven.
