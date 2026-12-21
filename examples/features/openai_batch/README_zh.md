[English](README.md)

# 无线传输与OpenAI批量文件格式

```{important}
This is a guide to performing batch inference using the OpenAI batch file format, **not** the complete Batch (REST) API.
```

## 文件格式

OpenAI批量文件格式由一系列 json 对象组成,在新的行上.

[请参见一个示例文件.](https://github.com/vllm-project/vllm/blob/main/examples/features/openai_batch/openai_example_batch.jsonl)

每一行代表一个单独的请求.详细见[OpenAI包装参考](https://platform.openai.com/docs/api-reference/batch/requestInput)].

```{note}
We currently support `/v1/chat/completions`, `/v1/completions`, `/v1/embeddings`,
`/score`, `/rerank`, `/v1/audio/transcriptions`, and `/v1/audio/translations`
endpoints. Score and rerank match any URL ending in `/score` or `/rerank`, such as
`/v1/score`.
```

## 预先要求

* 本文中的例子使用`meta-llama/Meta-Llama-3-8B-Instruct`.
    * 创建一个 [用户访问代币](https://huggingface.co/docs/hub/en/security-tokens)
    * 在机器上安装代币 (运行`hf auth login`).
    * 通过 [访问模型卡](https://huggingface.co/meta-llama/Meta-Llama-3-8B-Instruct)并同意条款和条件]获取封闭模型.

## 举例1:使用本地文件运行

### 步骤1:创建批量文件

要跟随这个例子,你可以下载示例批量,或者在工作目录中创建自己的批量文件.

```bash
wget https://raw.githubusercontent.com/vllm-project/vllm/main/examples/features/openai_batch/openai_example_batch.jsonl
```

一旦你创建了你的批量文件,它应该像这样.

```bash
cat examples/features/openai_batch/openai_example_batch.jsonl
{"custom_id": "request-1", "method": "POST", "url": "/v1/chat/completions", "body": {"model": "meta-llama/Meta-Llama-3-8B-Instruct", "messages": [{"role": "system", "content": "You are a helpful assistant."},{"role": "user", "content": "Hello world!"}],"max_completion_tokens": 1000}}
{"custom_id": "request-2", "method": "POST", "url": "/v1/chat/completions", "body": {"model": "meta-llama/Meta-Llama-3-8B-Instruct", "messages": [{"role": "system", "content": "You are an unhelpful assistant."},{"role": "user", "content": "Hello world!"}],"max_completion_tokens": 1000}}
```

### 第二步:运行批量

批发运行工具的设计是从命令行中使用的.

你可以用下列命令运行批量,将其结果写入一个名为`results.jsonl`的文件

```bash
python -m vllm.entrypoints.launchers.run_batch \
    -i examples/features/openai_batch/openai_example_batch.jsonl \
    -o results.jsonl \
    --model meta-llama/Meta-Llama-3-8B-Instruct
```

或使用命令行:

```bash
vllm run-batch \
    -i examples/features/openai_batch/openai_example_batch.jsonl \
    -o results.jsonl \
    --model meta-llama/Meta-Llama-3-8B-Instruct
```

### 步骤3:检查结果

你现在应该得到你的结果 `results.jsonl` 你可以通过跑步来检查结果 `cat results.jsonl`

答案按输入顺序编写,随着批量运行.
运行开始时会缩短;如果运行部分失败,则会保持响应
输入的第一行,所以在处理前检查出口代码
为了恢复,再运行输入行,
输出URL是
在运行成功后才上传.

```bash
cat results.jsonl
{"id":"vllm-383d1c59835645aeb2e07d004d62a826","custom_id":"request-1","response":{"id":"cmpl-61c020e54b964d5a98fa7527bfcdd378","object":"chat.completion","created":1715633336,"model":"meta-llama/Meta-Llama-3-8B-Instruct","choices":[{"index":0,"message":{"role":"assistant","content":"Hello! It's great to meet you! I'm here to help with any questions or tasks you may have. What's on your mind today?"},"logprobs":null,"finish_reason":"stop","stop_reason":null}],"usage":{"prompt_tokens":25,"total_tokens":56,"completion_tokens":31}},"error":null}
{"id":"vllm-42e3d09b14b04568afa3f1797751a267","custom_id":"request-2","response":{"id":"cmpl-f44d049f6b3a42d4b2d7850bb1e31bcc","object":"chat.completion","created":1715633336,"model":"meta-llama/Meta-Llama-3-8B-Instruct","choices":[{"index":0,"message":{"role":"assistant","content":"*silence*"},"logprobs":null,"finish_reason":"stop","stop_reason":null}],"usage":{"prompt_tokens":27,"total_tokens":32,"completion_tokens":5}},"error":null}
```

## 举例2:使用远程文件

批发运行器支持通过http/https.访问的远程输入和输出URL

例如,如果要运行我们位于`https://raw.githubusercontent.com/vllm-project/vllm/main/examples/features/openai_batch/openai_example_batch.jsonl`的输入文件,你可以运行

```bash
python -m vllm.entrypoints.launchers.run_batch \
    -i https://raw.githubusercontent.com/vllm-project/vllm/main/examples/features/openai_batch/openai_example_batch.jsonl \
    -o results.jsonl \
    --model meta-llama/Meta-Llama-3-8B-Instruct
```

或使用命令行:

```bash
vllm run-batch \
    -i https://raw.githubusercontent.com/vllm-project/vllm/main/examples/features/openai_batch/openai_example_batch.jsonl \
    -o results.jsonl \
    --model meta-llama/Meta-Llama-3-8B-Instruct
```

## 例子3:与 AWS S3 集成

我们建议使用预签的URL,

[了解更多关于S3预签名的URL在这里]

### 额外的先决条件

* [创建一个S3桶](https://docs.aws.amazon.com/AmazonS3/latest/userguide/creating-bucket.html).
* 运行`pip install awscli` (`awscli`) 包,以配置您的凭证,并互动使用s3.
    * [设置您的凭证](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-quickstart.html).
* 其他 `boto3`  Python 包 (运行 `pip install boto3` ) 生成预签的URL.

### 步骤1:上传输入脚本

要跟随这个例子,你可以下载示例批量,或者在工作目录中创建自己的批量文件.

```bash
wget https://raw.githubusercontent.com/vllm-project/vllm/main/examples/features/openai_batch/openai_example_batch.jsonl
```

一旦你创建了你的批量文件,它应该像这样.

```bash
cat examples/features/openai_batch/openai_example_batch.jsonl
{"custom_id": "request-1", "method": "POST", "url": "/v1/chat/completions", "body": {"model": "meta-llama/Meta-Llama-3-8B-Instruct", "messages": [{"role": "system", "content": "You are a helpful assistant."},{"role": "user", "content": "Hello world!"}],"max_completion_tokens": 1000}}
{"custom_id": "request-2", "method": "POST", "url": "/v1/chat/completions", "body": {"model": "meta-llama/Meta-Llama-3-8B-Instruct", "messages": [{"role": "system", "content": "You are an unhelpful assistant."},{"role": "user", "content": "Hello world!"}],"max_completion_tokens": 1000}}
```

现在把你的批量文件上传到你的S3桶.

```bash
aws s3 cp examples/features/openai_batch/openai_example_batch.jsonl s3://MY_BUCKET/MY_INPUT_FILE.jsonl
```

### 第二步:生成预签的URL

预签的URL只能通过SDK生成.您可以运行下面的python脚本来生成预签的 URL.请确保将`MY_BUCKET`,`MY_INPUT_FILE.jsonl`和`MY_OUTPUT_FILE.jsonl`的位置持有器取代为您的桶和文件名称.

(脚本是从<https://github.com/awsdocs/aws-doc-sdk-examples/blob/main/python/example_code/s3/s3_basics/presigned_url.py>中改编的)

```python
import boto3
from botocore.exceptions import ClientError

def generate_presigned_url(s3_client, client_method, method_parameters, expires_in):
    """
    Generate a presigned Amazon S3 URL that can be used to perform an action.

    :param s3_client: A Boto3 Amazon S3 client.
    :param client_method: The name of the client method that the URL performs.
    :param method_parameters: The parameters of the specified client method.
    :param expires_in: The number of seconds the presigned URL is valid for.
    :return: The presigned URL.
    """
    try:
        url = s3_client.generate_presigned_url(
            ClientMethod=client_method,
            Params=method_parameters,
            ExpiresIn=expires_in,
        )
    except ClientError:
        raise
    return url


s3_client = boto3.client("s3")
input_url = generate_presigned_url(
    s3_client,
    "get_object",
    {"Bucket": "MY_BUCKET", "Key": "MY_INPUT_FILE.jsonl"},
    expires_in=3600,
)
output_url = generate_presigned_url(
    s3_client,
    "put_object",
    {"Bucket": "MY_BUCKET", "Key": "MY_OUTPUT_FILE.jsonl"},
    expires_in=3600,
)
print(f"{input_url=}")
print(f"{output_url=}")
```

这个脚本应该输出

```text
input_url='https://s3.us-west-2.amazonaws.com/MY_BUCKET/MY_INPUT_FILE.jsonl?AWSAccessKeyId=ABCDEFGHIJKLMNOPQRST&Signature=abcdefghijklmnopqrstuvwxyz12345&Expires=1715800091'
output_url='https://s3.us-west-2.amazonaws.com/MY_BUCKET/MY_OUTPUT_FILE.jsonl?AWSAccessKeyId=ABCDEFGHIJKLMNOPQRST&Signature=abcdefghijklmnopqrstuvwxyz12345&Expires=1715800091'
```

### 步骤3:使用预签的URL来运行批量运行器

现在可以运行批量运行器,使用上一节生成的URL.

```bash
python -m vllm.entrypoints.launchers.run_batch \
    -i "https://s3.us-west-2.amazonaws.com/MY_BUCKET/MY_INPUT_FILE.jsonl?AWSAccessKeyId=ABCDEFGHIJKLMNOPQRST&Signature=abcdefghijklmnopqrstuvwxyz12345&Expires=1715800091" \
    -o "https://s3.us-west-2.amazonaws.com/MY_BUCKET/MY_OUTPUT_FILE.jsonl?AWSAccessKeyId=ABCDEFGHIJKLMNOPQRST&Signature=abcdefghijklmnopqrstuvwxyz12345&Expires=1715800091" \
    --model meta-llama/Meta-Llama-3-8B-Instruct
```

或使用命令行:

```bash
vllm run-batch \
    -i "https://s3.us-west-2.amazonaws.com/MY_BUCKET/MY_INPUT_FILE.jsonl?AWSAccessKeyId=ABCDEFGHIJKLMNOPQRST&Signature=abcdefghijklmnopqrstuvwxyz12345&Expires=1715800091" \
    -o "https://s3.us-west-2.amazonaws.com/MY_BUCKET/MY_OUTPUT_FILE.jsonl?AWSAccessKeyId=ABCDEFGHIJKLMNOPQRST&Signature=abcdefghijklmnopqrstuvwxyz12345&Expires=1715800091" \
    --model meta-llama/Meta-Llama-3-8B-Instruct
```

### 步骤4:查看结果

您的结果现在在S3上.

```bash
aws s3 cp s3://MY_BUCKET/MY_OUTPUT_FILE.jsonl -
```

## 实例4:使用嵌入式端点

### 额外的先决条件

* 确保您使用`vllm >= 0.5.5`.

### 步骤1:创建批量文件

添加嵌入请求到批量文件中.以下是一个例子:

```text
{"custom_id": "request-1", "method": "POST", "url": "/v1/embeddings", "body": {"model": "intfloat/e5-mistral-7b-instruct", "input": "You are a helpful assistant."}}
{"custom_id": "request-2", "method": "POST", "url": "/v1/embeddings", "body": {"model": "intfloat/e5-mistral-7b-instruct", "input": "You are an unhelpful assistant."}}
```

您甚至可以在批量文件中混合聊天完成和嵌入请求,只要您使用的模型支持聊天完成与嵌入 (请注意所有请求都必须使用相同的模型).

### 第二步:运行批量

你可以使用以前的命令运行批量.

### 步骤3:检查结果

你可以通过运行`cat results.jsonl`来检查结果

```bash
cat results.jsonl
{"id":"vllm-db0f71f7dec244e6bce530e0b4ef908b","custom_id":"request-1","response":{"status_code":200,"request_id":"vllm-batch-3580bf4d4ae54d52b67eee266a6eab20","body":{"id":"embd-33ac2efa7996430184461f2e38529746","object":"list","created":444647,"model":"intfloat/e5-mistral-7b-instruct","data":[{"index":0,"object":"embedding","embedding":[0.016204833984375,0.0092010498046875,0.0018358230590820312,-0.0028228759765625,0.001422882080078125,-0.0031147003173828125,...]}],"usage":{"prompt_tokens":8,"total_tokens":8,"completion_tokens":0}}},"error":null}
...
```

## 举例5:使用分数终点

### 额外的先决条件

* 确保您使用`vllm >= 0.7.0`.

### 步骤1:创建批量文件

添加分数请求到您的批量文件中.以下是一个例子:

```text
{"custom_id": "request-1", "method": "POST", "url": "/v1/score", "body": {"model": "BAAI/bge-reranker-v2-m3", "queries": "What is the capital of France?", "documents": ["The capital of Brazil is Brasilia.", "The capital of France is Paris."]}}
{"custom_id": "request-2", "method": "POST", "url": "/v1/score", "body": {"model": "BAAI/bge-reranker-v2-m3", "queries": "What is the capital of France?", "documents": ["The capital of Brazil is Brasilia.", "The capital of France is Paris."]}}
```

您可以在批量文件中混合聊天完成,嵌入和分数请求,只要您使用的模型支持它们 (请注意,所有请求都必须使用相同的模型).

### 第二步:运行批量

你可以使用以前的命令运行批量.

### 步骤3:检查结果

你可以通过运行`cat results.jsonl`来检查结果

```bash
cat results.jsonl
{"id":"vllm-f87c5c4539184f618e555744a2965987","custom_id":"request-1","response":{"status_code":200,"request_id":"vllm-batch-806ab64512e44071b37d3f7ccd291413","body":{"id":"score-4ee45236897b4d29907d49b01298cdb1","object":"list","created":1737847944,"model":"BAAI/bge-reranker-v2-m3","data":[{"index":0,"object":"score","score":0.0010900497436523438},{"index":1,"object":"score","score":1.0}],"usage":{"prompt_tokens":37,"total_tokens":37,"completion_tokens":0,"prompt_tokens_details":null}}},"error":null}
{"id":"vllm-41990c51a26d4fac8419077f12871099","custom_id":"request-2","response":{"status_code":200,"request_id":"vllm-batch-73ce66379026482699f81974e14e1e99","body":{"id":"score-13f2ffe6ba40460fbf9f7f00ad667d75","object":"list","created":1737847944,"model":"BAAI/bge-reranker-v2-m3","data":[{"index":0,"object":"score","score":0.001094818115234375},{"index":1,"object":"score","score":1.0}],"usage":{"prompt_tokens":37,"total_tokens":37,"completion_tokens":0,"prompt_tokens_details":null}}},"error":null}
```
