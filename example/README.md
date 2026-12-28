## 01　克隆仓库

```bash
git clone https://github.com/Velodervy/logops.git  # 从 GitHub 下载项目
cd logops                                          # 进入项目目录
```

### 展示提交记录、目录和启动命令

```bash
git --no-pager log --oneline -6  # 查看最近 6 次提交
ls -R                            # 列出项目文件和子目录
head -8 README.md                # 查看三条启动命令
```

## 02　连续初始化两次

```bash
bash init.sh  # 检查依赖，创建目录和配置
bash init.sh  # 确认已有配置不会被覆盖
```

## 03　生成样例并分析日志

```bash
bash generate.sh                                               # 生成 10 万条模拟日志
bash analyze.sh --log data/logs/access.log --top 10 --out out  # 统计访问量，列出前 10 个热门网址
```

### 查看报表，核对请求数

```bash
head -3 out/report.md out/summary.csv        # 预览两份报表的前 3 行
grep requests out/report.md out/summary.csv  # 查看两份报表的总请求数
wc -l < data/logs/access.log                 # 统计原始日志行数，核对总数
```

## 04　部署并检查服务（两种方式选一种）

### 云端部署，复制 Open in browser 后的网址

```bash
read -rp "输入公网 IP、IP:外部端口或完整网址：" public_address && bash deploy.sh --public "${public_address}"
```

```bash
docker compose ps  # 确认服务为 healthy
```

### 本机部署

```bash
bash deploy.sh     # 构建镜像，启动服务并生成报表
docker compose ps  # 查看容器是否为 healthy
```

## 05　停服并查看告警

```bash
docker compose stop web  # 停止网页服务，模拟故障
bash check.sh            # 运行巡检，触发告警
echo $?                  # 查看巡检退出码，预期为 1
tail -1 alert.log        # 查看最新一条告警
```

## 06　查看挂载目录

```bash
docker inspect "$(docker compose ps -aq web)" | grep '"Source"'  # 查看主机上的挂载路径
```

### 恢复服务，核对日志行数

```bash
bash deploy.sh                # 重新部署，恢复网页服务
wc -l < data/logs/access.log  # 确认日志仍有 10 万行
```
