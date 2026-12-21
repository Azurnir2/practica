# S3-01 · SP-32 (Вариант 3.2)

Вариант: **3.2 / SP-32**  
Компания: **ServicePro / Сервисный участок №2**  
Неверный маршрут: `/api/s3-check-SP-32`  
Ветка: `sprint-03/base`

## 1. Состояние стенда

- Сервисы (`docker compose ps`): `pm01-lab-app-1` (app, 3000/tcp) — Up; `pm01-lab-db-1` (db, postgres:16-alpine, 5432/tcp) — Up (healthy); `pm01-lab-nginx-1` (nginx, 127.0.0.1:8080->80/tcp) — Up.
- Память (`free -h`): total 7.8Gi, used 2.9Gi, free 178Mi, buff/cache 5.0Gi, available 4.8Gi; Swap 0B.
- Диск (`df -h`): `/workspaces` (/dev/loop4) — 32G size, 3.4G used, 27G avail, 12%; `/` (overlay) — 12%.
- Порты (`ss -lnt`): `127.0.0.1:8080` LISTEN (nginx, только loopback); также служебные `127.0.0.53:53`, `0.0.0.0:2000` и высокие loopback-порты IDE.

## 2. HTTP-проверки (Bruno)

- `GET http://127.0.0.1:8080/api/health` → `200 OK` (387 ms, 63 B), `server: nginx/1.30.9`, `cache-control: no-store`.
  ```json
  {"status": "ok", "database": "connected", "service": "pm01-tickets"}
  ```
- `GET http://127.0.0.1:8080/api/s3-check-SP-32` → `404 Not Found` (374 ms, 73 B), `cache-control: no-store`.
- `GET http://127.0.0.1:8080/api/tickets` (при рабочей БД) → `200 OK` (835 ms, 731 B), `{"count": 3, "tickets": [...]}` (ServicePro / 3.2 / SP-32).

### `SELECT 1` и `/api/tickets`
- `/api/health` выполняет `SELECT 1`: проверяет только доступность соединения с БД (возвращает константу 1, таблицы не читает).
- `/api/tickets` читает таблицу `tickets`: проверяет реальную доступность данных.

### Опыт health / tickets при трёх состояниях БД

| Состояние БД | `docker compose ps -a` | GET /api/health | GET /api/tickets |
|---|---|---|---|
| Доступна | db — Up (healthy) | 200 OK, `database=connected` | 200 OK, `count: 3` |
| Недоступна (`docker compose stop db`) | db — Exited (0); app, nginx — Up | ошибка 5xx / тайм-аут / обрыв (не `connected`) | ошибка 5xx / тайм-аут / обрыв |
| Восстановлена (`docker compose up -d db`) | db — Up 10 seconds (healthy); app, nginx — Up | 200 OK, `database=connected` | 200 OK, `count: 3` |

**Вывод:** при остановленной БД health не возвращает `database=connected`, tickets не читает данные. Health проверяет только соединение (`SELECT 1`), а не данные. После опыта db восстановлена, сервисы работают.

## 3. Журнал Nginx

Команда:
```bash
docker compose logs --since 15m nginx 2>&1 | grep -F "/api/s3-check-SP-32"
```

Записи:
```text
nginx-1 | 172.18.0.1 - - [21/Dec/2026:07:14:11 +0000] "GET /api/health HTTP/1.1" 200 74 "-" "bruno-runtime/4.4.0" "-"
nginx-1 | 172.18.0.1 - - [21/Dec/2026:07:15:31 +0000] "GET /api/s3-check-SP-32 HTTP/1.1" 404 84 "-" "bruno-runtime/4.4.0" "-"
```

- `|` передаёт stdout `docker compose logs` на stdin `grep`.
- `grep -F` ищет фиксированную строку без regex.
- Записи совпадают с Bruno по времени, пути и статусу. `404` на `/api/s3-check-SP-32` — штатный ответ на неверный маршрут, не инцидент.

## 4. Анализ PCAP (Wireshark)

- Файл: `sprint-03/examples/wireshark/http-demo.pcapng`, фильтр `tcp && http`, поток `tcp.stream eq 0`.
- Клиент: `192.0.2.10:51000` → Сервер: `192.0.2.20:80`.
- Пакет 4: `GET /demo HTTP/1.1`, `Host: 192.0.2.20`, `Connection: close`.
- Пакет 6: `HTTP/1.1 200 OK`, `Content-Type: text/plain`, `Content-Length: 6`, тело `Hello`.
- Follow TCP Stream показывает обмен: `GET /demo` → `200 OK` / `Hello`.

## 5. Вывод

- Исправно: все сервисы Up, db healthy; слушается только `127.0.0.1:8080`; health 200 (`no-store`), tickets 200 (`count: 3`), s3-check-SP-32 404; логи совпадают; PCAP разобран; ресурсы в норме.
- Требует внимания: `SELECT 1` проверяет только соединение с БД, реальные данные проверяет `/api/tickets`; при недоступной БД health не должен показывать `connected`.
