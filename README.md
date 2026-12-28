# LogOps

基于 Bash、AWK 和 Docker 的网站访问日志分析服务，支持一键部署、可视化看板、自动巡检和数据库备份恢复。

## 快速开始

运行环境为 Ubuntu 22.04、Docker 24 和 Docker Compose v2。使用 Makefile 需安装 GNU Make。

```bash
git clone https://github.com/Velodervy/logops.git
cd logops
bash deploy.sh
```

本机打开 [访问看板](http://localhost:8080/)。云端使用平台映射网址。若虚拟机目标端口不是 8080，修改 `.env` 中的 `web_port` 后重新部署。

看板默认监听所有 IPv4 网卡且未启用登录验证，请限制访问来源。离线查看可下载 `out/offline.html`。

## 功能

| 脚本 | 功能 |
| --- | --- |
| `init.sh` | 检查依赖、创建目录和配置，保留已有配置 |
| `generate.sh` | 缺少原始日志时生成 10 万条模拟访问记录 |
| `analyze.sh` | 统计请求数、独立 IP、热门页面、状态码、5xx 明细和每小时访问量 |
| `deploy.sh` | 多阶段构建 Web 镜像、启动服务、检查健康状态，部署失败时尝试回滚 |
| `check.sh` | 巡检磁盘、内存、容器、端口和 HTTP 服务，异常时写入告警日志 |
| `verify.sh` | 比对 HTTP 返回的 CSV 和本地报表，从原始日志核对三项统计 |
| `rotate.sh` | 按日归档日志和报告，活动目录保留最近七天 |
| `backup.sh` | 将统计结果写入 PostgreSQL，全量备份并在临时库中验证恢复结果 |

## 常用命令

```bash
make build    # 构建镜像
make up       # 部署服务
make report   # 更新报告
make check    # 巡检并核对数据
```

## 验收

```bash
docker compose ps                    # 确认 Web 服务为 healthy
docker compose exec -T web whoami    # 确认运行用户为 nginx
bash verify.sh                       # 确认四项检查均为 PASS
bash rotate.sh                       # 查看 data/archive/ 下的当日归档
bash backup.sh                       # 确认数据库恢复验证为 PASS
```

普通部署只启动 Web 服务。数据库备份需要 `postgres:16-alpine` 镜像。启用定时任务前，将 [cron 模板](conf/crontab.example) 中的 `/opt/logops` 改为实际项目路径，再用 `crontab -e` 添加任务。

[完整演示与验收步骤](example/README.md)

## 小组分工

| 姓名 | 学号 | 角色 | 负责模块 |
| --- | --- | --- | --- |
| 杨恩迪 | 202421090052 | 设计与开发 | 项目整体设计与开发 |
| 谢阳全 | 202421090013 | 讲解 | 项目讲解与演示 |
| 石宇扬 | 202421090111 | 测试 | 项目测试 |
| 李霁琛 | 202421060404 | 测试 | 项目测试 |
| 兰师皓 | 202421090378 | 测试 | 项目测试 |
