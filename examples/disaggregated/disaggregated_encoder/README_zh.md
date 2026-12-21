[English](README.md)

# 分类式编码器

这些示例脚本展示了vLLM的分类编码器 (EPD) 特性.

详细说明EPD特征,请参阅 [分类编码特征文件](../../../docs/features/disagg_encoder.md).

## 文件

- `disagg_epd_proxy.py` - 显示 XeYpZd 设置的代理脚本 (X编码实例,Y预填实例,Z解码实例).目前为1e1p1d 配置稳定.

- `disagg_1e1p1d_example.sh` - 设置1e1p1d配置,运行VisionArena基准,并使用本地图像处理单个请求.

- `disagg_1e1pd_example.sh` - 设置1e1pd配置,运行VisionArena基准,并处理一个单个请求,使用本地图像.

### 定制配置

```bash
# Use specific GPUs
GPU_E=0 GPU_PD=1 GPU_P=1 GPU_D=2 bash disagg_1e1p1d_example.sh

# Use specific ports
ENDPOINT_PORT=10001 bash disagg_1e1p1d_example.sh

# Use specific model
MODEL="Qwen/Qwen2.5-VL-3B-Instruct" bash disagg_1e1p1d_example.sh

# Use specific storage path
EC_SHARED_STORAGE_PATH="/tmp/my_ec_cache" bash disagg_1e1p1d_example.sh

# Run on XPU; scripts switch from CUDA_VISIBLE_DEVICES to ZE_AFFINITY_MASK
DEVICE_PLATFORM=xpu GPU_E=0 GPU_PD=1 bash disagg_1e1pd_example.sh
```

默认的`DEVICE_PLATFORM`为`cuda`. 在 Intel GPU 上运行这些例子时设置`DEVICE_PLATFORM=xpu`,以便脚本使用`ZE_AFFINITY_MASK`而不是`CUDA_VISIBLE_DEVICES`来选择设备.

## 编码器实例

发动机应以以下标志启动:

- `--enforce-eager` **(需要) ** 目前的 EPD 实现仅适用于在此模式运行的编码实例.

- `--disable-prefix-caching` **(需要) ** 编码实例不使用KV缓存;先缓存被禁用以避免与其他功能发生冲突.

- `--max-num-batched-tokens=<large value>` **(默认:2048****  这个标志控制每个解码步骤的代币规划预算,并且对于仅用于编码器的实例是无关紧要的. **设置为非常高的值 (实际上无限),以绕过编程器的限制.**实际的代币预算由编码器缓存管理器管理.

- `--mm-encoder-only` **(可选) ** - 如果可能的话,在启动过程中跳过语言模型,以减少设备内存使用.

## 地方媒体输入

为了支持本地图像输入 (从您的 ```MEDIA_PATH```目录),将下列标志添加到编码器实例中:

```bash
--allowed-local-media-path $MEDIA_PATH
```

局和 `disagg_encoder_proxy` ``支持当地URI `{"url": "file://'"$MEDIA_PATH_FILENAME"'}` ` ` as multimodal inputs. Each URI is passed unchanged from the `  disagg_encoder_proxy `到编码器实例,以便编码器可以本地加载媒体.

## EC连接器和KV转移

`ECExampleConnector` 存储在本地磁盘上编码器缓存. RDMA/TCP 转让
没有共享文件系统,只使用`ECMooncakeConnector` (1E + 1PD)
这位代理人.
[ECMooncakeConnector 使用指南](../../../docs/features/mooncake_ec_connector_usage.md).

为了实现文件系统编码器分类,添加:

```bash
# Add to encoder instance:
--ec-transfer-config '{
    "ec_connector": "ECExampleConnector",
    "ec_role": "ec_producer",
    "ec_connector_extra_config": {
        "shared_storage_path": "'"$EC_SHARED_STORAGE_PATH"'"
    }
}'

# Add to prefill/prefill+decode instance:
--ec-transfer-config '{
    "ec_connector": "ECExampleConnector",
    "ec_role": "ec_consumer",
    "ec_connector_extra_config": {
        "shared_storage_path": "'"$EC_SHARED_STORAGE_PATH"'"
    }
}'
```

`$EC_SHARED_STORAGE_PATH`是EC连接器暂时存储缓存的路径.

如果您启用预填实例 (`--prefill-servers-urls`未被禁用),则需要--kv-transfer-config,以促进PD分类.目前,我们为此使用`NixlConnector`.查看`tests/v1/kv_connector/nixl_integration`,了解更多关于PD分类的示例代码.

```bash
# Add to prefill instance:
--kv-transfer-config '{
    "kv_connector": "NixlConnector",
    "kv_role": "kv_producer"
}'

# Add to decode instance:
--kv-transfer-config '{
    "kv_connector": "NixlConnector",
    "kv_role": "kv_consumer"
}'
```

## 代理实例旗 (`disagg_epd_proxy.py`)

| 旗 | 描述 |
| ---- | ----------- |
| `--encode-servers-urls` | 每个从请求中提取的多元项都以圆形方式扩展到这些URL中的一个. |
| `--prefill-servers-urls` | 设置为`disable`,`none`或`""`以跳过专用预填阶段并运行E+PD (编码器+组合prefill/decode). |
| `--decode-servers-urls` | 不流和流路线都在这个列表上圆. |
| `--ec-consumer-zmq-addrs` | 与`--decode-servers-urls`相一致的 Mooncake EC消费者控制地址. 对于`ECMooncakeConnector`来说需要. 仅支持E+PD模式 (`--prefill-servers-urls disable`). |
| `--ec-consumer-dp-size` | 每个欧盟消费者的数据并行复制 (默认1) |
| `--host`, `--port` | 绑定代理的地址 (默认:`0.0.0.0:8000`). |

### 动态注册

另外,让外部发射器在HTTP上注册准备实例.
不需要改变vLLM配置或员工注册线程.
在代理中设置`ADMIN_API_KEY`并将其作为`X-API-Key`进行注册
这些是可靠的控制平面API, 不要公开曝光它们.

```bash
export ADMIN_API_KEY="your-admin-key"
python disagg_epd_proxy.py --port 8000 --dynamic-registration
```

删除静态服务器URL标志,并记录每个阶段.
拓:`encode` +`prefill_decode` 给出E+PD;`encode`+`prefill`
`decode`为E+P+D.自主`decode`总是需要一个可用的`prefill`,
即使D登记是第一个或所有P实例都无法使用;否则请求
返回`503`.代理拒绝将组合PD与独立P/D混合,
包括仍在注册表中的不健康病例.
在更换拓之前,旧拓的P/D或PD注册.

在每个实例准备后,发射器会记录可访问的HTTPURL:

```bash
curl --fail-with-body http://proxy-host:8000/instances \
    -H "X-API-Key: $ADMIN_API_KEY" -H 'Content-Type: application/json' \
    -d '{"role":"encode","url":"http://e-host:8001"}'
curl --fail-with-body http://proxy-host:8000/instances \
    -H "X-API-Key: $ADMIN_API_KEY" -H 'Content-Type: application/json' \
    -d '{"role":"prefill_decode","url":"http://pd-host:8002"}'
```

对于E+P+D,注册P以`role: "prefill"`和D以`role: "decode"`.
例如和NIXL EC连接器不需要额外的注册字段.
对于月饼,注册`ec_zmq_addrs`在**EC消费者** (`prefill_decode`) 上
或 `prefill` ),使用其配置 `ec_ip` 其他 `ec_port` 保持固定端口
布局:按DP排序提供每个DP副本的TP排名-0地址;
复制 `r` 使用 `ec_port + r * tensor_parallel_size` 连接器发现
其余的TP自行排名.例如,DP=2,TP=2,`ec_port=19019`:

