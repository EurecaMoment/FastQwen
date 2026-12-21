[English](README.md)

# 重量转移

在增强学习 (RL) 工作流程中,vLLM提供了一个可插电的权重转移系统,用于从训练过程中同步模型权重到推理引擎.这对于RLHF,GRPO和其他在线RL方法至关重要,其中政策模型在训练期间不断更新,更新的权重必须反映在推广生成的推理引器中.

## 建筑

重量转移有**两个发动机,每个过程一个**,它们是对称:

| | 培训过程 | 输入工作者 |
| --- | --- | --- |
| 类型 | `TrainerWeightTransferEngine` | `WeightTransferEngine` |
| 由 | `WeightTransferTrainerFactory.trainer_init(...)` | 从`WeightTransferConfig`的vLLM |
| 驾驶员 | `send_weights()` | 下面的四阶段协议 |
| 持有 | 通信器,转移计划,电线接入器 | 通信器,目标模型 |

训练引擎具有状态:它拥有通信器和电线配件,
根据 [`WeightSource`](base.md#weightsource)的权重,并驱动推断
通过一个 [`VLLMWeightSyncClient`](base.md#vllmweightsyncclient). 训练员
代码从来不需要知道运输,也从来没有需要线程转移状态
每次轮回一次`send_weights()`通话.

在帽子底下,每个轮子都是相同的**四阶段协议**,
代表您的发动机驱动:

1. **初始化** (`init_weight_transfer_engine`):建立了培训人员和推断人员之间的通信道. 在培训循环开始之前,从`trainer_init`发出一次电话.
2. **开始** (`start_weight_update`):准备推断引擎进行重量更新.
3. **重量更新** (`update_weights`):转移更新的重量.可能一次或多次调用 (例如分量转移).
4. **完成** (`finish_weight_update`):完成更新 (例如运行检查点格式权重后处理).所有权重转移后一次调用.

## 现有背景

| 后端 | 交通 | 使用案例 |
| ------- | --------- | -------- |
| [NCCL](nccl.md) | 广播电台 | 训练和推断的单独GPU |
| [IPC](ipc.md)] | CUDA 接器 | 在同一GPU上进行定位训练和推断 |
| [sparse_nccl](nccl.md#sparse-nccl) | 广播电台 | 检查点坐标稀重贴片 |
| [sharded_rdt](sharded_rdt.md) | NIXL / 射线直送 (基于拉动) | 非常大的模型,每个工人只需要自己的分片 (专家平行化的MOE) |
| [nccl_m2n](m2n.md) | NCCL M2N复硬化 | 训练师和推理使用不同的碎片布局 |
| [模型Express](modelexpress.md) | 基于ModelExpress版本的转移 | 安装不可变的发布权重版本,包括物体存储检查点和地带 |

## 快速启动

### 推理侧面

推断方面只需要一个后端名称.
训练师决定,在初步握手时发送.

```python
from vllm import LLM
from vllm.config import WeightTransferConfig

llm = LLM(
    model="my-model",
    # Other backends: "ipc", "sparse_nccl", "sharded_rdt", "nccl_m2n".
    weight_transfer_config=WeightTransferConfig(backend="nccl"),
)
```

或,在网上服务:

```bash
vllm serve my-model \
    --weight-transfer-config '{"backend": "nccl"}'
```

### 训练者侧面

打造发动机一次,然后每次调用`send_weights()`一次:

```python
from vllm.distributed.weight_transfer import (
    ModuleSource,
    HTTPVLLMWeightSyncClient,
    WeightTransferTrainerFactory,
)
from vllm.distributed.weight_transfer.nccl_engine import NCCLTrainerInitInfo

# Once, before the training loop.
engine = WeightTransferTrainerFactory.trainer_init(
    init_info=NCCLTrainerInitInfo(
        master_address=master_address,
        master_port=master_port,
        world_size=world_size,   # trainer + all inference workers
        rank=0,                  # this trainer rank; rank 0 is the sender
        packed=True,
    ),
    client=HTTPVLLMWeightSyncClient("http://localhost:8000"),
    source=ModuleSource(model),
)

# Once per weight sync.
for step in range(num_steps):
    train_one_step(model)
    engine.send_weights()
```

`send_weights()` 驱动器开始 →更新 →结尾在推理侧 *和*
数据平面传输,包括任何同时的后端需求 (NCCL,为
例如,必须同时运行工人`update_weights`
由于两个会议在同一NCCL电话中.

在训练者方面没有`backend=`论点:每个`TrainerInitInfo`
亚类声明其自己的`backend`,并由工厂发送.

## 每个环境都在哪里生活

训练师是任何双方都必须同意的事实的唯一来源
这就是内部化的主要规则:

| 设置 | 活着 | 备忘录 |
| ------- | -------- | ----- |
| 后端,推理侧 | `WeightTransferConfig(backend=...)` | 简单的字符串选择器 是所有这个配置包含的 |
| 后端,训练者侧 | `init_info.backend` | 每个初始信息上都有一个`ClassVar`;从来没有通过手动 |
| 电线参数 (`packed`,缓冲尺寸) | 后端的`TrainerInitInfo` | 训练员在`trainer_init`期间将它们传递给工人,所以双方不能不同意. |
| 发送的重量 | a [`WeightSource`](base.md#weightsource) | 通常是为你的框架写的;`ModuleSource(model)`涵盖模块,每个级别都包含整体 (平面,FSDP,DTensor) |
| 每轮的有效载荷 | 后端的更新信息 | 由发动机构建 (从`source.metadata`,或从一个三角形后端的每轮有效载荷);你从来没有构建它 |

记住!
    Wire params are deliberately *not* on `WeightTransferConfig` and *not* on the
    per-round update info. Because the trainer ships them at init and the worker
    reads what it was told, a mismatched `packed` flag between the two sides is
    unrepresentable rather than merely discouraged.

## 多级训练师

对于分碎的训练员 (FSDP,TP/PP/EP), **每个训练员级别都构建了发动机和
电话 `send_weights()` **. 排名0是发送器:只有它拥有通信器,
没有发送器的排列仍然反复
其他 `WeightSource` 它们的参数,因为
参数通常本身是所有者之间的集体 (FSDP)
一个Megatron出口的`full_tensor()`全集)
哪个行列拥有哪个参数被声明在
[`ParamMeta.owners`](base.md#parammeta-ownership-and-layout).
只有 [分开的 RDT](sharded_rdt.md)和 [NCCL](nccl.md#broadcasting-ranks)]
接受具有不同参数的等级,例如流程阶段.
在此之前,像NCCL M2N一样,
需要所有属于0级或每个级别的参数 (参见每个后端的参数)
限制)

通过每个进程的`rank`在 init信息上. 它是明确的,而不是读取
在全球进程组中,一旦多个组 (FSDP / TP /
PP/ EP) 存在.

```python
engine = WeightTransferTrainerFactory.trainer_init(
    init_info=NCCLTrainerInitInfo(... rank=torch.distributed.get_rank()),
    client=client,
    source=ModuleSource(model),
)
engine.send_weights()  # called on every rank
```

## 没有教练的新模式

在连接RL之前,检查重量更新是否适用于新模型
查询点发布者和重量更新验证器](https://github.com/vllm-project/vllm/tree/vllm-state-transition-verifier/tools/state_transition_verifier)
`vllm-state-transition-verifier`分支推进了当地Hugging Face检查站
在一个运行`vllm serve`上NCCL,没有教练,并比较
在更新之前和之后,请使用:

```bash
git fetch origin vllm-state-transition-verifier
git checkout FETCH_HEAD -- tools/state_transition_verifier
```

开始从`tools/state_transition_verifier/README.md`.

## API 终点

当运行vLLM作为HTTP服务器时,以下终端点可用于重量转移.`HTTPVLLMWeightSyncClient`为您说了前五个.训练师也可以直接实现该协议,而不需要进口vLLM:请参阅[NCCL](nccl.md#trainer-without-vllm-over-http)和[IPC](ipc.md#trainer-without-vllm-over-http)]中的电缆合约. 这使得训练员与vLLM脱而出:它不需要vLLM安装或版本针,只需要此文档的HTTP和线程合同,因此训练员和服务器可以独立升级 (像JAX这样的非PyTorch训练员也可以使用它).

| 终点 | 方法 | 描述 |
| -------- | ------ | ----------- |
| `/init_weight_transfer_engine` | 邮件 | 启动重量转移引擎,使用后端特定信息 |
| `/start_weight_update` | 邮件 | 启动体重更新 |
| `/update_weights` | 邮件 | 转移一个配合后端特定的元数据的权重 |
| `/finish_weight_update` | 邮件 | 完成更新,并可选择承诺其`weight_version` |
| `/shutdown_weight_transfer_engine` | 邮件 | 释放传输道,而不停止推断 |
| `/update_weight_version` | 邮件 | 更新`weight_version`而不改变模型权重 |
| `/weight_info` | 获取 | 获取最新的承诺体重版本 |
| `/pause` | 邮件 | 在重量同步之前暂停生成,以处理飞行请求 |
| `/resume` | 邮件 | 重量同步后的简历生成 |
| `/get_world_size` | 获取 | 获取推断工作人员数量 (用于NCCL世界规模计算) |

记住!
    The HTTP weight transfer endpoints require `VLLM_SERVER_DEV_MODE=1` to be set.

警告!
    If `/update_weights` fails, the model is left mid-reload while `/health`
    stays 200, and `/finish_weight_update` is rejected. Before generating again,
    resend a full `/start_weight_update` → `/update_weights` →
    `/finish_weight_update` (see [#57854](https://github.com/vllm-project/vllm/pull/57854)).

Rust前端的可选gRPC `Control`服务对可信赖的侧车进行相同的暂停,睡眠,重量转移和重量版本生命周期进行了曝光.`ServerInfo.rl_capabilities`响应报告了重量转换和睡眠模式是否配置.后端特定的`init_info`和`update_info`仍然是JSON元数据;模型光器继续在配置的NCCL,IPC,稀疏-NCCL或碎片式RDT运输中移动.

## 扩大系统

系统的每个部分都可替换:你发送的重量 (`WeightSource`),
控制飞机运输 (`VLLMWeightSyncClient`) 和运输
它们本身 (两个引擎ABC,每个都有自己的工厂注册表).
[基础类](base.md).
