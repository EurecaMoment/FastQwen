[English](README.md)

# 普罗梅泰斯和格拉法纳

这是一个简单的例子,可以让您看到如何将vLLM的测量记录连接到Prometheus/Grafana堆.为此,我们通过Docker启动Prometheus和Grafana.您可以通过[Prometheuse](https://prometheus.io/)和[Grafana](https://grafana.com/)网站查看其他方法.

安装:

- [`docker`](https://docs.docker.com/engine/install/)
- [`docker compose`](https://docs.docker.com/compose/install/linux/#install-using-the-repository)

## 发射

在OpenAI兼容的服务器中默认情况下启用Prometheus测量记录.通过入口点启动:

```bash
vllm serve mistralai/Mistral-7B-v0.1 \
    --max-model-len 2048
```

启动Prometeus和Grafana服务器使用`docker compose`:

```bash
docker compose up
```

将一些样本请求提交给服务器:

```bash
wget https://huggingface.co/datasets/anon8231489123/ShareGPT_Vicuna_unfiltered/resolve/main/ShareGPT_V3_unfiltered_cleaned_split.json

vllm bench serve \
    --model mistralai/Mistral-7B-v0.1 \
    --tokenizer mistralai/Mistral-7B-v0.1 \
    --endpoint /v1/completions \
    --dataset-name sharegpt \
    --dataset-path ShareGPT_V3_unfiltered_cleaned_split.json \
    --request-rate 3.0
```

导航到 [`http://localhost:8000/metrics`](http://localhost:8000/metrics)将显示vLLM暴露的原始Prometheus指标.

## 格拉法纳仪表板

导航到 [`http://localhost:3000`](http://localhost:3000). 登录使用默认用户名 (`admin`) 和密码 (`admin`).

### 添加Prometheus数据源

导航到 [`http://localhost:3000/connections/datasources/new`](http://localhost:3000/connections/datasources/new),然后选择Prometheus.

在Prometheus配置页面上,我们需要在`Connection`中添加`Prometheus Server URL`.为此设置,Grafana和Prometheuses在单独的容器中运行,但Docker为每个容器创建了DNS名称.您只能使用`http://prometheus:9090`

单击 `Save & Test` 你应该得到绿色支票,上面写着"成功查询了普罗梅斯API".

### 进口仪表板

导航到 [`http://localhost:3000/dashboard/import`](http://localhost:3000/dashboard/import),上传`grafana.json`并选择`prometheus`数据源.

![Grafana Dashboard Image](https://i.imgur.com/R2vH9VW.png)
