COMPOSE = docker compose -f srcs/docker-compose.yml

DATA_DIR = /home/aabouriz/data

all: up

up:
	@mkdir -p $(DATA_DIR)/mariadb $(DATA_DIR)/wordpress $(DATA_DIR)/portainer/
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
	sudo rm -rf $(DATA_DIR)/mariadb/ $(DATA_DIR)/wordpress/ $(DATA_DIR)/portainer/

re: fclean up

.PHONY: all up down stop start clean fclean re