[English](README.md)

# LMCache 示例

这个文件展示了如何使用LMCache与vLLM v1的KV缓存
清理,分类预填,和KV缓存共享.

## 集成方式

LMCache以两个方式与vLLM v1集成:

- **过程中模式** (`LMCacheConnectorV1`):LMCache在vLLM内运行
  通过环境变量或YAML配置来配置
  文件 ( `LMCACHE_CONFIG_FILE` 通过此方法,可以将单节点添加到
  CPU/disk 放下了货物.
- **多进程 (MP) 模式** (`LMCacheMPConnector`):LMCache运行为
  拥有KV缓存存的独立服务器 (`lmcache server`);一个或
  更多 vLLM 现在,我们可以使用它.
  对于分布式KV存储和跨实例共享KV缓存.
  [LMCache doc](https://docs.lmcache.ai)为全 MP设置.

### 使用可扩展的KV缓存的MP模式

vLLM 扩展式KV缓存 ( `--enable-extensible-kv-cache` ) 分开KV
通过CUDA VMM API进行缓存,而传统CUDA IPC无法共享.
默认情况下,`LMCacheMPConnector`声明已遗留的CUDA IPC,
随着`"lmcache.mp.use_vmm_api": true`在它的
`kv_connector_extra_config`,也作为`MultiConnector`儿童,声明
而不是将POSIX文件描述符输出:vLLM分配可输出的KV缓存,
通过文件描述器来进口每个层.  vLLM
拒绝启动,如果可扩展的KV缓存被关闭,例如:
`kv_cache_memory_bytes`.

在旁边 `NixlConnector` 在一个 `MultiConnector` 在一个有IMEX频道的主播
(例如,GB200/GB300) KV缓存只获得FABRIC手柄,而LMCache服务器则进口它
而是通过FABRIC;这尚未得到验证,服务器需要IMEX
没有IMEX频道,NIXL在主机中转移量下降
在TCP上.

它需要:

- 包含文件描述器道的 LMCache 版本
  ([LMCache/LMCache#6266](https://github.com/LMCache/LMCache/pull/6266)) 和
  声明`kv_cache_access`
  ([LMCache/LMCache#6487](https://github.com/LMCache/LMCache/pull/6487)),
- 一个CUDAGPU,vLLM和LMCache服务器在同一主机上,运行为
  同一个用户共享`/dev/shm` (容器的`--ipc host`),
- 一个TCP服务器URL (`"lmcache.mp.host": "tcp://..."`和`"lmcache.mp.port"`),
  文件描述器插座路径来源于该端口.

## 1.CPU脱载 (正在进行)

- `python cpu_offload_lmcache.py` - 与 `LMCacheConnectorV1` 的CPU卸载
  对于vLLM v1

## 2. CPU 脱载 (多进程)

- `bash cpu_offload_lmcache_mp.sh` - 与 `LMCacheMPConnector` 的CPU卸载,
  使用独立的`lmcache server`.vLLM为
  这种设置通过`--kv-offloading-backend lmcache`和
  `--kv-offloading-size <GiB>`.

## 3. 在 vLLM v1 中分类预填充

这一例子展示了如何运行LMCache与分类的预填使用
在单个节点上.

### 预先条件

- 安装 [LMCache] ](https://github.com/LMCache/LMCache) 你只能跑去 `pip install lmcache` 现在,我们要去.
- 安装 [NIXL](https://github.com/ai-dynamo/nixl).
- 至少有2个GPU
- 有效的Hugging Face代币 (HF_TOKEN) 用于Llama 3.1 8B 命令.

### 使用

跑步
`cd disagg_prefill_lmcache_v1`
进入`disagg_prefill_lmcache_v1`文件,然后运行

```bash
bash disagg_example_nixl.sh
```

运行分类的预填和基准表现.

### 组件

#### 服务器脚本

- `disagg_prefill_lmcache_v1/disagg_vllm_launcher.sh` - 启动vLLM的单个prefill/decode服务器,并启动代理服务器.
- `disagg_prefill_lmcache_v1/disagg_proxy_server.py` - FastAPI代理服务器,可协调预填充器和解码器
- `disagg_prefill_lmcache_v1/disagg_example_nixl.sh` - 运行示例的主要脚本

#### 配置

- `disagg_prefill_lmcache_v1/configs/lmcache-prefiller-config.yaml` - 预填充服务器配置
- `disagg_prefill_lmcache_v1/configs/lmcache-decoder-config.yaml` - 解码器服务器配置

#### 日志文件

主要脚本生成了几个日志文件:

- `prefiller.log` - 预填服务器的日志
- `decoder.log` - 从解码服务器的日志
- `proxy.log` - 代理服务器的日志

## 4. KV缓存共享

采用 `kv_cache_sharing_lmcache_v1.py` 示范共享 KV 的方法
通过一个集中式LMCache服务器,将vLLM v1实例之间的缓存存.
