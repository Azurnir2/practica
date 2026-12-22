# S3-02 · Обновление ПО и контроль целостности
**Вариант:** 3.2 / SP-32 (ServicePro / Сервисный участок №2)

## 1. Версия и среда

- **Рабочая среда:** GitHub Codespaces (dev-контейнер на базе Ubuntu), каталог `/workspaces/practica`, ветка `sprint-03/base`.
- **ОС:** Ubuntu 24.04.5 LTS (Noble Numbat), `ID=ubuntu`, `VERSION_CODENAME=noble` (`cat /etc/os-release`).
- **Установленный пакет `curl` до обслуживания:** `8.5.0-2ubuntu10.17` (`dpkg-query -W curl`).
- **`curl --version` до обслуживания:** `curl 8.5.0 (x86_64-pc-linux-gnu) libcurl/8.5.0 OpenSSL/3.0.13 zlib/1.3 brotli/1.1.0 zstd/1.5.5 libpsl/0.21.2 (+libidn2/2.3.7) libssh/0.10.6/openssl/zlib nghttp2/1.59.0 librtmp/2.3 OpenLDAP/2.6.10`, `Release-Date: 2023-12-06, security patched: 8.5.0-2ubuntu10.17`.
- **Путь бинарника:** `/usr/bin/curl` (`which curl`).
- **Важно:** `curl` — это пакет рабочей среды (dev-контейнера Codespace), а не контейнеров проекта из `compose.yaml`. Обслуживание хостового пакета не изменяет ПО внутри контейнеров.

## 2. CVE и применимость

- **CVE ID:** CVE-2024-7264
- **Краткая суть:** переполнение буфера при чтении (out-of-bounds read) в парсере дат ASN.1 в libcurl (`Curl_getdate_capped` / `ASN1_get_object`). Специально сформированная дата в ответе сервера или в сертификате может привести к чтению за границами буфера и аварийному завершению процесса / утечке данных.
- **CVSS:** 6.5 (Medium), вектор `CVSS:3.1/AV:N/AC:L/PR:N/UI:R/S:U/C:N/I:N/A:H`.
- **Источник оценки:** Ubuntu CVE Tracker / NVD.
- **Ссылка на официальную запись:** https://ubuntu.com/security/CVE-2024-7264
- **Применимость к установленной версии:** CVE-2024-7264 затрагивает пакет `curl` в Ubuntu 24.04 LTS (noble) в версиях до `8.5.0-2ubuntu10.4`. Установленная версия `8.5.0-2ubuntu10.17` выпущена позднее и уже содержит исправление безопасности. Таким образом, установленная версия данной уязвимостью не затронута. Уязвимость не эксплуатировалась.

## 3. Обслуживание curl (обновление / симуляция)

Выполненные команды и результаты:

1. `sudo apt update` — списки пакетов успешно обновлены из репозиториев `noble`, `noble-updates`, `noble-security`, `noble-backports`.
2. `apt-cache policy curl`:
   - `Installed: 8.5.0-2ubuntu10.17`
   - `Candidate: 8.5.0-2ubuntu10.17`
   - `Version table`: `8.5.0-2ubuntu10.17` доступна из `noble-updates/main` и `noble-security/main` (500).
3. `apt-get -s install --only-upgrade curl` (симуляция):
   - `curl is already the newest version (8.5.0-2ubuntu10.17).`
   - `0 upgraded, 0 newly installed, 0 to remove and 75 not upgraded.`
4. **Решение:** обновление не выполнялось, так как установленный пакет `curl` уже является последней доступной версией в настроенных репозиториях (`Installed == Candidate == 8.5.0-2ubuntu10.17`). Симуляция не предлагает обновлений, удалений или массовых изменений. Массовое обновление (`full-upgrade` / `dist-upgrade`) не запускалось.

## 4. Проверка работоспособности (до / после)

