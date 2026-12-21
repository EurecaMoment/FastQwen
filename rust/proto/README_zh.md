[English](README.md)

# gRPC协议

这本目录是vLLM的gRPC方案的常规来源.

查看[文本并行部署](../../docs/serving/context_parallel_deployment.md)
在Python和`Control.GetServerInfo`中有效注意区块尺寸的元数据.

系统更新不再在Buf Schema Registry上发布.
应该使用crates.io的`vllm-proto`;
在本目录中的`.proto`文件中的绑定.
对于拉动请求的方案,包括叉子.

## 腐蚀盒

`vllm-proto`将所有API的Prost消息类型和Tonic客户端和服务器模块曝光:

```toml
[dependencies]
vllm-proto = "0.7"
```

例如,进口`vllm_proto::inference_client::InferenceClient`,
`vllm_proto::control_client::ControlClient`, or
`vllm_proto::render_client::RenderClient` 现在,我们要去. vLLM 前端使用同一个盒子.
该包包含了正规的`.proto`文件,并生成在
使用`protox`和`tonic-prost-build`的编译.
凭证,vLLM现货,或单独安装的`protoc`.

### 版本和发行

箱子有自己的版本在`Cargo.toml`,独立于vLLM版本
随着移动操作,请将其放开.
需要一个新的版本. 审查两者
在选择版本弹时,耐磨API和protobuf线的兼容性;
一个电线兼容的方案添加仍然可以打破腐蚀调用器.

在拉动请求和释放中,`cargo-semver-checks`将箱子与其
最新发布的版本. 包含任何需要的版本突破在协议中
检查在首次手册出版后可用.

1. 在 `rust/proto/Cargo.toml` 中更新盒子版本,并更新`rust/Cargo.lock`.
2. 运行`cargo publish --manifest-path rust/proto/Cargo.toml --locked --dry-run`
   记录测试的vLLM版本或修改
   发布说明书;单独匹配的箱版本无法确定运行时间兼容性.
3. 在变化合并后,在该提交上创建一个`proto-v<version>`标签.
   其他 `proto-crate.yml` 工作流量检查标签是否与盒子版本相匹配,
   验证包裹,并将其发布到crates.io.

没有计划的盒子发布. 只有拉取请求和手动工作流程运行
检查包装,包括叉子.
标签工作流程;crates.io版本不能被覆盖.

### 编辑器设置

一个vLLM维护人员必须发布第一份版本并确定箱子的所有者.
对于后续版本,配置[crates.io Trusted Publishing](https://crates.io/docs/trusted-publishing)]
对于存储器`vllm-project/vllm`,工作流程`proto-crate.yml`和环境
`crates-io` 设置这个 GitHub 环境 `proto-v*` 释放标签.
只有在上游存储库中的标签按才能发布; 叉子无法获得
发布证书.
