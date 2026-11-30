#!/bin/sh
# No boot da máquina o Docker ignora depends_on. Sem esta espera o Nginx
# sai com "host not found in upstream" e fica reiniciando até o FPM existir.
echo "Aguardando fpm:9000..."
while ! nc -z fpm 9000 >/dev/null 2>&1; do
  sleep 2
done
echo "fpm disponível."