```json
{
  "role": "prefill_decode",
  "url": "http://pd-host:8002",
  "dp_size": 2,
  "ec_zmq_addrs": ["tcp://pd-host:19019", "tcp://pd-host:19021"]
}
```

代理选择一个消费者复制品,并使用它为两个编码 push
独立D不需要EC控制地址.
发射机将继续承担港口配置和避免碰撞的责任.

检查或删除实例,而不重新启动代理:

```bash
curl http://proxy-host:8000/instances
curl --fail-with-body -X DELETE \
    'http://proxy-host:8000/instances?url=http://e-host:8001' \
    -H "X-API-Key: $ADMIN_API_KEY"
```

代理调查记录的案例每一个
`--probe-interval` 秒 (默认5), `--probe-timeout` 每个探测器的秒
(默认2) 在`--fail-threshold`连续故障后 (默认3)
发送新的请求给该实例.健康实例自动重新加入;
在`--evicted-ttl`秒之后,无法达到的数据被遗忘 (默认900;
`0`将它们保留到无限时间).删除停止新的路由;已经路由
要求保留其选择的终端点,因此在停止之前将请求排泄
发射器必须在代理重新启动后重新注册实例.

导出`ADMIN_API_KEY`和
在运行`disagg_1e1pd_example.sh`时设置`DYNAMIC_REGISTRATION=1`或
`disagg_1e1p1d_example.sh` 它们的默认路由仍然是静态路由.

### 静态配置

代理组合来自同一用户请求的图像,分配给同一编码器.
设置代理环境变量`ENCODER_MAX_BATCH_SIZE`以限制数量
它默认为`0` (无限);`1`发送每个图像
音频和视频仍然是分别的要求.

对于更小的编码器 `--limit-mm-per-prompt` 图像限制 P/PD 设置
编码器图像最小限度不超过`ENCODER_MAX_BATCH_SIZE`.
例如,用于配置`--limit-mm-per-prompt '{"image": 2}'`的编码器:

```bash
ENCODER_MAX_BATCH_SIZE=2 python disagg_epd_proxy.py \
    --encode-servers-urls "http://e1:8001,http://e2:8002" \
    --prefill-servers-urls disable \
    --decode-servers-urls "http://pd1:8003"
```

例如使用:
对于E + PD设置:

```bash
$ python disagg_encoder_proxy.py \
      --encode-servers-urls "http://e1:8001,http://e2:8002" \
      --prefill-servers-urls "disable" \
      --decode-servers-urls "http://pd1:8003,http://pd2:8004"
```

对于E + P + D设置:

```bash
$ python disagg_encoder_proxy.py \
      --encode-servers-urls "http://e1:8001,http://e2:8001" \
      --prefill-servers-urls "http://p1:8003,http://p2:8004" \
      --decode-servers-urls "http://d1:8005,http://d2:8006"
```
