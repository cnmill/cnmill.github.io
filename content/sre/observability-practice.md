---
title: "可观测性不是买三个产品：从告警疲劳到根因定位的工程路径"
date: 2026-11-24T10:30:00+08:00
draft: false
author: "eagle.yu"
tags: ["可观测性", "OpenTelemetry", "Prometheus", "故障排查"]
categories: ["SRE 与架构"]
description: "Metrics、Logging、Tracing 三件套都买了，故障时还是靠猜。问题在于数据之间没有关联，而不是数据不够。"
showToc: true
TocOpen: false
---

一个典型场景：

> 凌晨 2 点，告警群同时刷出 40 条消息。CPU 高了、延迟涨了、某个下游超时了、日志里出现大量 timeout。
> 值班的同学打开三个不同的系统，翻了半小时日志，最后发现是一个配置变更导致的连接池耗尽。

这就是"有监控但不可观测"的典型症状。

<!--more-->

## 数据不缺，缺的是关联

很多团队的三件套是割裂的：

- 指标在 Prometheus，按 `instance` 维度；
- 日志在 ELK，按 `service` 和 `trace_id` 维度；
- 链路在 Jaeger，按 `trace_id` 维度。

三套数据的关联键不一致，故障时人肉做 join，速度取决于值班同学的经验和运气。

**可观测性的核心不是采集，是关联。**

## 统一关联键：从 trace_id 开始

最有效的抓手是把 `trace_id` 变成贯穿所有信号的主键。

用 OpenTelemetry 可以在应用侧一次性搞定：

```go
// 在 HTTP 中间件里把 trace_id 注入日志上下文
func TraceMiddleware(next http.Handler) http.Handler {
    return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
        ctx := r.Context()
        span := trace.SpanFromContext(ctx)
        traceID := span.SpanContext().TraceID().String()

        logger := slog.With("trace_id", traceID)
        ctx = loggerCtx(ctx, logger)

        // 同时写回响应头，方便前端和网关对齐
        w.Header().Set("X-Trace-Id", traceID)
        next.ServeHTTP(w, r.WithContext(ctx))
    })
}
```

这样一来，从一条慢请求的指标，能直接跳到它的 trace，再从 trace 跳到对应 span 的日志。

**排查路径从"翻日志"变成"点三次"。**

## 指标要少而准

Prometheus 最常见的反模式是**指标爆炸**：每个接口一个 label、每个用户 ID 一个 label，最后基数上百万，Prometheus 自己先挂了。

几条硬规矩：

- **禁止高基数 label**：user_id、request_id、url 全路径绝对不能进 label。
- **用 histogram 代替平均值**：`rate(duration_sum)/rate(duration_count)` 算出来的平均值毫无意义，看 P99。
- **RED / USE 二选一，不要都上**：服务看 RED（Rate、Errors、Duration），资源看 USE（Utilization、Saturation、Errors）。

```promql
# 看延迟分布，而不是平均值
histogram_quantile(0.99,
  sum by (le, route) (rate(http_request_duration_seconds_bucket[5m]))
)
```

`route` 要用路由模板（`/api/user/:id`），不要用真实路径。

## 告警要能自愈或能行动

告警疲劳的根源是：**收到告警的人不知道要做什么**。

我的标准是，每条告警必须回答三个问题：

1. **发生了什么？**（现象，不是原因）
2. **影响是什么？**（哪个用户旅程，多大比例）
3. **第一步做什么？**（runbook 链接）

写不出来的告警，就删掉。

```yaml
# 好的告警：带影响面和行动指引
- alert: CheckoutSLOBurnRateHigh
  expr: |
    (
      sum(rate(http_requests_total{route="/checkout",code=~"5.."}[1h]))
      / sum(rate(http_requests_total{route="/checkout"}[1h]))
    ) > (14.4 * 0.001)
  for: 5m
  labels:
    severity: critical
    journey: checkout
  annotations:
    summary: "下单链路 1 小时错误率超过错误预算燃烧率的 14.4 倍"
    impact: "预计 30 天内将耗尽全部错误预算"
    runbook: "https://wiki/runbook/checkout-5xx"
```

这里用的是**多窗口燃烧率（burn rate）**思路，比单纯的阈值告警误报少得多。

## 故障排查的标准动作

把排查过程标准化，比买工具更有效。我通常用这个顺序：

1. **看影响面**：哪些用户旅程受影响，比例多少 → 定位是全局还是局部
2. **看变更**：最近 30 分钟内有没有发布、配置、扩缩容 → 大部分故障来自变更
3. **看依赖**：下游服务的错误率和延迟 → 判断是自身问题还是被拖累
4. **看资源**：饱和点在哪里（CPU、连接池、队列、磁盘 IO）

这四步走完，80% 的故障能定位到方向。剩下的 20%，才需要深入 trace 和日志。

## 小结

可观测性的投入优先级，我的排序是：

**关联（trace_id 贯穿）> 告警质量 > 指标精简 > 采集广度**

先让数据能串起来，再让告警能行动，最后才考虑要不要多接几个数据源。顺序反了，钱花了，故障时还是靠猜。
