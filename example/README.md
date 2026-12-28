# LogOps 现场演示手册

上台前打开 Ubuntu 终端，切到空目录。命令逐行输入，每行按回车。截图只看，不用抄。

> **开场说**　我们用 Shell 分析网站访问日志，再用 Docker 把结果发布成网页。

## 01　拿到项目，展示仓库

```bash
git clone https://github.com/Velodervy/logops.git
cd logops
git log --oneline -6
ls -R
head -8 README.md
```

看到 `logops` 后继续。提交编号、目录前缀和截图不同也没关系。

![克隆完成后进入 logops 目录](images/image1.png)

> **照读**　这里是各模块的提交记录、项目文件和三条启动命令。下面我分步演示。

## 02　连续初始化两次

```bash
./init.sh
./init.sh
```

![第二次初始化跳过已有配置](images/image2.png)

看第二次输出的最后一行，找到 **已存在，跳过**。

> **照读**　第一次生成配置，第二次保留原来的配置。

## 03　生成样例，核对请求数

```bash
./generate.sh
./analyze.sh --log data/logs/access.log --top 10 --out out
head -3 out/report.md out/summary.csv
grep requests out/report.md out/summary.csv
wc -l < data/logs/access.log
```

![两份报表和原始日志的总数均为 100000](images/image3.png)

指给老师看图中三个 **100000**，分别来自两份报表和原始日志。

> **照读**　这是模拟数据，一行代表一次访问。两份报表和原始行数完全一致。

## 04　部署并打开看板

```bash
./deploy.sh
docker compose ps
```

等到出现网址再输第二行。找到 `healthy`，说明可以打开网页了。

![部署成功，容器状态为 healthy](images/image4.png)

> **照读**　分析和部署分开，方便单独重算报表。网页只展示结果，用一个 Nginx 容器就够了。

### 切换到浏览器

打开 <http://127.0.0.1:8080/>。

**如果上面的网址打不开，在云端项目目录里找到 `logops/out/offline.html`，下载到自己电脑后双击打开。**

指一下 Requests 下的 **100000**。离线版右上角显示 Offline snapshot。

![看板中的总请求数、独立 IP 数、服务器错误数和每小时访问量](images/image5.png)

> **照读**　左边是总请求数，中间是独立 IP 数，右边是服务器错误数。下面是每小时的访问量。

切回刚才的云端终端，继续第 5 步。

## 05　故意停服，展示告警

**这次报错是正常的。** 执行 `./check.sh` 后立即输 `echo $?`，中间不要输其他命令。

```bash
docker compose stop web
./check.sh
echo $?
tail -1 alert.log
```

![停服后巡检返回 1，并写入告警](images/image6.png)

找到 `Web container is not running`、单独一行的 `1` 和最后一行告警。时间和百分比会变化。

> **照读**　返回 1 表示检测到了故障，最后一行记下了停服时间。磁盘超过 80% 或内存超过 90% 也会报警，给我们留出处理时间。

## 06　恢复服务，证明数据还在

```bash
docker inspect "$(docker compose ps -aq web)" | grep '"Source"'
```

![容器挂载的主机目录](images/image7.png)

先指一下路径末尾的 `data/logs` 和 `out`，再执行下面两行。

```bash
./deploy.sh
wc -l < data/logs/access.log
```

![恢复后服务健康，日志仍有 100000 行](images/image8.png)

确认终端显示 `Healthy` 和 **100000**。在线版可刷新网页，离线版不用刷新。

![恢复后的浏览器看板](images/image9.png)

> **照读**　日志和报表放在主机上。服务恢复后仍有 10 万条请求，数据还在。我的演示结束了。
