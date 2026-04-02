# 1. Actualizar repositorios
exec { 'apt-update':
  command => '/usr/bin/apt-get update',
}

# 2. Instalar Apache y PHP
package { ['apache2', 'php', 'libapache2-mod-php', 'php-mysql', 'php-gd', 'unzip']:
  ensure  => installed,
  require => Exec['apt-update'],
}

service { 'apache2':
  ensure  => running,
  enable  => true,
  require => Package['apache2'],
}

# 3. MySQL Server
package { 'mysql-server':
  ensure  => installed,
  require => Exec['apt-update'],
}

service { 'mysql':
  ensure  => running,
  enable  => true,
  require => Package['mysql-server'],
}

# 4. Base de datos para WordPress
exec { 'create-wordpress-db':
  command => '/usr/bin/mysql -e "CREATE DATABASE IF NOT EXISTS wordpress; CREATE USER IF NOT EXISTS \'wp_user\'@\'localhost\' IDENTIFIED BY \'password123\'; GRANT ALL PRIVILEGES ON wordpress.* TO \'wp_user\'@\'localhost\'; FLUSH PRIVILEGES;"',
  unless  => '/usr/bin/mysql -u root -e "show databases" | grep wordpress',
  require => Service['mysql'],
}

# 5. DESCARGAR WordPress (Corregido)
exec { 'download-wordpress':
  command => '/usr/bin/wget https://wordpress.org/latest.tar.gz -P /tmp',
  creates => '/tmp/latest.tar.gz',
}

# 6. EXTRAER WordPress (Corregida la sintaxis de require)
exec { 'extract-wordpress':
  command => '/usr/bin/tar -xzf /tmp/latest.tar.gz -C /var/www/html',
  creates => '/var/www/html/wordpress',
  require => [ Exec['download-wordpress'], Package['apache2'] ],
}

# 7. Permisos de archivos
file { '/var/www/html/wordpress':
  ensure  => directory,
  owner   => 'www-data',
  group   => 'www-data',
  recurse => true,
  require => Exec['extract-wordpress'],
}

# 8. Crear el archivo de configuración wp-config.php
exec { 'copy-wp-config':
  command => '/usr/bin/cp /var/www/html/wordpress/wp-config-sample.php /var/www/html/wordpress/wp-config.php',
  creates => '/var/www/html/wordpress/wp-config.php',
  require => Exec['extract-wordpress'],
}

# Usamos sed para reemplazar los valores de ejemplo por los nuestros
exec { 'set-wp-config-db':
  command => "/usr/bin/sed -i 's/database_name_here/wordpress/' /var/www/html/wordpress/wp-config.php && \
              /usr/bin/sed -i 's/username_here/wp_user/' /var/www/html/wordpress/wp-config.php && \
              /usr/bin/sed -i 's/password_here/password123/' /var/www/html/wordpress/wp-config.php",
  unless  => "/usr/bin/grep -q 'wp_user' /var/www/html/wordpress/wp-config.php",
  require => Exec['copy-wp-config'],
}

# 9. Instalar WP-CLI (Herramienta de comandos para WordPress)
exec { 'install-wp-cli':
  command => '/usr/bin/wget https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar/wp-cli.phar -O /usr/local/bin/wp && /usr/bin/chmod +x /usr/local/bin/wp',
  creates => '/usr/local/bin/wp',
  require => Package['php'],
}

# 10. Ejecutar la instalación del core de WordPress
# Esto crea las tablas en la DB, el usuario admin y el título del sitio
exec { 'wp-install':
  command => '/usr/local/bin/wp core install --path=/var/www/html/wordpress --url=192.168.33.10/wordpress --title="FinTech Blog" --admin_user=admin --admin_password=admin_password123 --admin_email=admin@fintech.com --allow-root',
  unless  => '/usr/local/bin/wp core is-installed --path=/var/www/html/wordpress --allow-root',
  require => [Exec['set-wp-config-db'], Exec['install-wp-cli']],
}
