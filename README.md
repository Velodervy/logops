# LogOps

Bash 分析课程网站访问日志，Nginx 提供静态看板、Markdown 报告和 CSV 下载。

```sh
git clone https://github.com/Velodervy/logops.git
cd logops
bash deploy.sh
```

使用 Linux、Bash、Docker 和支持 `up --wait --wait-timeout` 的 Compose。离线演示前缓存 `nginx:latest` 和仓库。课程目标环境为 Ubuntu 22.04、Docker 24、Compose v2。

首次运行生成 `.env`。本机打开 [本地看板](http://127.0.0.1:8080/)，云端使用平台给出的映射网址。把 `web_port` 设为平台映射的**虚拟机目标端口**，例如 80，容器内的 `container_port` 保持 8080。修改后执行 `bash deploy.sh`。

直接运行 `bash deploy.sh` 即可。未指定网址时，脚本会显示本机验证结果、可用的网卡地址，并尝试通过阿里云 ECS 实例元数据获取公网 IPv4。查询失败不影响部署。Public URL 按内外端口相同推算，未验证公网连通性。若平台使用统一入口或转换端口，请用平台给出的映射网址。

云端可用 `bash deploy.sh --public 203.0.113.10` 生成浏览器地址，示例 IP 请换成老师分配的公网 IP。外部端口不同时填 `IP:外部端口`，有完整映射网址时直接传入该网址。也可将网址填入 `.env` 的 `public_url` 供重复部署使用。该参数仅用于显示地址，服务自检仍在虚拟机内完成。

默认在所有 IPv4 网卡发布服务，旧配置未设置 `web_host` 时也会生效。看板没有登录验证，`web_password` 仅为课程预留。请限制访问来源，仅本机使用时设置 `web_host=127.0.0.1`。

## 分析

`generate.sh` 仅在 `data/logs/access.log` 不存在时生成 10 万条样例。实际输入使用标准 Nginx 访问日志，第 1、4、7、9 列分别是 IP、时间、请求路径和状态码。

```sh
bash init.sh
bash init.sh
bash generate.sh
bash analyze.sh --log data/logs/access.log --top 10 --out out
```

第二次初始化应显示“已存在，跳过”。检查 `out/report.md` 与 `out/summary.csv`。统计覆盖整个文件，按日志本地小时汇总，URL 保留查询参数，5xx 按状态码和 URL 分组。可独立核对请求数、独立 IP 和 5xx 总数。

```sh
wc -l < data/logs/access.log
cut -d' ' -f1 data/logs/access.log | sort -u | wc -l
grep -cE '" 5[0-9]{2} ' data/logs/access.log
```

部署后运行 `bash verify.sh`，逐字节比对虚拟机内 HTTP 返回的 CSV 和本地报表，再从原始日志核对请求数、独立 IP 和 5xx 总数。任一检查失败时返回非零退出码。

## 云端打不开网页时

每次分析都会额外生成 `out/offline.html`。在云端终端执行 `realpath out/offline.html` 查看完整路径。用实验平台的文件下载功能或 SFTP 下载这一个文件，双击即可在本机浏览器查看。数据更新后需重新下载。

离线页面只展示生成时的数据。演示时在云端运行 `curl -I http://127.0.0.1:8080/`，用 `200 OK` 确认网页服务正在运行。改过端口时使用实际端口。

## 运维

宿主机负责分析和巡检。单个非 root 容器只读挂载输入和报告，重建时保留数据。独立的 `/health` 让服务在首份报告生成前即可接受检查。部署失败时恢复之前运行的镜像，首次失败则停止本次服务。

```sh
bash deploy.sh
docker compose ps
docker compose exec web whoami
docker inspect --format '{{json .Mounts}}' "$(docker compose ps -q web)"
docker compose stop web
bash check.sh
echo $?
tail -1 alert.log
bash deploy.sh
```

正常时检查 `healthy` 和 `nginx`。停服后巡检应返回 1 并记录时间。磁盘超过 80%、内存超过 90% 或端口及 HTTP 检查失败也会告警。

将 `conf/crontab.example` 中的 `/opt/logops` 替换为实际绝对路径，用 `crontab -e` 追加到有 Docker 权限的用户任务中。每 5 分钟巡检，每天 00:05 重新分析，输出写入 `cron.log`。

## 小组分工

| 姓名 | 学号 | 角色 | 负责模块 |
| --- | --- | --- | --- |
| 杨恩迪 | 202421090052 | 设计与开发 | 项目整体设计与开发 |
| 谢阳全 | 202421090013 | 讲解 | 项目讲解与演示 |
| 石宇扬 | 202421090111 | 测试 | 项目测试 |
| 李霁琛 | 202421060404 | 测试 | 项目测试 |
| 兰师皓 | 202421090378 | 测试 | 项目测试 |
