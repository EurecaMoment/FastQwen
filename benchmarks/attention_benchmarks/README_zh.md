[English](README.md)

# vLLM注意力基准测量套件

对于vLLM注意力和MLA后台进行快速,灵活的基准测量,具有扩展的批量规范语法.

## 快速开始

```bash
cd benchmarks/attention_benchmarks

# Run a pre-configured benchmark
python benchmark.py --config configs/mla_decode.yaml
python benchmark.py --config configs/mla_mixed_batch.yaml
python benchmark.py --config configs/speculative_decode.yaml
python benchmark.py --config configs/standard_attention.yaml
python benchmark.py --config configs/reorder_threshold.yaml

# Or run custom benchmarks
python benchmark.py \
    --backends flash flashinfer \
    --batch-specs "q2k" "8q1s1k" "2q2k_32q1s1k" \
    --output-csv results.csv
```

## 简化批量规范语法

用查询长度和序列长度简洁地表达工作负载:

```python
"q2k"              # 2048-token prefill (q_len=2048, seq_len=2048)
"q1s1k"            # Decode: 1 token with 1K sequence
"8q1s1k"           # 8 decode requests
"q4s1k"            # 4-token extend (e.g. spec decode)
"2q2k_32q1s1k"     # Mixed: 2 prefills + 32 decodes
"16q4s1k"          # 16 spec decode (4 tokens each)
```

### 语法规则

```text
Format: (<count>?) q<q_len>(k?) (s<seq_len>(k?))?

- count:   Number of identical requests (optional, default=1)
- q_len:   Query length (number of new tokens)
- seq_len: Total sequence length (optional, defaults to q_len for prefill)
- 'k':     Multiplies value by 1024

Mixed batches: Use _ to combine (e.g. "2q2k_32q1s1k")
```

** 注:解码,预填和规范解码只是不同的查询长度 - 没有特殊的语法!

## 预先配置的基准

该套件包括几个预配置的YAML基准配置:

### MLA 解码基准

测试在不同批量尺寸和序列长度的 MLA 后台中纯解码性能.

```bash
python benchmark.py --config configs/mla_decode.yaml
```

### 代表混合批量基准

测试了混合的预填+解码批量.

```bash
python benchmark.py --config configs/mla_mixed_batch.yaml
```

### 投机式解码基准

测试投机解码场景 (K-代币验证) 和reorder_batch_threshold优化.

```bash
python benchmark.py --config configs/speculative_decode.yaml
```

### 标准注意力基准

测试标准的注意力后背 (Flash/Triton/FlashInfer) 纯预填,解码和混合批量.

```bash
python benchmark.py --config configs/standard_attention.yaml
```

### 重新排列门研究

**问题:** 在何种查询长度上,预填流程比解码流程变得更快?

测试从1-1024的查询长度在9批量尺寸中找到交叉点.使用`decode_vs_prefill`模式来对每个查询长期的两个流程进行比较.

```bash
python benchmark.py --config configs/reorder_threshold.yaml
```

---

## 全球基准

编写的 `benchmark.py` 处理**所有**后台 - - 标准关注和MLA.

### 标准注意力 (Flash/Triton/FlashInfer)

```bash
python benchmark.py \
    --backends flash triton flashinfer \
    --batch-specs "q2k" "8q1s1k" "2q2k_32q1s1k" \
    --num-layers 10 \
    --output-csv results.csv
```

### 议员的背景

```bash
# Compare all MLA backends
python benchmark.py \
    --backends cutlass_mla flashinfer_mla flashattn_mla flashmla \
    --batch-specs "64q1s1k" "64q1s4k" \
    --output-csv mla_results.csv
```

### 参数扫描

使用`--sweep-param`和`--sweep-values`从CLI运行参数扫描:

#### CUTLASS MLA数分优化

**问题:** 对于CUTLASS MLA,最佳的`num_kv_splits`是什么?

```bash
python benchmark.py \
    --backend cutlass_mla \
    --batch-specs "64q1s1k" "64q1s4k" "64q1s16k" \
    --sweep-param num_kv_splits \
    --sweep-values 1 2 4 8 16 \
    --output-json optimal_splits.json
```

#### 重新排序批量门优化

