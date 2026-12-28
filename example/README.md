# LogOps 现场演示

在 Linux 终端逐条执行，全程使用同一个终端。每个代码框可单独复制。

## 01　克隆仓库

在没有 `logops` 子目录的位置下载项目。

```bash
git clone https://github.com/Velodervy/logops.git
```

进入项目目录，后续命令都在这里执行。

```bash
cd logops
```

**如果已经在上次的项目目录里**，跳过上面两条，只执行下面这一条。新克隆的仓库直接往下看。

```bash
git pull --ff-only origin main
```

展示最近的提交记录。

```bash
git --no-pager log --oneline -6
```

展示脚本、配置和演示目录。

```bash
ls -R | head -35
```

展示 README 里的三条启动命令。

```bash
head -8 README.md
```

## 02　初始化并确认端口

检查依赖，创建目录和 `.env`。

```bash
bash init.sh
```

再执行一次，看到“已存在，跳过”，确认保留原配置。

```bash
bash init.sh
```

查看虚拟机对外提供服务的端口，默认是 `8080`。

```bash
grep '^web_port=' .env
```

**仅当端口不匹配时执行。** 先问老师平台链接转发到虚拟机的哪个端口。把 `web_port` 改成该端口，保留 `container_port=8080`。按 `Ctrl+O`、回车、`Ctrl+X` 保存退出。

```bash
nano .env
```

## 03　生成日志并核对报表

生成 10 万条模拟访问记录。看到 `Keeping existing` 表示复用了已有日志。

```bash
bash generate.sh
```

看一行原始日志，指出 IP、时间、请求路径和状态码。

```bash
head -1 data/logs/access.log
```

统计原始日志行数。新生成的样例应为 `100000`。

```bash
wc -l < data/logs/access.log
```

统计请求数、独立 IP、热门页面前 10 名、状态码分布、5xx 明细和逐小时访问量。

```bash
bash analyze.sh --log data/logs/access.log --top 10 --out out
```

查看 Markdown、CSV、在线网页和离线网页四个文件。

```bash
ls -lh out/
```

预览 Markdown 报告和 CSV 数据。前者方便阅读，后者方便导入 Excel。

```bash
head -5 out/report.md out/summary.csv
```

核对两份报表的请求数，应与刚才的日志行数一致。

```bash
grep requests out/report.md out/summary.csv
```

## 04　一键部署、打开网页、验证数据

构建镜像、启动容器、等待健康、生成报表。看到 `Homepage verified on VM` 说明虚拟机内已成功访问首页。

```bash
bash deploy.sh
```

看 `STATUS` 中的 `healthy` 和 `PORTS`。默认映射应显示 `0.0.0.0:8080->8080/tcp`。

```bash
docker compose ps
```

### 打开看板

- **课堂云端**用老师提供的映射链接。没有链接时可试 `Public URL (unverified)` 给出的网址。`Public URL unknown` 表示没有查到公网地址。
- **本机 Lima** 默认打开 [http://localhost:8080/](http://localhost:8080/)。
- **网页打不开**就按终端 `Offline dashboard` 后的完整路径找到项目下的 `out/offline.html`，下载到本地双击打开。

指给老师看总请求数、独立 IP、5xx 错误、访问高峰和热门页面。离线页是生成时的快照。

回到终端，核对 HTTP 返回的 CSV 与本地文件，再比对三项统计。预期共四个 `PASS`。这一步只验证虚拟机内访问。

```bash
bash verify.sh
```

## 05　模拟故障并查看告警

先正常巡检，检查磁盘、内存、容器、端口和 HTTP 服务。

```bash
bash check.sh
```

停止本项目的 Web 容器，模拟故障。

```bash
docker compose stop web
```

再次巡检，预期出现 `Web container is not running`。

```bash
bash check.sh
```

**紧接上一条执行**，中间不要敲其他命令。预期退出码为 `1`。

```bash
echo $?
```

查看最新告警的时间和原因。

```bash
tail -1 alert.log
```

## 06　恢复服务并验证数据保留

重新部署，看到 `Keeping existing access.log` 表示原始日志还在。

```bash
bash deploy.sh
```

确认服务重新变为 `healthy`。

```bash
docker compose ps
```

展示宿主机上的 `conf`、`data/logs` 和 `out` 三个挂载来源。

```bash
docker inspect "$(docker compose ps -q web)" | grep '"Source"'
```

核对原始日志行数，应与停服前相同。

```bash
wc -l < data/logs/access.log
```

再次验证报表，确认恢复后仍然全部 `PASS`。

```bash
bash verify.sh
```

展示定时任务模板。安装并配置项目路径后，每 5 分钟巡检一次，每天 00:05 更新报告。

```bash
cat conf/crontab.example
```

刷新刚才的在线看板，确认网页已恢复。

## 07　选做功能

服务恢复后再做本节。先看 Web 镜像大小，目标低于 100 MB。

```bash
docker image ls logops-web:local
```

归档当天的 Web 日志和四份报告。活动目录保留最近七天。

```bash
bash rotate.sh
```

查看当天的归档文件。

```bash
ls -lh "data/archive/$(date +%F)"
```

启动 PostgreSQL，导入统计、全量备份、恢复到临时库并比较。首次运行需要能拉取或已缓存 postgres:16-alpine。

```bash
bash backup.sh
```

查看恢复记录。两份 CSV 的校验值应一致，末行显示 PASS。

```bash
cat data/backups/*/verify.log
```

### 可选的 Make 命令

安装 GNU Make 后也可以用下面四条命令。已经完成部署时可以直接运行最后一条。

构建 Web 镜像。

```bash
make build
```

启动服务并生成报告。

```bash
make up
```

重新统计日志。

```bash
make report
```

巡检并校验 HTTP 报表。

```bash
make check
```
