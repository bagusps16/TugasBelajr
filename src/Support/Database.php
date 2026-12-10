<?php

declare(strict_types=1);

namespace App\Support;

use PDO;
use RuntimeException;

final class Database
{
    private static ?PDO $connection = null;

    public static function connection(): PDO
    {
        if (self::$connection instanceof PDO) {
            return self::$connection;
        }

        $host = Env::get('DB_HOST', '127.0.0.1');
        $port = Env::get('DB_PORT', '3306');
        $socket = Env::get('DB_SOCKET');
        $database = Env::get('DB_DATABASE', 'sd_ceria_belajar');
        $username = Env::get('DB_USERNAME');
        $password = Env::get('DB_PASSWORD');
        $charset = Env::get('DB_CHARSET', 'utf8mb4');

        if ($username === null || $password === null) {
            throw new RuntimeException('Kredensial database belum diatur pada berkas .env.');
        }

        $dsn = $socket !== null
            ? sprintf('mysql:unix_socket=%s;dbname=%s;charset=%s', $socket, $database, $charset)
            : sprintf('mysql:host=%s;port=%s;dbname=%s;charset=%s', $host, $port, $database, $charset);

        $pdo = new PDO($dsn, $username, $password, [
            PDO::ATTR_ERRMODE => PDO::ERRMODE_EXCEPTION,
            PDO::ATTR_DEFAULT_FETCH_MODE => PDO::FETCH_ASSOC,
            PDO::ATTR_EMULATE_PREPARES => false,
            PDO::ATTR_STRINGIFY_FETCHES => false,
            PDO::ATTR_TIMEOUT => 5,
        ]);

        $timezone = Env::get('DB_TIMEZONE', '+07:00');
        $pdo->exec('SET time_zone = ' . $pdo->quote($timezone));

        self::$connection = $pdo;

        return self::$connection;
    }

    public static function reset(): void
    {
        self::$connection = null;
    }
}