**问题:** 对于投机解码来说,最佳的`reorder_batch_threshold`是什么?

```bash
python benchmark.py \
    --backend flashmla \
    --batch-specs "q4s1k" "q8s2k" \
    --sweep-param reorder_batch_threshold \
    --sweep-values 1 4 16 64 256 512 \
    --output-csv threshold_sweep.csv
```

### 所有命令行选项

```text
--config CONFIG                     # Path to YAML config file (overrides other args)
--backends BACKEND [BACKEND ...]    # flash, triton, flashinfer, cutlass_mla,
                                    # flashinfer_mla, flashattn_mla, flashmla
--backend BACKEND                   # Single backend (alternative to --backends)
--batch-specs SPEC [SPEC ...]       # Batch specifications using extended grammar

# Model configuration
--num-layers N                      # Number of layers
--head-dim N                        # Head dimension
--v-head-dim N                      # Value head dimension (defaults to --head-dim)
--num-q-heads N                     # Query heads
--num-kv-heads N                    # KV heads
--block-size N                      # Block size
--kv-lora-rank N                    # MLA KV LoRA rank
--qk-nope-head-dim N                # MLA non-RoPE QK head dim
--qk-rope-head-dim N                # MLA RoPE QK head dim

# Benchmark settings
--device DEVICE                     # Device (default: cuda:0)
--warmup-ms N                       # Warmup window in ms for triton do_bench
--profile-memory                    # Profile memory usage

# Parameter sweeps
--sweep-param PARAM                 # Parameter name to sweep (e.g. num_kv_splits,
                                    # reorder_batch_threshold)
--sweep-values N [N ...]            # Values to sweep for the parameter

# Output
--output-csv FILE                   # Save to CSV
--output-json FILE                  # Save to JSON
```

## 硬件要求

| 后端 | 硬件 |
| ------- | -------- |
| Flash/Triton/FlashInfer | 任何CUDA GPU |
| 卡特拉斯议员 | 黑威尔 (SM100+) |
| 闪电竞争议员 | 机器 (SM90+) |
| 闪光MLA | 机器 (SM90+) |
| 闪存信息-MLA | 任何CUDA GPU |

## 直接使用MLA Runner

所有MLA后台可通过`mla_runner.run_mla_benchmark()`获得:

```python
from mla_runner import run_mla_benchmark
from common import BenchmarkConfig

config = BenchmarkConfig(
    backend="cutlass_mla",
    batch_spec="64q1s4k",
    num_layers=10,
    head_dim=576,
    num_q_heads=128,
    num_kv_heads=1,
    block_size=128,
    device="cuda:0",
)

# CUTLASS MLA with specific num_kv_splits
result = run_mla_benchmark("cutlass_mla", config, num_kv_splits=4)
print(f"Time: {result.mean_time:.6f}s")

# FlashInfer-MLA
result = run_mla_benchmark("flashinfer_mla", config)

# FlashAttn MLA (Hopper SM90+)
result = run_mla_benchmark("flashattn_mla", config, reorder_batch_threshold=64)

# FlashMLA (Hopper SM90+)
result = run_mla_benchmark("flashmla", config, reorder_batch_threshold=64)
```

## Python 果

```python
from batch_spec import parse_batch_spec, format_batch_spec, get_batch_stats
from common import BenchmarkConfig, BenchmarkResult, ResultsFormatter

# Parse batch specs
requests = parse_batch_spec("2q2k_q4s1k_32q1s1k")
print(format_batch_spec(requests))
# "2 prefill (2x2k), 1 extend (1xq4kv1k), 32 decode (32x1k)"

# Get batch statistics
stats = get_batch_stats(requests)
print(f"Total tokens: {stats['total_tokens']}")
print(f"Num decode: {stats['num_decode']}, Num prefill: {stats['num_prefill']}")

# Format results
formatter = ResultsFormatter()
formatter.save_csv(results, "output.csv")
formatter.save_json(results, "output.json")
```

## 提示

**1.保存结果** - 始终使用`--output-csv`或`--output-json`

**2. 逐步测试** - 从`--num-layers 1`开始

**3.扩展语法** - 杆规范解码,零碎预填模式

**4.参数扫描** - 使用`--sweep-param`和`--sweep-values`来找到最佳值
