# LogOps 现场演示

在 Linux 终端逐条执行，全程使用同一个终端。每个代码框可单独复制。

**演示前**确认已安装 GNU Make，Docker 已缓存 `nginx:latest` 和 `postgres:16-alpine`。没有 Make 时，按各步提示用 Bash 继续。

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

查看四个 Make 目标各自调用的脚本。

```bash
cat Makefile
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

## 04　构建镜像并一键部署

查看两阶段构建。第一阶段提取程序和依赖库，第二阶段从空镜像开始。

```bash
grep -E '^(FROM|COPY --from)' Dockerfile
```

构建 Web 镜像。没有 Make 时用 `docker compose build web`。

```bash
make build
```

对比基础镜像和最终镜像，重点看 `logops-web:local` 是否小于 100 MB。

```bash
docker image ls --filter reference=nginx:latest --filter reference=logops-web:local
```

构建镜像、启动容器、等待健康、生成报表。看到 `Homepage verified on VM` 说明虚拟机内已成功访问首页。

```bash
bash deploy.sh
```

看 `STATUS` 中的 `healthy` 和 `PORTS`。默认映射应显示 `0.0.0.0:8080->8080/tcp`。

```bash
docker compose ps
```

确认容器内运行用户为 `nginx`。

```bash
docker compose exec -T web whoami
```

## 05　打开看板并核验数据

- **课堂云端**用老师提供的映射链接。没有链接时可试 `Public URL (unverified)` 给出的网址。`Public URL unknown` 表示没有查到公网地址。
- **本机 Lima** 默认打开 [http://localhost:8080/](http://localhost:8080/)。
- **网页打不开**就按终端 `Offline dashboard` 后的完整路径找到项目下的 `out/offline.html`，下载到本地双击打开。

指给老师看总请求数、独立 IP、5xx 错误、访问高峰和热门页面。离线页是生成时的快照。

回到终端，核对 HTTP 返回的 CSV 与本地文件，再比对三项统计。预期共四个 `PASS`。这一步只验证虚拟机内访问。

```bash
bash verify.sh
```

## 06　归档日志和报告

归档今天的 Web 日志和四份报告。保留今天及前六天，过期目录移到 `.send2trash/`。

```bash
bash rotate.sh
```

查看当天目录。首次运行只有今天的归档。

```bash
ls -lh "data/archive/$(date +%F)"
```

展示定时任务模板。安装后每 5 分钟巡检，每天 00:05 更新报表，23:59 归档。

```bash
cat conf/crontab.example
```

## 07　备份数据库并验证恢复

启动 PostgreSQL，导入统计，做全量备份并恢复到临时库。看到 `PASS` 表示数据逐字节一致。

```bash
bash backup.sh
```

查看 Web 和数据库两个服务，确认都是 `healthy`。

```bash
docker compose --profile history ps
```

查看每天入库的统计行数。这里统计的是报表记录，原始样例仍有 10 万行。

```bash
docker compose --profile history exec -T -u postgres db psql -d logops -c 'SELECT day, count(*) FROM history GROUP BY day ORDER BY day DESC LIMIT 7;'
```

展示最近一次恢复时间、两份 CSV 的相同校验值和 PASS 记录。

```bash
tail -4 "$(ls -1d data/backups/*/verify.log | sort | tail -1)"
```

## 08　模拟故障并查看告警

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

## 09　恢复服务并验证数据保留

用 Make 调用 `bash deploy.sh` 恢复服务。看到 `Keeping existing access.log` 表示复用了原日志。没有 Make 时直接运行 `bash deploy.sh`。

```bash
make up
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

单独刷新报告，复用原有日志。没有 Make 时重复第 03 节的分析命令。

```bash
make report
```

一次执行巡检和报表校验，确认四项 `PASS`。没有 Make 时依次执行 `bash check.sh` 和 `bash verify.sh`。

```bash
make check
```

刷新在线页面，确认看板恢复，访问总数和停服前一致。

## 10　演示结束后清理（可选）

要保留网页运行就停在第 09 步。需要清理时，在当前项目目录执行下列命令。**两种清理方式只选一种。**

**保留数据库历史**，停止并删除本项目的 Web 容器、数据库容器和项目网络。

```bash
docker compose --profile history down
```

**从零重演**，改用下面这条。加上 `-v` 会同时删除数据库卷，卷内历史数据会丢失。项目目录中的日志、报告和备份仍然保留。

```bash
docker compose --profile history down -v
```

确认本项目没有剩余容器。只想清理，到这里结束。

```bash
docker compose --profile history ps -a
```

### 从头重新演示

如果手动安装过本项目的 cron 任务，先停用对应条目，避免它们在新目录中自动运行。以下命令假设项目目录名为 `logops`。

回到项目的上一级目录。

```bash
cd ..
```

保留旧项目和数据，腾出原目录名。

```bash
mv -n logops "logops-backup-$(date +%Y%m%d-%H%M%S)"
```

重新下载项目。

```bash
git clone https://github.com/Velodervy/logops.git
```

进入新目录，回到第 01 节，从“展示最近的提交记录”继续。

```bash
cd logops
```
