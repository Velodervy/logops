## 01　克隆仓库

```bash
git clone https://github.com/Velodervy/logops.git
cd logops
```

### 展示提交记录、目录和启动命令

```bash
git --no-pager log --oneline -6
ls -R
head -8 README.md
```

## 02　连续初始化两次

```bash
./init.sh
./init.sh
```

## 03　生成样例并分析日志

```bash
./generate.sh
./analyze.sh --log data/logs/access.log --top 10 --out out
```

### 查看报表，核对请求数

```bash
head -3 out/report.md out/summary.csv
grep requests out/report.md out/summary.csv
wc -l < data/logs/access.log
```

## 04　部署并检查服务

```bash
./deploy.sh
docker compose ps
```

## 05　停服并查看告警

```bash
docker compose stop web
./check.sh
echo $?
tail -1 alert.log
```

## 06　查看挂载目录

```bash
docker inspect "$(docker compose ps -aq web)" | grep '"Source"'
```

### 恢复服务，核对日志行数

```bash
./deploy.sh
wc -l < data/logs/access.log
```
