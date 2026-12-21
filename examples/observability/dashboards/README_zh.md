[English](README.md)

# 监控仪表板

本目录包含vLLM的监控仪表板配置,提供
对于您的vLLM部署的全面可观性.

## 仪表板平台

我们为两个受欢迎的可观测平台提供仪表板:

- **[Grafana](https://grafana.com)**
- **[Perses](https://perses.dev)**

## 仪表板格式方法

所有仪表板都以**原生格式**提供,
部署方法:

### 图表 (JSON)

- ✅与任何Grafana实例 (云,自主托管,Docker) 兼容
- ✅直接通过Grafana UI或API进口
- ✅ 需要时可以包装在Kubernetes操作员中
- ✅ 无供应商锁定或部署依赖

### 波斯 (YAML)

- ✅与独立的Perses实例工作
- ✅与Perses API和CLI兼容
- ✅ 支持仪表板作为代码工作流程
- ✅ 需要时可以包装在Kubernetes操作员中

## 仪表板内容

两个平台都提供了相等的监控能力:

| 仪表板 | 描述 |
| --------- | ----------- |
| **绩效统计** | 追踪延迟,吞吐量和性能指标 |
| **查询统计** | 监测器请求量,查询性能和KPIs |

## 快速开始

首先, 导航到这个例子的目录:

```bash
cd examples/observability/dashboards
```

### 子

直接将JSON导入Grafana UI,或使用API:

```bash
curl -X POST http://grafana/api/dashboards/db \
  -H "Content-Type: application/json" \
  -d @grafana/performance_statistics.json
```

### 波斯人

通过Perses CLI进口:

```bash
percli apply -f perses/performance_statistics.yaml
```

## 要求

- 您的vLLM部署的Prometheus**指标
- 在您的监控平台中配置的数据源**
- **vLLM指标**启用和可访问

## 具体平台的文档

详细的部署说明和平台特定的选项,请参见:

- **[Grafana Documentation](grafana)** - JSON仪表板,操作员使用,手动进口
- **[新闻文档](perses)** - YAML规格,CLI使用,运营商包装

## 贡献

在添加新的仪表板时,请:

1. 提供原生格式 (Grafana 的JSON,Perses 的YAML 规格)
2. 更新平台特定的 README文件
3. 确保仪表板在部署方法中工作
4. 使用最新的平台版本进行测试
