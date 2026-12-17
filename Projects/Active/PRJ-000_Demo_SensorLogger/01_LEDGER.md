---
id: PRJ-000-LEDGER
title: PRJ-000 决策与排错台账 (Demo)
status: ACTIVE
updated: 2026-12-17
---

# PRJ-000 决策与排错台账 (01_LEDGER)

> **写入纪律**：本文件采用只追加（Append-Only）模式；正式编号仅由本地唯一写入者分配，禁止随意删除或静默合并历史记录。

---

## [PRJ-000-DEC-001] 本地采集数据采用 SQLite WAL 模式存储
- **日期**：2026-12-15
- **状态**：ACTIVE（已实测）
- **标签**：DECISION
- **背景**：采集程序需在断电或异常退出后保留历史传感器数据，且支持按时间范围快速查询。
- **否决方案 [REJECTED]**：纯 CSV 追加写入（并发读写易损坏且历史区间查询慢）；InfluxDB（对单机轻量工具过于重型）。
- **结论与影响模块**：采用 Python 内置 sqlite3 并开启 PRAGMA journal_mode=WAL，影响 storage/db.py。

---

## [PRJ-000-BUG-001] USB 转串口热拔插导致主循环永久阻塞
- **日期**：2026-12-16
- **状态**：RESOLVED（已实测）
- **标签**：FACT
- **现象**：运行中拔掉 USB-TTL 适配器后，采集脚本卡死且无法响应 Ctrl+C。
- **根因**：pyserial 初始化未设置 	imeout 参数，底层 ead() 在设备句柄失效后无限等待。
- **修复方案**：设置 	imeout=1.0，捕获 SerialException 后释放句柄并按指数退避（1s → 2s → 5s）触发重连。