# k-transfer-webdav

K 语言的远程目录操作库。**实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

PROPFIND Depth 1，读取 D 前缀的多状态响应中原始 href，以换行分隔。未解码 XML 实体和属性状态。调用方管理已连通的套接字及超时。仅本地 HTTP/1.1 模拟，要求 Content-Length，正文上限 1 MiB。无 TLS 或真实服务验证。

## 使用

```k
import transfer_webdav from "kense-labs/k-transfer-webdav@main";
```

[实际接口](transfer_webdav.k) · [端到端调用示例](tests/e2e.k) · [有限域验证与反例](verification/README.md)

```sh
k run tests/e2e.k
k run verification/model.k
```

验证域为0 至 7 资源与数量预算，失败不返回部分结果。 [原始设计](DESIGN.md)、[接口提案](API.md)与[验收规划](ACCEPTANCE.md)用于追踪后续工作，未覆盖的能力不计为已实现。
