[English](README.md)

# 长文本 嵌入 碎片加工

本目录包含使用vLLM的**碎片处理**功能来处理超过模型最大文本长度的长文嵌入的例子.

## 快速开始

### 启动服务器

使用提供的脚本启动vLLM服务器,

```bash
# Basic usage (supports very long texts up to ~3M tokens)
./service.sh

# Custom configuration with different models
MODEL_NAME="jinaai/jina-embeddings-v3" \
MAX_EMBED_LEN=1048576 \
./service.sh

# For extremely long documents
MODEL_NAME="intfloat/multilingual-e5-large" \
MAX_EMBED_LEN=3072000 \
./service.sh
```

### 测试长文本嵌入

运行全面的测试客户端:

```bash
python client.py
```

## 文件

| 文件 | 描述 |
| ---- | ----------- |
| `service.sh` | 启动服务器启动脚本 |
| `client.py` | 长文本嵌入的全面测试客户端 |

## ️ 配置

### 服务器配置

碎片加工的关键参数在`--pooler-config`中:

```json
{
  "pooling_type": "MEAN",
  "use_activation": true,
  "enable_chunked_processing": true,
  "max_embed_len": 3072000
}
```

记住!
    `pooling_type` sets the model's own pooling strategy for processing within each chunk and must be one of `CLS`, `LAST` or `MEAN`. `service.sh` accepts `POOLING_TYPE=auto` and resolves it to one of these before building the config. The cross-chunk aggregation automatically uses MEAN strategy when input exceeds the model's native maximum length.

#### 碎片处理行为

在输入超过模型原始最大长度时,切片加工使用MEAN聚合**:

| 组件 | 行为 | 描述 |
| --------- | -------- | ----------- |
| 在小块中 | 模特的本地集团 | 使用模型的配置聚合策略 |
| **跨零件集成** | 总是意味着 | 基于零件代币计数的权重平均值 |
| ** 性能** | 最佳 | 所有被加工的部分,以实现完整的语义覆盖 |

### 环境变量

| 变量 | 默认 | 描述 |
| -------- | ------- | ----------- |
| `MODEL_NAME` | `intfloat/multilingual-e5-large` | 使用的嵌入模型 (支持多个模型) |
| `PORT` | `31090` | 服务器端口 |
| `GPU_COUNT` | `1` | 使用的GPU数量 |
| `MAX_EMBED_LEN` | `3072000` | 最长嵌入输入长度 (支持非常长的文档) |
| `POOLING_TYPE` | `auto` | 模型的原生聚合类型:`auto`,`MEAN` ,`CLS`和`LAST` (仅影响分片聚合,而不是分片聚集) |
| `API_KEY` | `EMPTY` | 验证 API 密钥 |

## 如何运行

1. **增强输入验证**:`max_embed_len`允许在环境变量的情况下接受超过`max_model_len`的输入
2. **智能拼音**:文本根据`max_position_embeddings`分为维护语义完整性
3. **统一处理**:通过模型使用其配置的聚合策略进行单独处理的所有块
4. **MEAN集成**:当输入超过模型的原始长度时,使用基于代币计数的权重平均值组合结果对所有块进行组合
5. **一致的输出**:最终嵌入保持与标准加工相同的维度

### 输入长度处理

- **在max_embed_len内**:输入被接受和处理 (高达3M+代币)
- **过剩max_position_embeddings**:零碎加工自动启动
- **超过max_embed_len**:输入被拒绝,明确的错误信息
- **不需要环境变量**:没有`VLLM_ALLOW_LONG_MAX_MODEL_LEN`的功能

### 非常长的文本支持

通过`MAX_EMBED_LEN=3072000`,您可以处理:

- **学术论文**:含引用的完整研究论文
- **法律文件**:完整的合同和法律文本
- **书籍**:全章或小书籍
- **代码库**:大型代码库和文档

## 性能特征

### 碎片加工性能

| 面貌 | 行为 | 性能 |
| ------ | -------- | ----------- |
| **碎片加工** | 所有用本土聚合处理的碎片 | 与输入长度一致 |
| ** 交叉集成** | 平均重量平均值 | 最低的上线费用 |
| **记忆使用** | 比例于块数量 | 适度,可扩展 |
| **语义质量** | 完整的文本覆盖 | 适用于长文档 |

## 测试案例

试验客户证明:

- ✅ **短文本**:正常处理 (基线)
- ✅ **中文**:单片加工
- ✅ **长短文本**:多部分处理,并聚合
- ✅ **非常长的文本**:许多块处理
- ✅ **极长文本**:文件级处理 (100K+代币)
- ✅ **批量处理**:混合长度输入在一个请求中
- ✅ **一致性**:跨行业可复制的结果

## 解决问题

### 常见的问题

1. **碎片加工不允许**:

   ```log
   ValueError: This model's maximum position embeddings length is 4096 tokens...
   ```

   **解决方案**:确保`enable_chunked_processing: true`在聚合器配置中

2. **输入超过max_embed_len**:

   ```log
   ValueError: This model's maximum embedding input length is 3072000 tokens...
   ```

   **解决方案**:在聚合器配置中增加`max_embed_len`或减少输入长度

3. **记忆错误**:

   ```log
   RuntimeError: CUDA out of memory
   ```

   **解决方案**:通过调整模型的`max_position_embeddings`来减少部分尺寸或使用更少的GPU

4. **缓慢的加工**:
   **预期**:长短文本由于多次推断调用需要更多时间

### 调试信息

服务器日志显示了部分处理活动:

```log
INFO: Input length 150000 exceeds max_position_embeddings 4096, will use chunked processing
INFO: Split input of 150000 tokens into 37 chunks (max_chunk_size: 4096)
```

## 贡献

扩展零碎加工支持到其他嵌入式模型:

1. 检查模型与集成架构兼容性
2. 用各种文本长度进行测试
3. 与单片加工相比验证嵌入质量
4. 提交试验案例和文件更新的 PR

## 改进的功能

### max_embed_len参数

新的`max_embed_len`参数提供:

- **简化配置**:不需要`VLLM_ALLOW_LONG_MAX_MODEL_LEN`环境变量
- **灵活的输入验证**:接受超过`max_model_len`到`max_embed_len`的输入
- **极端长度支持**:处理数百万代币的文件
- ** 清晰的错误信息**:输入超过限制时更好的反
- **后退兼容性**:现有配置继续运行
