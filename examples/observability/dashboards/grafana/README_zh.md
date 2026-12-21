[English](README.md)

# 为vLLM监测的Grafana仪表板

这个目录包含 Grafana 仪表板配置 (作为 JSON)
vLLM性能和指标.

## 要求

- 图表8.0+
- 在 Grafana 中配置的 Prometheus 数据源
- 启用Prometheus指标的vLLM部署

## 仪表板的描述

- **performance_statistics.json**:跟踪性能指标,包括延迟和
  您的vLLM服务的吞吐量.
- **query_statistics.json**:跟踪查询性能,请求量和键
  您的vLLM服务的性能指标.

## 部署的选择

### 手动进口 (建议)

最简单的方法是手动导入JSON配置
直接进入您的Grafana实例:

1. 导航到您的 Grafana 实例
2. 在侧边中点击'+'图标
3. 选择"进口"
4. 从仪表板文件中复制和粘贴JSON内容,或上传JSON文件
   直接

### 格拉法纳运营商

如果您使用 [Grafana操作器](https://github.com/grafana-operator/grafana-operator)
在 Kubernetes 中,你可以将这些 JSON 配置包装在一个 `GrafanaDashboard` 定制
资源:

```yaml
# Note: Adjust the instanceSelector to match your Grafana instance's labels
# You can check with: kubectl get grafana -o yaml
apiVersion: grafana.integreatly.org/v1beta1
kind: GrafanaDashboard
metadata:
  name: vllm-performance-dashboard
spec:
  instanceSelector:
    matchLabels:
      dashboards: grafana  # Adjust to match your Grafana instance labels
  folder: "vLLM Monitoring"
  json: |
    # Replace this comment with the complete JSON content from
    # performance_statistics.json - The JSON should start with { and end with }
```

然后将其应用到你的集群中:

```bash
kubectl apply -f your-dashboard.yaml -n <namespace>
```
