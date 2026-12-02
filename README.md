## 开源鸣谢与协议说明
本项目的部分核心功能代码拷贝自 Baritone (meteor) 项目。
这部分代码受 **GNU General Public License v3.0** 保护。
在此声明,并表达对Baritone开发团队的感谢。
本Mod目前仅采用了GPL V2,稍后将考虑升级到V3。
## GitHub Actions 构建（CI 修正版）

目标：Minecraft 1.21.11 / Yarn 1.21.11+build.6 / Java 21 / Gradle 9.6.1 / Loom 1.17.19。

将本项目根目录（含 `.github`、`gradle`、`scripts`）提交至仓库的 `master` 或 `main` 分支，或在 Actions → Java CI with Gradle and Prerelease → Run workflow 手动启动。

CI 会先检出公开的 `RSTminecraft/RustClientCore`，构建并发布 `dev.rstminecraft:RustClientCore:1.3-SNAPSHOT` 至当前 runner 的 Maven Local，然后构建本模组、检查运行版 JAR 的内容并上传 `Fabric-Mod-JAR` artifact。构建和 JAR 校验成功后，自动发布 GitHub Prerelease（仅限 main/master 的 push 或手动触发）。Pull Request 只构建和上传 artifact，不发布 Release。

默认使用 RustClientCore 的 `master` 分支（会随上游更新），可在仓库 Settings → Secrets and variables → Actions → Variables 设置 `RUST_CLIENT_CORE_REF` 为已验证的 commit SHA/tag，固定依赖源码版本。脚本会检查其 Gradle 配置是否仍对应本项目的 Minecraft/Yarn/Core 版本，版本不符时直接停止。

Linux / macOS / Git Bash 本地构建（需 JDK 21、Git、Python 3 和联网）：

```bash
bash scripts/build-core.sh
bash ./gradlew --no-daemon --stacktrace clean build
python3 scripts/check-artifact.py
```

运行版：`build/libs/1.21.11/RustElytraClient-1.21.11-beta1.9.jar`。

### 本次修改与验证限制

- 原 workflow 只构建主项目，未准备 Maven Local 中的 RustClientCore；已增加依赖检出及 `publishToMavenLocal`。上游当前配置为相同的 Minecraft、Yarn 和 Core 版本。
- 两个项目的 Loom 从浮动 SNAPSHOT 固定为 1.17.19；仅在临时 Core checkout 中调整上游的 Loom 声明，以及补齐上游构建脚本引用的 LICENSE 文件名（保留 LICENSE.txt）。
- 移除非必要的旧 Gradle Enterprise build scan 和配置阶段手动删除 Loom 缓存的逻辑；保留原 Minecraft/Fabric/Java 目标及 Java 业务源码。
- 明确设置 remapJar / remapSourcesJar 的输出目录与文件名，CI 上传运行版并在缺失时失败；增加构建结果的 JAR 结构验证。
- Gradle 内存上限从 1G 增至 2G，设置 UTF-8，下载超时增至 60 秒，构建日志包含 stacktrace。
- 本次未获得用户实际 Actions 报错日志；静态定位并修复上述问题，不代表所有潜在错误均已验证。当前本地环境无法解析 services.gradle.org，Wrapper 下载失败，未能完成真实 Gradle 编译、依赖下载或游戏运行测试。

### 自动 Prerelease

- 每次 main/master 推送或从这两个分支手动触发，构建成功后自动在 Releases 页面发布运行版 JAR。
- 标签格式：`ci-<run_id>-<run_attempt>`；每次运行及重试拥有独立标签，指向实际构建的提交。
- 自动生成 Release Notes，标记为 Prerelease，不设为 Latest。
- 仅发布经过前置构建验证的运行版 JAR，不发布 sources/dev JAR；保留 Actions artifact。
- 构建任务仅有 `contents: read`，独立发布任务使用 `contents: write` 和内置 `GITHUB_TOKEN`，无需额外 PAT。仓库或组织必须允许该权限及创建标签/Release。
- 本次仅验证 YAML、发布脚本语法和 ZIP 内容，未实际在 GitHub 上执行发布或编译。
