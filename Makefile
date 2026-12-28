.PHONY: build up check report

build:
	bash init.sh
	docker compose build web

up:
	bash deploy.sh

check:
	bash check.sh
	bash verify.sh

report:
	bash init.sh
	bash generate.sh
	bash analyze.sh --log data/logs/access.log --top 10 --out out