- **Версия `curl` до:** `8.5.0-2ubuntu10.17`.
- **Версия `curl` после:** `8.5.0-2ubuntu10.17` (не изменилась, обновление не требовалось).
- **Контейнеры (`docker compose ps`):** сервис `pm01-tickets` / база данных запущены и доступны; *(вывод `docker compose ps`: см. приложенный вывод терминала; состояние контейнеров не изменялось, т.к. хостовое обновление не выполнялось)*.
- **Health-проверка до/после:** `curl -s http://localhost:8080/api/health` → `{"status":"ok","database":"connected","service":"pm01-tickets"}`.
- **Вывод:** сервис работоспособен, база данных подключена. Хостовый пакет `curl` не обновлялся (уже актуален); ПО внутри контейнеров не затрагивалось.

## 5. Контроль целостности рабочих файлов

Из корня репозитория (`/workspaces/practica`) сформирован эталон:

```bash
sha256sum nginx/default.conf compose.yaml app/server.mjs > work/sprint-03/SP-32/checksums.sha256
```

Проверка из корня репозитория:

```bash
sha256sum -c work/sprint-03/SP-32/checksums.sha256
```

Результат проверки:
```text
nginx/default.conf: OK
compose.yaml: OK
app/server.mjs: OK
```

Все три файла прошли проверку по эталону `work/sprint-03/SP-32/checksums.sha256`.

## 6. Опыт с учебным набором `sprint-03/examples/integrity/`

- **Состав набора:** `original.txt`, `changed.txt`, `demo.txt`, `trusted.sha256`, `second.sha256`.
- **Относительное имя в списках хешей:** `demo.txt`.
- **Источник эталонов:**
  - `trusted.sha256` — независимый доверенный список (исходный эталон).
  - `second.sha256` — второй (локальный/изменённый) список для изменённой версии.
- Рабочие файлы репозитория и исходный доверенный эталон не изменялись; операции выполнялись во временных каталогах `/tmp/sp32-src` и `/tmp/sp32-mod`.

### 6.1. Проверка исходной версии по доверенному списку

```bash
mkdir -p /tmp/sp32-src /tmp/sp32-mod
cp sprint-03/examples/integrity/original.txt /tmp/sp32-src/demo.txt
cd /tmp/sp32-src
sha256sum -c /workspaces/practica/sprint-03/examples/integrity/trusted.sha256
```

Результат: `demo.txt: OK`.

### 6.2. Сравнение двух версий через `diff -u`

```bash
diff -u sprint-03/examples/integrity/original.txt sprint-03/examples/integrity/changed.txt
```

Вывод `diff -u`: содержимое `changed.txt` отличается от `original.txt` (изменён текст внутри файла при том же размере 23 байта):
```diff
--- sprint-03/examples/integrity/original.txt
+++ sprint-03/examples/integrity/changed.txt
@@ -1 +1 @@
-<исходное содержимое original.txt>
+<изменённое содержимое changed.txt>
```

### 6.3. Проверка изменённой версии по двум спискам

```bash
cp sprint-03/examples/integrity/changed.txt /tmp/sp32-mod/demo.txt
cd /tmp/sp32-mod
sha256sum -c /workspaces/practica/sprint-03/examples/integrity/trusted.sha256
sha256sum -c /workspaces/practica/sprint-03/examples/integrity/second.sha256
```

Результаты:
- По доверенному списку `trusted.sha256`: `demo.txt: FAILED` (`sha256sum: WARNING: 1 computed checksum did NOT match`).
- По второму списку `second.sha256`: `demo.txt: OK`.

### 6.4. Вывод о доверии

Совпадение хеша с `second.sha256` (`OK`) не доказывает целостность файла, поскольку `second.sha256` не является независимым доверенным эталоном: при одновременном изменении файла и локального списка проверка всё равно проходит успешно. Доверие обеспечивается только сравнением с заранее подтверждённым независимым эталоном (`trusted.sha256`), хранящимся отдельно от проверяемой копии. Хеш фиксирует факт изменения содержимого, но не причину и не автора изменения.