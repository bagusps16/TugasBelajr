<?php

declare(strict_types=1);

namespace App\Support;

use Throwable;

final class Logger
{
    /**
     * @param array<string, scalar|null> $context
     */
    public static function error(string $message, array $context = []): void
    {
        $logDirectory = APP_BASE_PATH . '/storage/logs';

        if (!is_dir($logDirectory)) {
            @mkdir($logDirectory, 0775, true);
        }

        $entry = [
            'time' => date('c'),
            'level' => 'error',
            'message' => $message,
        ];

        if ($context !== []) {
            $entry['context'] = $context;
        }

        $line = json_encode($entry, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);

        if ($line === false) {
            $line = sprintf('[%s] error %s', date('c'), $message);
        }

        @file_put_contents($logDirectory . '/app.log', $line . PHP_EOL, FILE_APPEND | LOCK_EX);
    }

    public static function exception(Throwable $exception, string $message = 'Terjadi kesalahan aplikasi.'): void
    {
        self::error($message, [
            'exception' => $exception::class,
            'detail' => $exception->getMessage(),
            'file' => $exception->getFile(),
            'line' => $exception->getLine(),
        ]);
    }
}
