# S2-02 · Вариант 3.2 · ServicePro / Сервисный участок №2

- Код варианта: **SP-32**
- Схема: **s2_sp**
- Таблица: **s2_sp.work_orders**
- Поля: `id`, `unit_code`, `equipment`, `work_type`, `status`
- Роли: `s2_reader`, `s2_editor`

## Итоговая матрица

| Субъект | USAGE на схему `s2_sp` | SELECT | INSERT | UPDATE | DELETE |
|---|---:|---:|---:|---:|---:|
| `s2_reader` | да | да | нет | нет | нет |
| `s2_editor` | да | да | да | да | нет |

`GRANT ALL` не использовался. `public.tickets`, `labuser` и `PUBLIC` не изменялись.
Роли созданы/приведены как `NOLOGIN`, `NOSUPERUSER`, `NOCREATEDB`, `NOCREATEROLE`, `NOINHERIT`, `NOREPLICATION`, `NOBYPASSRLS`.


## Результаты проверки привилегий

Проверка `pg_roles`:
У обеих ролей `rolsuper`, `rolcreatedb`, `rolcreaterole`, `rolcanlogin`, `rolbypassrls`, `rolinherit` имеют значение `f` (false).
![](assets/2.png "")

![](assets/1.png "")

![](assets/3.png "")

![](assets/4.png "")

![](assets/5.png "")

![](assets/6.png "")

![](assets/7.png "")