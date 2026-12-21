[English](README.md)

# KV负载故障恢复测试

这种例子是基于`example_connector`中的`examples/disaggregated`的例子.

它证明了vLLM能够在同步和异步加载模式中恢复KV负载故障的能力.目标是验证vLLM是否正确识别无效的KV块,重新安排受影响的请求,并确保成功和一致的输出.

## 文件

- `prefill_example.py` 执行预填阶段并保存KV数据 (与`example_connector`相同).
- `decode_example.py` 执行解码阶段. 接受:
    - `--simulate-failure`:使用定制连接器模拟KV负载故障.
    - `--async-load`:可实现异步KV加载模式.
- `load_recovery_example_connector.py` 定义了`LoadRecoveryExampleConnector`,这是`ExampleConnector`的子类,通过未能为第一个解码请求加载块来模拟缺失或损坏的外部KV块.
- `run.sh` 调整测试:运行预填阶段,然后进行三个解码阶段:
    1. Normal decode (baseline).
    2. Decode with simulated sync KV load failure.
    3. Decode with simulated async KV load failure.

    Finally, it compares the output of the baseline with the recovered outputs to verify correctness.

## 它是如何工作的

- 试验通过`KVTransferConfig.kv_connector_module_path`动态加载`LoadRecoveryExampleConnector`,从而在不修改原始连接器的情况下实现负载故障的控制模拟.
- 模拟故障的解码阶段预计将在vLLM中触发恢复逻辑,结果与基线解码相同的输出.
- 如果恢复失败,脚本将打印出输出不匹配的统一diff,并以错误输出.

## 使用

```bash
./run.sh
```
