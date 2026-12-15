# ggtree.skills

[English](README.md) · 中文

这个开发仓库提供七个 Agent Skills 和两个 MCP 接入方式，用于检查树图的样本对应关系、置入不确定性与空间坐标。绘图与计算示例使用合成数据，尚无正式 Release。

**合成示例**　[矩形图](examples/results/rectangular/tree.png) · [环形图](examples/results/placements/tree.png) · [置入输入](examples/placements.json) · [空间合成网格](examples/results/overlay.png) · [等行数错配回执](examples/results/mismatch-error.json)

[公开评测方案](benchmark/PROTOCOL.md) · [逐例结果](benchmark/pilot.csv) · [置入选边对照](benchmark/treeio-check.csv)

## 怎样选择技能

| 场景 | 技能 | 必须交付 |
|---|---|---|
| 查当前 API、排查版本差异 | [ggtree-docs](skills/ggtree-docs/SKILL.md) | Context7 来源、实际返回版本、本机 R 核验 |
| 核对论文方法、图表及结论 | [ggtree-papers](skills/ggtree-papers/SKILL.md) | DOI、章节或图号、证据范围 |
| 导入带注释的树和置入结果 | [treeio-ingest](skills/treeio-ingest/SKILL.md) | 来源、原对象、候选边、筛选损失与权重 |
| 叶节点属性与重复观测 | [ggtree-annotate](skills/ggtree-annotate/SKILL.md) | 分类映射、分面位置、重载后恢复的原始值 |
| 矩形或环形多轨对齐 | [ggtree-extra-multiomics](skills/ggtree-extra-multiomics/SKILL.md) | 双向覆盖率、布局坐标、色块与环重合核验 |
| 在已配准图像上叠加独立克隆树 | [ggtreespace-pathology](skills/ggtreespace-pathology/SKILL.md) | 坐标变换、观测点与估计点分列 |
| 核对图注中的生物学推断 | [ggtree-method-review](skills/ggtree-method-review/SKILL.md) | 可支持结论、暂缓主张、补证要求 |

以本目录为项目根。项目级 `.agents/skills` 与 `.claude/skills` 都指向 `skills/`，未写入用户全局目录。支持符号链接的工作台可按项目发现。若客户端不认链接，复制单个技能目录到相应项目位置。宿主实际触发行为仍需分平台实测。

## 怎样核实一个结论

例如，`get.placements(by="best")` 一定返回最大 LWR 吗？

1. 用 [ggtree-docs](skills/ggtree-docs/references/routes.md) 通过宿主的 Context7 工具查具体函数。记录它实际返回的版本。若只返回当前文档，就用目标环境中的 R 方法核对。
2. 查[论文导读](skills/ggtree-papers/references/placement.md)，区分论文示例中的筛选规则与软件默认行为。再看[逐边对照](benchmark/treeio-check.csv)。本机 treeio 1.34.0 对 q1 返回边 0，按最大 LWR 选出边 3。
3. 需要复现时再按[资料说明](sources/README.md)获取指定版本。日常查询无需下载整个资料库。

```sh
Rscript --vanilla skills/ggtree-docs/scripts/probe.R treeio get.placements jplace
python3 sources/corpus.py live treeio R/jplace.R
```

[文献清单](sources/papers.csv)覆盖 9 篇论文。整理时取得 7 篇全文，另 2 篇只核对到摘要。[源码和书籍清单](sources/inventory.csv)区分开发版、发布版和两版专著。公开仓库保留原创导读、来源、校验值和重建工具。原文、图表及下载日志留在本地。

## 先跑一个合成样例

已在 R 4.5.2 上验证。需安装 Bioconductor 的 treeio、ggtree、ggtreeExtra 及 CRAN 的 ape、jsonlite、tibble、digest、ragg、ggplot2。空间模块另需 ggtreeSpace，读取 PNG 另需 png。以下命令在项目根执行。

```sh
Rscript --vanilla R/run.R examples/rectangular.json
Rscript --vanilla R/run.R examples/placements.json
```

运行 `Rscript --vanilla R/run.R examples/mismatch.json` 会按预期报错退出。该表和树各有六项，缺 D、多 X，匹配 5/6，不生成图。

