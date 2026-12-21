[English](README.md)

# 设置开放Telemetry POC

> ** 注:** 核心OpenTelemetry包 (`opentelemetry-sdk`,`opentelemetry-api` ,`opentelemetry-exporter-otlp`和`opentelemetry-semantic-conventions-ai`) 与vLLM捆绑在一起.手动安装不需要.

1. 启动Jaeger在一个码头容器:

    ```bash
    # From: https://www.jaegertracing.io/docs/1.57/getting-started/
    docker run --rm --name jaeger \
        -e COLLECTOR_ZIPKIN_HOST_PORT=:9411 \
        -p 6831:6831/udp \
        -p 6832:6832/udp \
        -p 5778:5778 \
        -p 16686:16686 \
        -p 4317:4317 \
        -p 4318:4318 \
        -p 14250:14250 \
        -p 14268:14268 \
        -p 14269:14269 \
        -p 9411:9411 \
        jaegertracing/all-in-one:1.57
    ```

1. 在一个新的 shell 中,输出 Jaeger IP:

    ```bash
    export JAEGER_IP=$(docker inspect   --format '{{ .NetworkSettings.IPAddress }}' jaeger)
    export OTEL_EXPORTER_OTLP_TRACES_ENDPOINT=grpc://$JAEGER_IP:4317
    ```

    Then set vLLM's service name for OpenTelemetry, enable insecure connections to Jaeger and run vLLM:

    ```bash
    export OTEL_SERVICE_NAME="vllm-server"
    export OTEL_EXPORTER_OTLP_TRACES_INSECURE=true
    vllm serve facebook/opt-125m --otlp-traces-endpoint="$OTEL_EXPORTER_OTLP_TRACES_ENDPOINT"
    ```

1. 在新的 shell 中,从假客户端发送跟踪文本的请求

    ```bash
    export JAEGER_IP=$(docker inspect --format '{{ .NetworkSettings.IPAddress }}' jaeger)
    export OTEL_EXPORTER_OTLP_TRACES_ENDPOINT=grpc://$JAEGER_IP:4317
    export OTEL_EXPORTER_OTLP_TRACES_INSECURE=true
    export OTEL_SERVICE_NAME="client-service"
    python dummy_client.py
    ```

1. 开放Jaeger网页:<http://localhost:16686/>

    In the search pane, select `vllm-server` service and hit `Find Traces`. You should get a list of traces, one for each request.
    ![Traces](https://i.imgur.com/GYHhFjo.png)

1. 单击一个线索将显示其跨度和其标签. 在这个演示中,每个线索有2个跨度.一个来自提示文本的假客户端,另一个来自vLLM,包含有关请求的元数据.
![Spans details](https://i.imgur.com/OPf6CBL.png)

## 出口协议

OpenTelemetry支持`grpc`或`http/protobuf`作为出口商的跟踪数据运输协议.
默认情况下使用`grpc`. 设置`http/protobuf`为协议,配置`OTEL_EXPORTER_OTLP_TRACES_PROTOCOL`环境变量如下:

```bash
export OTEL_EXPORTER_OTLP_TRACES_PROTOCOL=http/protobuf
export OTEL_EXPORTER_OTLP_TRACES_ENDPOINT=http://$JAEGER_IP:4318/v1/traces
vllm serve facebook/opt-125m --otlp-traces-endpoint="$OTEL_EXPORTER_OTLP_TRACES_ENDPOINT"
```

## 快API的仪器

开放Telemetry允许自动仪器 FastAPI.

1. 安装仪器库

    ```bash
    pip install opentelemetry-instrumentation-fastapi
    ```

1. 运行vLLM与`opentelemetry-instrument`

    ```bash
    opentelemetry-instrument vllm serve facebook/opt-125m
    ```

1. 给vLLM发送一个请求,在Jaeger中找到它的痕迹.

![FastAPI Spans](https://i.imgur.com/hywvoOJ.png)
