[English](README.md)

# 头盔图表

该目录包含了用于部署vllm应用的Helm图表.该图表包括部署,自动扩展,资源管理等配置.

## 文件

- Chart.yaml:定义图表的元数据,包括名称,版本和维护器.
- ct.yaml:用于测试图的配置.
- lintconf.yaml 姆文件的排列规则
- values.schema.json: JSON 方案用于验证values.yaml.
- values.yaml : 头盔图表的默认值.
- templates/_helpers.tpl:定义常见配置的辅助模板.
- templates/configmap.yaml:创建ConfigMaps的模板.
- templates/custom-objects.yaml: 针对定制 Kubernetes 对象的模板.
- 编辑器:templates/deployment.yaml:用于创建部署的模板
- templates/hpa.yaml:水平电梯自动测量器模板.
- templates/job.yaml : Kubernetes Jobs 的模板.
- templates/poddisruptionbudget.yaml 机干扰预算模板
- templates/pvc.yaml : 持续量索赔的模板.
- templates/secrets.yaml 子的秘密
- templates/service.yaml:创建服务的模板.

## 运行测试

这张图表包括使用[helm-unittest](https://github.com/helm-unittest/helm-unittest)]的单元测试.安装插件并运行测试:

```bash
# Install plugin
helm plugin install https://github.com/helm-unittest/helm-unittest

# Run tests
helm unittest .
```
