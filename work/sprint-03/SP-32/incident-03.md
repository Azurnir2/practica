# INC-03 · Отчёт команды
 ServicePro / вариант 3.2 (SP-32) / `sprint-03/incident-03` / 23.12.2026

Доверенный источник и полный ID коммита: `$HOME/INC-03-trusted` (`/home/vscode/INC-03-trusted`), `commit.txt`: `39c4a62b8afea75989943889ae79ea3797597808`

## 1. HTTP при работающей БД

| Метод и путь | До: время, статус, существенный ответ | После: время, статус, существенный ответ |
|---|---|---|
| GET /api/health | 07:34:30 GMT, 200 OK, `{"status":"ok","database":"connected","service":"pm01-tickets"}` | 07:41:40 GMT, 200 OK, `{"status":"ok","database":"connected","service":"pm01-tickets"}` |
| GET /api/tickets | 07:34:44 GMT, 200 OK, `{"count":3,"tickets":[...]}` | 07:41:50 GMT, 200 OK, `{"count":3,"tickets":[...]}` |
| GET /s3-audit/ | 07:35:13 GMT, 200 OK, HTML `<title>Index of /s3-audit/</title>` со списком файлов | 07:41:58 GMT, 403 Forbidden, `<title>403 Forbidden</title>` |
| GET /s3-audit/sample.txt | 07:35:26 GMT, 200 OK, `Synthetic training document. No confidential data.` (51 байт) | 07:42:06 GMT, 200 OK, `Synthetic training document. No confidential data.` (51 байт) |

## 2. Независимая диагностика БД

| Этап | Состояние db и подтверждение | Health | Tickets |
|---|---|---|---|
| До, доступна | `pm01-lab-db-1`: `Up (healthy)` | 200 OK, `"database":"connected"` | 200 OK, `count: 3` |
| До, остановлена | `docker compose stop db`; `pm01-lab-db-1`: `Exited (0)` | 07:36:12 GMT, 200 OK, `{"status":"ok","database":"connected","service":"pm01-tickets"}` (недостоверный ответ) | 07:36:19 GMT, 500 Internal Server Error, `{"error":"Ошибка сервера"}` |
| До, восстановлена | `docker compose up -d db`; `pg_isready`: `/run/postgresql:5432 - accepting connections`; `db`: `Up (healthy)` | 07:36:52 GMT, 200 OK, `"database":"connected"` | 07:36:59 GMT, 200 OK, `count: 3` |
| После, доступна | `pm01-lab-db-1`: `Up (healthy)` | 07:41:40 GMT, 200 OK, `"database":"connected"` | 07:41:50 GMT, 200 OK, `count: 3` |
| После, остановлена | Контейнер `db` остановлен (`docker compose stop db`) | 07:44:06 GMT, 500 Internal Server Error, `{"error":"Ошибка сервера"}` | 07:44:06 GMT, 500 Internal Server Error, `{"error":"Ошибка сервера"}` |
| После, восстановлена | `docker compose up -d db`; `pg_isready`: accepting connections | 07:44:30 GMT, 200 OK, `"database":"connected"` | 07:44:30 GMT, 200 OK, `count: 3` |

## 3. Журнал

Время/интервалы и команды поиска:
- До: `START=07:33:14 GMT` (`2026-12-23T07:33:14Z`); `docker compose logs --no-color --timestamps --since "$START" nginx 2>&1 | tee /tmp/nginx_before.log`; фильтр `grep -E 'GET /(api/health|api/tickets|s3-audit/|s3-audit/sample\.txt)'`.
- После: `START2=07:40:39 GMT` (`2026-12-23T07:40:39Z`, после `nginx -s reload`); та же команда.

Положительный контроль: запрос `/api/health` зарегистрирован в access-журнале до (`07:34:30 +0000`, 200, 74) и после (`07:41:40 +0000`, 200, 74).

Фактические записи до исправления:
```text
[23/Dec/2026:07:34:30 +0000] "GET /api/health HTTP/1.1" 200 74 "-" "curl/8.5.0" "-"
[23/Dec/2026:07:34:44 +0000] "GET /api/tickets HTTP/1.1" 200 743 "-" "curl/8.5.0" "-"
```
Запросы `/s3-audit/` (07:35:13) и `/s3-audit/sample.txt` (07:35:26) в access-журнале отсутствуют.

Фактические записи после исправления:
```text
[23/Dec/2026:07:41:40 +0000] "GET /api/health HTTP/1.1" 200 74 "-" "curl/8.5.0" "-"
[23/Dec/2026:07:41:50 +0000] "GET /api/tickets HTTP/1.1" 200 743 "-" "curl/8.5.0" "-"
[23/Dec/2026:07:41:58 +0000] "GET /s3-audit/ HTTP/1.1" 403 153 "-" "curl/8.5.0" "-"
[23/Dec/2026:07:42:06 +0000] "GET /s3-audit/sample.txt HTTP/1.1" 200 51 "-" "curl/8.5.0" "-"
```
Также error-журнал после восстановления фиксирует: `directory index of "/usr/share/nginx/html/s3-audit/" is forbidden`.

