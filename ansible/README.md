# Подготовка чистой Ubuntu 24.04 для Compose

Проверено с ansible-core 2.19.15. Управляющая машина использует Python 3 и Bash. Целевой узел — Ubuntu 24.04 amd64 с Python 3, iptables, nftables, SSH и пользователем ubuntu с sudo без пароля. Адрес 127.0.0.1 и порт 2223 соответствуют локальному пробросу QEMU. Для другой машины измените inventory.ini и адрес SSH в команде передачи.

Используйте доверенный ключ хоста из консоли ВМ. Путь к своему ключу SSH задайте в ANSIBLE_PRIVATE_KEY_FILE. Убедитесь, что адрес и порт соответствуют новой машине. Рабочие ключи и набор пакетов храните вне Git.

Из каталога ansible выполните команды по порядку.

```bash
set -euo pipefail
cache=$(mktemp -d)
bash prepare-packages.sh "$cache"
ansible -i inventory.ini stand -m ping
ansible-playbook -i inventory.ini site.yml --syntax-check
ssh -i "$ANSIBLE_PRIVATE_KEY_FILE" -p 2223 ubuntu@127.0.0.1 \
  'sudo install -d -m 755 /var/cache/course-docker && sudo tar --no-same-owner -C /var/cache/course-docker -xf -' < "$cache/docker.tar"
ansible-playbook -i inventory.ini site.yml --become --tags bootstrap
```

Контроллер загружает пакеты из официального репозитория Docker для Ubuntu Noble. Список версий и контрольных сумм зафиксирован в docker.sha256. Целевой узел повторно сверяет пакеты с контрольными суммами на контроллере. Playbook проверяет установленные версии, устанавливает недостающие пакеты через dpkg, включает службу и запрашивает версии Docker и Compose. Передача пакетов отдельно от установки позволяет работать без доступа из гостевой ОС к внешнему репозиторию.

Этот шаг подготавливает Docker. Данные и конфигурация Memos восстанавливаются следующим шагом проекта.

## Восстановленный стенд

После bootstrap используйте свежую резервную копию. Разверните в ~/stand закрытые параметры и TLS, восстановите пустой том БД, запустите db, blue и proxy. До полного запуска playbook проверьте старую заметку по HTTPS. Убедитесь, что рядом с каталогом ansible есть stand с двумя файлами Compose.

```bash
ansible-playbook -i inventory.ini site.yml --syntax-check
ansible-playbook -i inventory.ini site.yml --become
ansible-playbook -i inventory.ini site.yml --become
```

По умолчанию Ansible настраивает публичные файлы Compose, ежедневный таймер pgBackRest и Nginx. Перед заменой конфигурации запускается nginx -t в одноразовом контейнере той же сети. Режим --check --diff показывает отличия шаблона Nginx. После исправления ручной правки ожидается changed=0 при повторном применении.

Задачи с тегами bootstrap, access и harden требуют отдельного явного запуска. Держите административную сессию открытой. Передайте путь к открытому ключу отдельной учётной записи через переменную automation_pubkey, запустите --tags access. Из новой сессии проверьте вход coursebot и команду sudo -n /usr/bin/systemctl is-active docker. Только после проверки используйте --tags harden -e second_session_verified=true. Эта конфигурация рассчитана на Ubuntu с UFW и SSH на внутреннем порту 22. Проверьте доступ обеих учётных записей в новых соединениях.

Сценарий ci-negative.sh предназначен только для изолированной копии доверенного коммита на учебном стенде. Он временно вносит опечатку в шаблон. Ожидается ненулевой код из-за отказа nginx -t. Проверяйте причину в журнале, контрольную сумму действующего файла и доступность исходной заметки.