默认在 `evidence/run-*/` 生成产物。用环境变量 `GGTREE_OUT` 设置专用、可写的输出根目录。每次运行新建目录。示例为合成数据，0.8 是演示阈值。输入是共用量纲的数值轨道，程序不会自动标准化。两个示例树不同，环形图展示的是参考树，置入查询的候选边及筛选结果在账单中，未把查询画成新增叶。

## 从图上坐标找回原值

![8 个叶节点与 18 次观测的合成示例](examples/results/traits.png)

运行 `Rscript --vanilla R/annotation-example.R`。左图按叶节点的类别着色，右图保留每次测量。以 Hazel 第二次测量为例，图上的位置为 ln(139)，约 4.93。程序保存并重新载入 RDS，通过 `facet_data` 取回 139 mg，与原始表逐项核对。它同时输出 PNG、恢复后的 CSV 和 R 会话信息。这项工作通过独立 R 技能完成。

[图表导读](skills/ggtree-papers/references/panels.md)列出论文图号及补充表位置。

## 怎样判断环是否意外重合

![前两图中的点与色块重合，只有左图要求叠加。右图使用新图层，点移到外侧。](examples/results/fruit-comparison.png)

左图要求叠加，中图要求分环。两图都把点画在 3.18、3.78，只有左图符合要求。右图用新建的图层分别添加，点移到了 3.96、4.56。这个例子说明，单看图无法判断重合是否出错。请先确定绘图意图，再核对构建坐标。

