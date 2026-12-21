[English](README.md)

# EC连接器的e2e测试

对分类的多模 (编码缓存) 流量进行端到端测试
在""字幕式上,
`tests/v1/kv_connector/nixl_integration`.

## 标题

```text
render (GPU-less)                encode (EC producer)
  /v1/chat/completions/render      /inference/v1/generate  (kwargs_data)
  /v1/chat/completions/derender                        |
                     prefill (EC consumer)
                       /inference/v1/generate  (mm_metadata + ec_transfer_params)
```

- 发射服务器 (`vllm launch render`) 预处理聊天请求
  在代币ID和多模式功能 (`kwargs_data` + `mm_metadata`) 中.
- 编码实例 (`ec_role: ec_producer`,仅编码) 运行了
  在`kwargs_data`上进行视觉编码,并通过
  `ECExampleConnector`共享存储.
  `ec_transfer_params`.
- 预填式实例 (`ec_role: ec_consumer`) 仅接收了元数据
  功能 (`mm_metadata`,没有`kwargs_data`) 加上`ec_transfer_params`
  通过EC连接器进行嵌入,并生成输出代币ID.
- 输出代码的终端点将输出代币ID转换为聊天
  完成反应.

## 运行

```bash
bash tests/entrypoints/scale_out/ec_integration/run_scale_out_ec_e2e_test.sh
```

脚本首先从单个`vllm serve`中收集基线输出
然后运行规模拓学,并比较下降的
它还检查了仅使用元数据的功能是否具有
如果 `ec_transfer_params` 缺失时被拒绝.

默认:`Qwen/Qwen3-VL-2B-Instruct`,在GPU0上编码,在G GPU1上预填.
通过环境变量 ( `MODEL` 现在 `GPU_E` 现在 `GPU_PD` 没有任何
`EC_SHARED_STORAGE_PATH`, `PYTHON=.venv/bin/python`,...);参见
完整的剧本.
