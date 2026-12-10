<?php

declare(strict_types=1);

use Dotenv\Dotenv;

if (!defined('APP_BASE_PATH')) {
    define('APP_BASE_PATH', __DIR__);
}

$autoloadPath = APP_BASE_PATH . '/vendor/autoload.php';

if (!is_file($autoloadPath)) {
    throw new RuntimeException('Dependensi belum terpasang. Jalankan: composer install');
}

require $autoloadPath;

if (!is_file(APP_BASE_PATH . '/.env')) {
    throw new RuntimeException('Berkas .env belum tersedia. Salin .env.example menjadi .env.');
}

Dotenv::createImmutable(APP_BASE_PATH)->safeLoad();

date_default_timezone_set($_ENV['APP_TIMEZONE'] ?? 'Asia/Jakarta');
