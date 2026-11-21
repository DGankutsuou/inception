COMPOSE = docker compose -f srcs/docker-compose.yaml

DATA_DIR = /home/aabouriz/data

up:
	@mkdir -p $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress
	$(COMPOSE) up -d --build

down:
	$(COMPOSE) down

stop:
	$(COMPOSE) stop

start:
	$(COMPOSE) start

clean: down
	docker system prune -af

fclean:
	$(COMPOSE) down -v --rmi all
	sudo rm -rf $(DATA_DIR)/mariadb/* $(DATA_DIR)/wordpress/*

re: fclean up

.PHONY: all up down stop start clean fclean re