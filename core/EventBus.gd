extends Node

## 全局事件总线（阶段 2.1 最小骨架）
## 仅声明已验收阶段所需信号，避免提前耦合后续业务系统。

signal display_layout_updated(telemetry: Dictionary)