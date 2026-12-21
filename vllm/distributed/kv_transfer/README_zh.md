[English](README.md)


# 分布式KV缓存传输

这种文件在vLLM实例中实现分布式KV缓存传输.
目前,主要使用情况是分类预填.

## 抽象

在KV缓存传输中,包含三个抽象层:

- 电源流程:用于火传输的FIFO流程.关键API:`send_tensor`和`recv_tensor`.
- KV搜索缓冲器:为KV缓存的搜索缓存器.关键:代币,值:KV缓冲器 (and/or隐藏状态).关键API:`insert`和`drop_select` (类似于SQL语义).
- KV连接器:连接KV管和KV查找缓冲器到vLLM的连接器.关键API:`send_kv_caches_and_hidden_states`和`recv_kv_caches_and_hidden_states`.

为什么我们需要KV查找缓冲器:FIFO管本身不够,因为预填vLLM工作者可能会处理请求的顺序与解码vLLM的工作者相比.假设QPS真的很高,预填工作者可能处理请求的順序A -> B -> C,但解码工作者可能首先处理请求C.这不是FIFO pipe可以自然处理的情况,所以我们提供KV查询缓冲器来帮助翻译FIFO到搜索缓冲器.

注意:KV流程层可以绕过:如果您的分布式流程
通信服务已经支持基于关键值的搜索 (如 redis或
据RDMA数据库).

注意:如果你不仅想转移KV缓存,还要调整vLLM的模型执行流程 (例如,允许vLLM在某些代币上接收KV缓藏,并在剩余代币上预填),你可以绕过KV管层和KV查找缓冲层,并直接实现在KV连接器层上. 请记住,由于vLLM的模型输入不断变化,当vLLM有新的更新时,这种实现可能会被破坏.

## 分类式预填料

在 [本目录](../../../examples/disaggregated)]中可以找到使用例.

这里是我们如何运行分类预填表的图表.

![Disaggregated prefill workflow](./disagg_prefill_workflow.jpg)
