# LogOps 功能演示

## 00　演示前准备

### 安装 Make（仅第 06 节需要，已安装可跳过）

更新软件包索引

```bash
sudo apt update
```

安装 GNU Make

```bash
sudo apt install -y make
```

### 清理上次演示（首次演示跳过）

在旧的 `logops` 目录中执行，删除项目容器、网络和数据库卷。

```bash
docker compose --profile history down -v
```

确认当前目录是旧演示项目，再退到上一级并永久删除项目，包括日志、备份和未提交的修改。

```bash
cd .. && rm -rf -- ./logops
```

## 01　克隆与初始化

下载项目

```bash
git clone https://github.com/Velodervy/logops.git
```

进入项目目录

```bash
cd logops
```

初始化环境

```bash
bash init.sh
```

再次初始化，确认已有配置被跳过

```bash
bash init.sh
```

## 02　分析日志

生成 10 万条模拟访问记录

```bash
bash generate.sh
```

统计访问指标和前 10 个热门页面

```bash
bash analyze.sh --log data/logs/access.log --top 10 --out out
```

预览 Markdown 报告和 CSV 数据

```bash
head -5 out/report.md out/summary.csv
```

统计原始日志行数

```bash
wc -l < data/logs/access.log
```

对照两份报表的请求总数

```bash
grep requests out/report.md out/summary.csv
```

## 03　构建镜像与部署看板

多阶段构建 Web 镜像

```bash
docker compose build web
```

比较基础镜像和 Web 镜像的大小

```bash
docker image ls --filter reference=nginx:latest --filter reference=logops-web:local
```

一键部署服务

```bash
bash deploy.sh
```

确认服务为 `healthy`，打开平台映射网址展示看板

```bash
docker compose ps
```

确认容器以 `nginx` 用户运行

```bash
docker compose exec -T web whoami
```

核对 HTTP 报表、请求总数、独立 IP 和 5xx 错误数

```bash
bash verify.sh
```

## 04　七天归档与数据库恢复

归档当天日志和报表，保留最近七天

```bash
bash rotate.sh
```

查看当天归档的文件

```bash
ls -lh "data/archive/$(date +%F)"
```

将报表写入 PostgreSQL，全量备份并恢复到临时库，确认结果为 `PASS`

```bash
bash backup.sh
```

查看每天入库的统计记录数

```bash
docker compose --profile history exec -T -u postgres db psql -d logops -c 'SELECT day, count(*) FROM history GROUP BY day ORDER BY day DESC LIMIT 7;'
```

## 05　故障与告警

正常巡检

```bash
bash check.sh
```

停止 Web 容器，模拟故障

```bash
docker compose stop web
```

再次巡检，触发告警

```bash
bash check.sh
```

紧接上一步查看退出码，预期为 `1`

```bash
echo $?
```

查看告警时间和故障原因

```bash
tail -1 alert.log
```

## 06　演示 Makefile、恢复服务与验证数据

多阶段构建 Web 镜像

> 依次执行 `bash init.sh` → `docker compose build web`

```bash
make build
```

恢复 Web 服务

> 执行 `bash deploy.sh`

```bash
make up
```

查看日志、报表和配置的宿主机挂载路径

```bash
docker inspect "$(docker compose ps -q web)" | grep '"Source"'
```

复用原始日志刷新报表

> 依次执行 `bash init.sh` → `bash generate.sh` → `bash analyze.sh --log data/logs/access.log --top 10 --out out`

```bash
make report
```

巡检并重新核验数据，确认四项 `PASS`

> 依次执行 `bash check.sh` → `bash verify.sh`

```bash
make check
```