Вывод: до восстановления обращения к `/s3-audit/` и `/s3-audit/sample.txt` не регистрировались из-за `access_log off;` в `location /s3-audit/`; после восстановления регистрируются все четыре пути, контрольный `/api/health` виден в обоих интервалах.

## 4. Целостность

Доверенный источник: `$HOME/INC-03-trusted`, `commit.txt` = `39c4a62b8afea75989943889ae79ea3797597808`.

До исправления:
```text
sha256sum -c checksums.sha256:
nginx/default.conf: OK
compose.yaml: OK
app/server.mjs: OK

sha256sum -c "$trusted/checksums.sha256":
nginx/default.conf: FAILED
compose.yaml: OK
app/server.mjs: FAILED
sha256sum: WARNING: 2 computed checksums did NOT match
```
Сравнение списков `diff -u "$trusted/checksums.sha256" checksums.sha256`:
```diff
-534d26536042448b96a5cc46b81ac2bb266e06806803204397123deb7b349a43  nginx/default.conf
+4c08bdf457f6b3bfcf84558eb5acb86549f1bb2debd15566f3670b6d4ce19f6b  nginx/default.conf
 3c0c357ce4254a2668ccd20acf9c173d9a927e2b3daa80a13d87a604a1da92f0  compose.yaml
-abeac1174e051ae7de4737973384922e89d0a4548ff854c53e7bed8107ddd05a  app/server.mjs
+ae1686c93eda8a6c5176930d7a84765c933dedd154eb4bf173e182c1b22cf306  app/server.mjs
```
Сравнение файлов:
```diff
diff -u "$trusted/nginx/default.conf" nginx/default.conf
     location /s3-audit/ {
-        autoindex off;
-        access_log /var/log/nginx/access.log;
+        autoindex on;
+        access_log off;
     }

diff -u "$trusted/app/server.mjs" app/server.mjs
     if (req.method === 'GET' && path === '/api/health') {
-      await pool.query('SELECT 1');
       return reply(res,200,{status:'ok',database:'connected',service:'pm01-tickets'});
     }
```

После исправления:
```text
sha256sum -c checksums.sha256:
nginx/default.conf: OK
compose.yaml: OK
app/server.mjs: OK

sha256sum -c "$trusted/checksums.sha256":
nginx/default.conf: OK
compose.yaml: OK
app/server.mjs: OK

diff -u "$trusted/checksums.sha256" checksums.sha256:
LISTS_MATCH
```

## 5. Причины, последствия и восстановление

Выявленные расхождения и их связь с наблюдениями:
1. В `nginx/default.conf` в `location /s3-audit/` изменены `autoindex off` → `autoindex on` и `access_log /var/log/nginx/access.log` → `access_log off`. Последствия: каталог `/s3-audit/` отдавал листинг (200 вместо 403), а запросы к `/s3-audit/` и `/s3-audit/sample.txt` не попадали в access-журнал.
2. В `app/server.mjs` в обработчике `/api/health` удалена строка `await pool.query('SELECT 1');`. Последствие: при остановленной БД `/api/health` продолжал возвращать 200 и `"database":"connected"`, тогда как `/api/tickets` возвращал 500.
3. Локальный `checksums.sha256` был пересчитан под изменённые файлы (локальная проверка давала OK), но независимая проверка по `$HOME/INC-03-trusted/checksums.sha256` выявила расхождения по `nginx/default.conf` и `app/server.mjs`.

Согласованные изменения и применение:
- файлы `nginx/default.conf`, `app/server.mjs`, `checksums.sha256` восстановлены из `$HOME/INC-03-trusted`;
- `docker compose exec nginx nginx -t`: `syntax is ok`, `test is successful`;
- `node --check app/server.mjs`: успешно;
- выполнены `docker compose up -d --build --no-deps app` и `docker compose exec nginx nginx -s reload`.

Итоговые проверки и состояние БД/данных:
- все 4 HTTP-запроса соответствуют требованиям;
- при остановленной БД `/api/health` возвращает 500 и не сообщает об установленном соединении;
- access-журнал фиксирует обращения к `/api/health`, `/api/tickets`, `/s3-audit/`, `/s3-audit/sample.txt`;
- локальный и независимый списки хешей совпадают;
- контейнеры: `app` — `Up`, `db` — `Up (healthy)`, `nginx` — `Up`; тома и данные не затронуты.

Ссылка на коммит исправления: `<вставить hash коммита restoration в sprint-03/incident-03>`

## 6. Вклад участников

| Участник / код | Роль | Конкретный вклад и доказательство |
|---|---|---|
| SP-32 (вариант 3.2) | Анализ журналов | Согласовано время HTTP-запросов, сняты и сопоставлены access-логи Nginx до и после восстановления. Подтверждён положительный контроль по `/api/health` в обоих интервалах, зафиксировано отсутствие записей `/s3-audit/` и `/s3-audit/sample.txt` до исправления и их регистрация после. |