运行 `Rscript --vanilla benchmark/fruit-figure.R` 可用已安装的版本生成三图对照。[多组学技能](skills/ggtree-extra-multiomics/SKILL.md)给出了保存前的 R 检查方法。复现实验见[逐例记录](benchmark/fruit-check.csv)、[上游问题 #36](https://github.com/YuLab-SMU/ggtreeExtra/issues/36)和[修复提案 #37](https://github.com/YuLab-SMU/ggtreeExtra/pull/37)。

## MCP 接入

两种服务都提供下列工具。将示例 JSON 文件的完整内容作为字符串参数传入。工具不接收本地文件路径或任意 R 代码。

- `render_tree(request_json)` 绘制参考树，核对色块位置并审计置入。客户端与服务需共享证据目录，远程下载、鉴权和租户隔离尚待实施。
- `audit_fruit_bands(request_json)` 只读检查两层中心坐标。对照[正常分环](examples/bands.json)和[中心重合](examples/bands-collision.json)。后者在 `separate` 下返回 `BAND_COLLISION`，有意叠加时按 `overlay` 检查通过。不可为了通过校验改写用户意图。

需要 3–512 个互异的叶坐标 `tip_y`。每层每个叶有相同的 1–6 个离散轨道，数量由 `tracks` 指定。`first` 与 `second` 分别提供构建后的 `[x,y]` 数组。分环时第一层中心须全在第二层内侧或左侧。该检查不生成文件，无法确认样本身份、数值或图形边缘是否相交。

**本地 R 会话**　需要 mcptools 1.0.3 和 ellmer 0.5.2 或经验证的兼容版本。在客户端以项目根作工作目录，使用下列 stdio 命令之一。

```sh
Rscript --vanilla mcp/local.R
Rscript --vanilla mcp/local.R --active
```

第一条使用独立进程。第二条允许会话发现，先在目标 R 会话显式运行 `mcptools::mcp_session()`。多会话用 `list_r_sessions` 与 `select_r_session` 确认。没有可用会话时 mcptools 可回退至服务进程。只在受信本机启用。建议为两端设置同一独立的 `MCPTOOLS_SOCKET_DIR`，并在目标会话指定绝对路径的 `GGTREE_OUT`。活动模式执行同一输入契约，不读取任意工作区变量。

**FastMCP + rpy2**　使用 Python 3.12 与上述 R 依赖。每次请求在子进程运行，最多两个并发，90 秒超时。可运行 stdio 或本机 HTTP。

```sh
python3 -m venv .venv
. .venv/bin/activate
python -m pip install -r mcp/requirements.txt
python mcp/server.py
# HTTP 请单独启动
python mcp/server.py --http
```

若 macOS 的 rpy2 轮子链接至不同版本 R，可在启动 Python 前设置 `RPY2_CFFI_MODE=ABI` 与 `R_HOME="$(R RHOME)"`。默认地址为 `http://127.0.0.1:8000/mcp`。

**Docker**　镜像支持参考树渲染、置入审计和双图层坐标核验。构建时下载锁定的 R 源包并检查校验值。已在 Linux arm64 上验证使用缓存构建的镜像。基础镜像标签为 RELEASE_3_21，R 为 4.5.2，叠加了 Bioconductor 3.22 的 treeio 1.34.0、ggtree 4.0.5、ggtreeExtra 1.20.1。发布前需用同一发行线重建并锁定基础镜像摘要与 Python 传递依赖。

```sh
docker build -t ggtree-ai:pilot .
mkdir -p evidence
docker run --rm -i --network none -v "$PWD/evidence:/evidence" ggtree-ai:pilot
# HTTP 请单独启动，宿主只绑定回环地址
docker run --rm -p 127.0.0.1:8000:8000 -e GGTREE_HOST=0.0.0.0 \
  -v "$PWD/evidence:/evidence" ggtree-ai:pilot --http
```

容器默认以 UID 1000 运行，挂载目录需可写。不要将该开发服务直接开放到公网。集群部署前需完成认证授权、配额、超时清理、逐用户目录权限、日志脱敏、保留周期与删除策略测试。

## render_tree 输入与输出契约 0.1

- `format` 为 `newick` 时必须提供 `tree`、`layout` 和 `tracks`。树为带非负十进制枝长的单棵简化 Newick，叶名只用字母、数字、点、下划线和连字符，无内部标签。MCP 限 3–512 个叶、1–6 个同量纲数值轨道、500000 字节请求。每行含唯一字符串 `tip` 和相同列集合。列名以英文字母开头、最多 12 个字母数字或下划线。图层顺序采用首行的字段顺序。
- `format` 为 `jplace` 时用 `jplace` 对象和显式 `threshold` 代替 `tree`。限支持的 v3 子集。按命名字段读权重，逐查询报告候选数、最大值、并列、低权重、已报告权重和、保留与否。低于阈值、并列或权重和小于 1 超出容差的查询进入复核。未知边、超范围或和大于 1 超出容差则失败。权重和容差为 1e-6。并列容差为 1e-12。未检验置入算法和参考模型本身。
- `layout` 只取 `rectangular` 或 `circular`。等距指 y 行或角度，环形还要核对跨接缝间距。逐轨核对内存中构建图层的位置与映射颜色，无法凭相同色块发现原始数据错标。检查不代表对每一张图片都已做视觉审稿。
- `ok` 可继续，`review` 必须披露排除项，`error` 禁止把本次任务当成功。命令行错误返回非零，MCP 业务错误设置 `isError`。格式或运行时失败时未执行的步骤会标为 `not_checked`。传输中断、进程崩溃等基础设施错误可能只有错误码。
- 成功或复核输出 `tree.png`、`evidence.rds`、`tree.jtree` 和 `audit.json`。账单列出前三者的 SHA-256 和字节数。RDS 保存原请求、解析结果、轨道、图层、审计与会话信息。jtree 仅保存参考拓扑和叶轨道，不能单独恢复所有置入或图形样式。RDS 含原始输入，只从可信来源读取。请在分享前审查样本标识和访问范围。

使用 ggplot2 4.0.3.9000 渲染环形示例时有 subgroup 列初始化警告，已写入 warnings。该样例的色块、角度核验及人工目检通过。发布前应在统一的稳定发行版上复核。

## 复测

```sh
python -m pip install pyyaml jsonschema
python tests/check_skills.py
Rscript --vanilla tests/bands.R
Rscript --vanilla tests/contract.R
Rscript --vanilla tests/space.R
Rscript --vanilla benchmark/pilot.R
DOCKER_TESTS=1 sh tests/all.sh
```

完整套件需要前述 R 与 Python 依赖、已构建的镜像和 Docker。另装官方 `skills-ref` 时会自动调用其验证器。复测智能体任务见[盲测方案](benchmark/PROTOCOL.md)。预览包可用 `python distribution/package.py` 重建，适用于本地试装，不含 MCP 配置。
