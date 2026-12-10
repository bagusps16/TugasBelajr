<?php

declare(strict_types=1);

if (PHP_SAPI !== 'cli') {
    http_response_code(404);
    exit;
}

try {
    require dirname(__DIR__) . '/bootstrap.php';

    $pdo = App\Support\Database::connection();
    $databaseName = (string) $pdo->query('SELECT DATABASE()')->fetchColumn();
    $serverVersion = (string) $pdo->query('SELECT VERSION()')->fetchColumn();
    $tableCount = (int) $pdo->query(
        'SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE()'
    )->fetchColumn();

    fwrite(STDOUT, sprintf(
        "OK  Database: %s | MySQL: %s | Tabel: %d%s",
        $databaseName,
        $serverVersion,
        $tableCount,
        PHP_EOL
    ));

    if ($tableCount < 18) {
        fwrite(STDERR, 'PERINGATAN: skema awal belum lengkap (minimal 18 tabel).' . PHP_EOL);
        exit(1);
    }

    exit(0);
} catch (Throwable $exception) {
    fwrite(STDERR, 'GAGAL: ' . $exception->getMessage() . PHP_EOL);
    exit(1);
}
