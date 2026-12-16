# S2-03 · Сетевая защита: Packet Tracer, VLAN и ACL
Вариант: 3.2 · Код: SP-32 · ServicePro / Сервисный участок №2

## 1. Топология и адресация

Топология: R1 (1941) — SW1 (2960) — PC-ENG1, PC-ENG2, SRV; PC-GUEST подключён напрямую к R1 Gi0/1.
Trunk: SW1 Gi0/1 ↔ R1 Gi0/0, разрешены VLAN 50, 60.

| Устройство | Интерфейс | VLAN | IP / маска | Шлюз |
|---|---|---|---|---|
| PC-ENG1 | Fa0 ↔ SW1 Fa0/3 | 50 | 10.32.50.10/24 | 10.32.50.1 |
| PC-ENG2 | Fa0 ↔ SW1 Fa0/5 | 50 | 10.32.50.11/24 | 10.32.50.1 |
| SRV | Fa0 ↔ SW1 Fa0/7 | 60 | 10.32.60.10/24 | 10.32.60.1 |
| PC-GUEST | Fa0 ↔ R1 Gi0/1 | — | 10.32.70.10/24 | 10.32.70.1 |
| R1 | Gi0/0.50 | 50 | 10.32.50.1/24 | — |
| R1 | Gi0/0.60 | 60 | 10.32.60.1/24 | — |
| R1 | Gi0/1 | — | 10.32.70.1/24 | — |

На SRV включён HTTP (Services → HTTP → On).

## 2. VLAN и trunk (SW1)

- Fa0/3 — VLAN 50 (ENG)
- Fa0/5 — VLAN 50 (ENG)
- Fa0/7 — VLAN 60 (SRV)
- Gi0/1 — trunk, allowed VLAN 50, 60

## 3. Маршрутизация (R1)

- Gi0/0.50: encapsulation dot1Q 50, 10.32.50.1/24
- Gi0/0.60: encapsulation dot1Q 60, 10.32.60.1/24
- Gi0/1: 10.32.70.1/24
- `ip routing` включён.

## 4. ACL и политика

Размещение: extended ACL на входе (inbound) на R1 со стороны источника.

- `ENG_TO_SRV` — на `R1 Gi0/0.50 in`:
  - разрешить HTTP от 10.32.50.10 и 10.32.50.11 к 10.32.60.10;
  - запретить ping к 10.32.60.10;
  - запретить любой другой IP из VLAN 50 в серверную подсеть 10.32.60.0/24;
  - остальное разрешить (в т.ч. трафик внутри VLAN 50 между инженерами).
- `GUEST_IN` — на `R1 Gi0/1 in`:
  - разрешить ping только к своему шлюзу 10.32.70.1;
  - запретить любой IP в VLAN 50 и VLAN 60 (значит, запрещены HTTP/ping к SRV и ping к инженерам);
  - остальное разрешить.

ACL не stateful: обратные ответы HTTP от SRV к инженерам не блокируются, так как outbound ACL на Gi0/0.50 не применяется.

## 5. Проверки ДО ACL (фактические результаты)

| № | Проверка | Результат |
|---|---|---|
| 1 | PC-ENG1 → PC-ENG2 (10.32.50.11) ping | успешно, 4/4, TTL=128 |
| 2 | PC-ENG1 → шлюз VLAN 50 (10.32.50.1) ping | успешно, 4/4, TTL=255 |
| 3 | PC-ENG1 → шлюз VLAN 60 (10.32.60.1) ping | успешно, 4/4, TTL=255 |
| 4 | PC-ENG1 → SRV HTTP http://10.32.60.10 | страница открылась |
| 5 | PC-ENG2 → PC-ENG1 (10.32.50.10) ping | успешно, 4/4, TTL=128 |
| 6 | PC-ENG2 → шлюз VLAN 50 (10.32.50.1) ping | успешно, 4/4 |
| 7 | PC-ENG2 → шлюз VLAN 60 (10.32.60.1) ping | успешно, 4/4 |
| 8 | PC-ENG2 → SRV HTTP http://10.32.60.10 | страница открылась |
| 9 | PC-GUEST → PC-ENG2 (10.32.50.11) ping | успешно, 4/4, TTL=127 |
| 10 | PC-GUEST → PC-ENG1 (10.32.50.10) ping | успешно, 4/4, TTL=127 |
| 11 | PC-GUEST → SRV (10.32.60.10) ping | успешно, 4/4, TTL=127 |
| 12 | PC-GUEST → шлюз (10.32.70.1) ping | успешно, 4/4, TTL=255 |
| 13 | PC-GUEST → SRV HTTP http://10.32.60.10 | страница открылась |

## 6. Проверки ПОСЛЕ ACL (фактические результаты)

| № | Проверка | Результат |
|---|---|---|
| 1 | PC-ENG1 → SRV HTTP http://10.32.60.10 | страница открылась (разрешено) |
| 2 | PC-ENG1 → SRV (10.32.60.10) ping | 4/4 потеряно, Reply from 10.32.50.1: Destination host unreachable (запрещено) |
| 3 | PC-ENG1 → PC-ENG2 (10.32.50.11) ping | успешно, 4/4, TTL=128 (разрешено) |
| 4 | PC-ENG1 → 10.32.60.1 ping | 4/4 потеряно, Destination host unreachable (запрещено) |
| 5 | PC-GUEST → SRV (10.32.60.10) ping | 4/4 потеряно, Reply from 10.32.70.1: Destination host unreachable (запрещено) |
| 6 | PC-GUEST → PC-ENG1 (10.32.50.10) ping | 4/4 потеряно, Destination host unreachable (запрещено) |
| 7 | PC-GUEST → PC-ENG2 (10.32.50.11) ping | 4/4 потеряно, Destination host unreachable (запрещено) |
| 8 | PC-GUEST → шлюз (10.32.70.1) ping | успешно, 4/4, TTL=255 (разрешено) |
| 9 | PC-GUEST → SRV HTTP http://10.32.60.10 | страница не открывается (запрещено) |

Примечание: для PC-ENG2 действует тот же ACL `ENG_TO_SRV` (строка permit для 10.32.50.11 к 10.32.60.10 eq www + deny для остального в 10.32.60.0/24), политика симметрична ENG1.

## 7. Вывод show (фактические)

### SW1: show vlan brief
```text
VLAN Name                             Status    Ports
---- -------------------------------- --------- -------------------------------
1    default                          active    Fa0/1, Fa0/2, Fa0/4, Fa0/6
                                                Fa0/8, Fa0/9, Fa0/10, Fa0/11
                                                Fa0/12, Fa0/13, Fa0/14, Fa0/15
                                                Fa0/16, Fa0/17, Fa0/18, Fa0/19
                                                Fa0/20, Fa0/21, Fa0/22, Fa0/23
                                                Fa0/24, Gig0/2
50   ENG                              active    Fa0/3, Fa0/5
60   SRV                              active    Fa0/7
1002 fddi-default                     active
1003 token-ring-default               active
1004 fddinet-default                  active
1005 trnet-default                    active