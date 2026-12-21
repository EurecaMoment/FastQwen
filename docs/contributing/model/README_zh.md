[English](README.md)

# 总结

很重要!
    Many decoder language models can now be automatically loaded using the [Transformers modeling backend](../../models/supported_models.md#transformers) without having to implement them in vLLM. See if `vllm serve <model>` works first!

vLLM模型是专业的[PyTorch](https://pytorch.org/)]模型,利用各种[](../../features/README.md#compatibility-matrix)特征]来优化其性能.

将模型集成到vLLM的复杂性严重取决于模型的架构.
如果模型与vLLM中的现有模型共享类似的架构,则该过程相当简单.
然而,对于包括新运营商 (例如,新的注意力机制) 的模型来说,这可能更复杂.

阅读下列页面以获取一步步指南:

- [基本模型](basic.md)
- [ Model](registration.md) 的注册
- [测试单位](tests.md)
- [多模支持](multimodal.md)
- [语文支持](transcription.md)

一个小提议
    If you are encountering issues while integrating your model into vLLM, feel free to open a [GitHub issue](https://github.com/vllm-project/vllm/issues)
    or ask on our [developer slack](https://slack.vllm.ai).
    We will be happy to help you out!
