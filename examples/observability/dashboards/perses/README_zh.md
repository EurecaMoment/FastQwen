[English](README.md)

# 对于vLLM监测的压力仪表板

本目录包含了旨在监控vLLM的Perses仪表板配置
绩效和指标.

## 要求

- 实例 (单独或通过操作员)
- 在Perses中配置的Prometheus数据源
- 启用Prometheus指标的vLLM部署

## 仪表板格式

我们提供了**原生Perses YAML格式**的仪表板,
部署方法:

- **文件**:`*.yaml` (原生波斯仪表板规格)
- **格式**:纯仪表板规格,可在任何地方使用
- **使用**:与独立的Perses,API进口,CLI和文件配置工作
- **Kubernetes**:与Perses运营商直接兼容

## 仪表板的描述

- **performance_statistics.yaml**:总延迟的性能指标
  统计
- **query_statistics.yaml**:查询性能和部署指标

## 部署的选择

### 直接进口到波斯

通过Perses API或CLI导入仪表板规格:

```bash
percli apply -f performance_statistics.yaml
```

### 波斯运营商 (库伯尼特斯)

本地YAML格式与Perses操作员直接合作:

```bash
kubectl apply -f performance_statistics.yaml -n <namespace>
```

### 文件提供

将YAML文件放入一个Perses配置文件,以便自动加载.
