<?php

declare(strict_types=1);

use App\Support\Database;
use App\Support\Env;
use App\Support\Logger;

try {
    require dirname(__DIR__) . '/bootstrap.php';
} catch (Throwable $exception) {
    http_response_code(500);
    header('Content-Type: text/plain; charset=UTF-8');
    error_log('[Rumah TUGAS Belajar] Bootstrap gagal: ' . $exception->getMessage());
    echo "Aplikasi belum siap. Periksa konfigurasi server.\n";
    exit;
}

header('Content-Type: text/html; charset=UTF-8');
header('Cache-Control: no-store, max-age=0');
header('X-Robots-Tag: noindex, nofollow');
header("Content-Security-Policy: default-src 'none'; style-src 'unsafe-inline'; img-src 'self' data:; base-uri 'none'; form-action 'self'; frame-ancestors 'none'");

$appName = Env::get('APP_NAME', 'Rumah TUGAS Belajar');
$appEnvironment = Env::get('APP_ENV', 'production');
$expectedTables = 18;

$phpReady = version_compare(PHP_VERSION, '8.3.0', '>=');

$requiredExtensions = [
    'pdo_mysql' => 'PDO MySQL',
    'mbstring' => 'MBString',
    'intl' => 'Intl',
    'gd' => 'GD',
    'zip' => 'Zip',
    'curl' => 'cURL',
    'openssl' => 'OpenSSL',
    'fileinfo' => 'Fileinfo',
];

$extensionChecks = [];

foreach ($requiredExtensions as $extension => $label) {
    $extensionChecks[] = [
        'label' => $label,
        'loaded' => extension_loaded($extension),
    ];
}

$extensionsReady = !in_array(false, array_column($extensionChecks, 'loaded'), true);

$database = [
    'ready' => false,
    'version' => null,
    'tables' => 0,
    'message' => 'Belum terhubung',
];

try {
    $pdo = Database::connection();
    $database['version'] = (string) $pdo->query('SELECT VERSION()')->fetchColumn();
    $database['tables'] = (int) $pdo->query(
        'SELECT COUNT(*) FROM information_schema.tables WHERE table_schema = DATABASE()'
    )->fetchColumn();

    if ($database['tables'] >= $expectedTables) {
        $database['ready'] = true;
        $database['message'] = 'Skema lengkap';
    } elseif ($database['tables'] > 0) {
        $database['message'] = 'Skema belum lengkap';
    } else {
        $database['message'] = 'Database masih kosong';
    }
} catch (Throwable $exception) {
    Logger::exception($exception, 'Health check database gagal.');
}

$storageChecks = [];

foreach (['private_media' => 'Media privat', 'logs' => 'Log aplikasi', 'tmp' => 'Berkas sementara'] as $directory => $label) {
    $path = APP_BASE_PATH . '/storage/' . $directory;
    $storageChecks[] = [
        'label' => $label,
        'ready' => is_dir($path) && is_writable($path),
    ];
}

$storageReady = !in_array(false, array_column($storageChecks, 'ready'), true);
$allReady = $phpReady && $extensionsReady && $database['ready'] && $storageReady;

$escape = static fn (string $value): string => htmlspecialchars($value, ENT_QUOTES | ENT_SUBSTITUTE, 'UTF-8');
$activeExtensions = count(array_filter(array_column($extensionChecks, 'loaded')));
?>
<!DOCTYPE html>
<html lang="id">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title><?= $escape($appName) ?> — Status Lingkungan</title>
    <style>
        :root {
            color-scheme: light;
            --ink: #16324f;
            --muted: #5f7488;
            --line: #dbe7f1;
            --card: rgba(255, 255, 255, 0.9);
            --sky: #0ea5e9;
            --emerald: #059669;
            --amber: #d97706;
            --rose: #e11d48;
            --shadow: 0 22px 60px rgba(22, 50, 79, 0.12);
        }

        * {
            box-sizing: border-box;
        }

        body {
            margin: 0;
            min-height: 100vh;
            color: var(--ink);
            font-family: "Inter", "Segoe UI", system-ui, -apple-system, sans-serif;
            background:
                radial-gradient(circle at 12% 8%, rgba(14, 165, 233, 0.18), transparent 32rem),
                radial-gradient(circle at 88% 14%, rgba(245, 158, 11, 0.16), transparent 28rem),
                radial-gradient(circle at 50% 100%, rgba(16, 185, 129, 0.12), transparent 34rem),
                #f7fbfe;
        }

        .shell {
            width: min(980px, calc(100% - 32px));
            margin: 0 auto;
            padding: 48px 0 40px;
        }

        .hero {
            display: grid;
            gap: 22px;
            align-items: end;
            padding: 32px;
            border: 1px solid rgba(255, 255, 255, 0.8);
            border-radius: 28px;
            background:
                linear-gradient(135deg, rgba(255, 255, 255, 0.96), rgba(240, 249, 255, 0.88));
            box-shadow: var(--shadow);
        }

        .eyebrow {
            display: inline-flex;
            width: fit-content;
            align-items: center;
            gap: 8px;
            padding: 7px 12px;
            border: 1px solid #bae6fd;
            border-radius: 999px;
            color: #0369a1;
            background: #e0f2fe;
            font-size: 12px;
            font-weight: 800;
            letter-spacing: 0.08em;
            text-transform: uppercase;
        }

        h1 {
            margin: 12px 0 8px;
            font-family: "Fredoka", "Inter", system-ui, sans-serif;
            font-size: clamp(30px, 5vw, 48px);
            line-height: 1.05;
            letter-spacing: -0.03em;
        }

        .lead {
            max-width: 62ch;
            margin: 0;
            color: var(--muted);
            font-size: 16px;
            line-height: 1.7;
        }

        .hero__meta {
            display: flex;
            flex-wrap: wrap;
            gap: 8px;
            align-items: center;
        }

        .pill {
            display: inline-flex;
            align-items: center;
            gap: 8px;
            padding: 9px 13px;
            border-radius: 999px;
            font-size: 13px;
            font-weight: 700;
        }

        .pill--ready {
            border: 1px solid #a7f3d0;
            color: #047857;
            background: #ecfdf5;
        }

        .pill--warning {
            border: 1px solid #fde68a;
            color: #b45309;
            background: #fffbeb;
        }

        .pill--env {
            border: 1px solid var(--line);
            color: var(--muted);
            background: #fff;
            font-family: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
            font-size: 12px;
        }

        .dot {
            width: 8px;
            height: 8px;
            border-radius: 50%;
            background: currentColor;
            box-shadow: 0 0 0 4px currentColor;
            opacity: 0.2;
        }

        .grid {
            display: grid;
            grid-template-columns: repeat(2, minmax(0, 1fr));
            gap: 16px;
            margin-top: 18px;
        }

        .card {
            display: flex;
            flex-direction: column;
            gap: 14px;
            padding: 22px;
            border: 1px solid rgba(219, 231, 241, 0.9);
            border-radius: 22px;
            background: var(--card);
            box-shadow: 0 12px 32px rgba(22, 50, 79, 0.06);
            backdrop-filter: blur(8px);
        }

        .card__head {
            display: flex;
            align-items: flex-start;
            justify-content: space-between;
            gap: 12px;
        }

        .card__title {
            display: flex;
            align-items: center;
            gap: 10px;
            font-size: 15px;
            font-weight: 800;
        }

        .card__icon {
            display: grid;
            width: 38px;
            height: 38px;
            place-items: center;
            border-radius: 12px;
            background: #f0f9ff;
            font-size: 19px;
        }

        .state {
            padding: 5px 9px;
            border-radius: 999px;
            font-size: 11px;
            font-weight: 800;
            letter-spacing: 0.04em;
            text-transform: uppercase;
        }

        .state--ok {
            color: #047857;
            background: #d1fae5;
        }

        .state--bad {
            color: #b91c1c;
            background: #fee2e2;
        }

        .metric {
            font-family: "Fredoka", "Inter", system-ui, sans-serif;
            font-size: 30px;
            font-weight: 700;
            line-height: 1;
            letter-spacing: -0.03em;
        }

        .meta {
            margin: 0;
            color: var(--muted);
            font-size: 13px;
            line-height: 1.6;
        }

        .checks {
            display: grid;
            gap: 7px;
            margin: 0;
            padding: 0;
            list-style: none;
        }

        .checks li {
            display: flex;
            align-items: center;
            justify-content: space-between;
            gap: 12px;
            padding: 8px 10px;
            border: 1px solid #edf3f8;
            border-radius: 10px;
            background: rgba(248, 251, 254, 0.8);
            font-size: 12.5px;
        }

        .checks li span:last-child {
            font-weight: 800;
            font-size: 11px;
            letter-spacing: 0.03em;
            text-transform: uppercase;
            color: #047857;
        }

        .checks li.is-bad span:last-child {
            color: #b91c1c;
        }

        .chips {
            display: flex;
            flex-wrap: wrap;
            gap: 6px;
        }

        .chip {
            padding: 5px 8px;
            border: 1px solid #bbf7d0;
            border-radius: 8px;
            color: #047857;
            background: #f0fdf4;
            font-size: 11px;
            font-weight: 700;
        }

        .chip--bad {
            border-color: #fecaca;
            color: #b91c1c;
            background: #fef2f2;
        }

        .notice {
            margin-top: 18px;
            padding: 16px 18px;
            border: 1px solid #a7f3d0;
            border-radius: 16px;
            color: #065f46;
            background: #ecfdf5;
            font-size: 14px;
            line-height: 1.6;
        }

        .notice--warning {
            border-color: #fde68a;
            color: #92400e;
            background: #fffbeb;
        }

        .footer {
            display: flex;
            flex-wrap: wrap;
            align-items: center;
            justify-content: space-between;
            gap: 10px;
            padding: 22px 4px 0;
            color: #7c8fa3;
            font-size: 12px;
        }

        .footer strong {
            color: #49657f;
        }

        @media (max-width: 720px) {
            .shell {
                padding-top: 24px;
            }

            .hero {
                padding: 24px;
                border-radius: 22px;
            }

            .grid {
                grid-template-columns: 1fr;
            }
        }
    </style>
</head>
<body>
    <main class="shell">
        <section class="hero">
            <div>
                <span class="eyebrow">🛠️ Pondasi aplikasi</span>
                <h1><?= $escape($appName) ?></h1>
                <p class="lead">
                    Portal tugas, ulangan harian, kuis barcode, dan ringkasan materi untuk Kelas 1–6.
                    Halaman ini memverifikasi bahwa PHP, MySQL, dan penyimpanan privat sudah terhubung.
                </p>
            </div>
            <div class="hero__meta">
                <span class="pill <?= $allReady ? 'pill--ready' : 'pill--warning' ?>">
                    <span class="dot"></span>
                    <?= $allReady ? 'Lingkungan siap' : 'Perlu perhatian' ?>
                </span>
                <span class="pill pill--env"><?= $escape($appEnvironment) ?></span>
            </div>
        </section>

        <section class="grid" aria-label="Status layanan">
            <article class="card">
                <div class="card__head">
                    <div class="card__title"><span class="card__icon">🐘</span> PHP</div>
                    <span class="state <?= $phpReady ? 'state--ok' : 'state--bad' ?>">
                        <?= $phpReady ? 'Aktif' : 'Perlu upgrade' ?>
                    </span>
                </div>
                <div class="metric"><?= $escape(PHP_VERSION) ?></div>
                <p class="meta">PHP-FPM 8.3 dengan ekstensi untuk PDO MySQL, unggah media, dan pemrosesan gambar.</p>
            </article>

            <article class="card">
                <div class="card__head">
                    <div class="card__title"><span class="card__icon">🧩</span> Ekstensi PHP</div>
                    <span class="state <?= $extensionsReady ? 'state--ok' : 'state--bad' ?>">
                        <?= $extensionsReady ? 'Lengkap' : 'Kurang' ?>
                    </span>
                </div>
                <div class="metric"><?= $activeExtensions ?>/<?= count($extensionChecks) ?></div>
                <div class="chips">
                    <?php foreach ($extensionChecks as $check): ?>
                        <span class="chip <?= $check['loaded'] ? '' : 'chip--bad' ?>">
                            <?= $escape($check['label']) ?>
                        </span>
                    <?php endforeach; ?>
                </div>
            </article>

            <article class="card">
                <div class="card__head">
                    <div class="card__title"><span class="card__icon">🐬</span> MySQL</div>
                    <span class="state <?= $database['ready'] ? 'state--ok' : 'state--bad' ?>">
                        <?= $database['ready'] ? 'Terhubung' : 'Belum siap' ?>
                    </span>
                </div>
                <div class="metric"><?= (int) $database['tables'] ?> tabel</div>
                <p class="meta">
                    <?php if ($database['version'] !== null): ?>
                        MySQL <?= $escape($database['version']) ?> · <?= $escape($database['message']) ?>
                    <?php else: ?>
                        <?= $escape($database['message']) ?>. Periksa kredensial pada <code>.env</code>.
                    <?php endif; ?>
                </p>
            </article>

            <article class="card">
                <div class="card__head">
                    <div class="card__title"><span class="card__icon">🗂️</span> Penyimpanan privat</div>
                    <span class="state <?= $storageReady ? 'state--ok' : 'state--bad' ?>">
                        <?= $storageReady ? 'Siap tulis' : 'Perlu izin' ?>
                    </span>
                </div>
                <ul class="checks">
                    <?php foreach ($storageChecks as $check): ?>
                        <li class="<?= $check['ready'] ? '' : 'is-bad' ?>">
                            <span><?= $escape($check['label']) ?></span>
                            <span><?= $check['ready'] ? 'OK' : 'Gagal' ?></span>
                        </li>
                    <?php endforeach; ?>
                </ul>
            </article>
        </section>

        <div class="notice <?= $allReady ? '' : 'notice--warning' ?>">
            <?php if ($allReady): ?>
                <strong>Semua pemeriksaan lulus.</strong> Berkas media tetap berada di luar <em>web root</em> dan hanya boleh diakses melalui endpoint terotorisasi.
            <?php else: ?>
                <strong>Lingkungan belum sepenuhnya siap.</strong> Periksa item yang berstatus gagal, lalu lihat <code>storage/logs/app.log</code>. Panduan lengkap tersedia di <code>docs/SETUP.md</code>.
            <?php endif; ?>
        </div>

        <footer class="footer">
            <span><strong>Rumah TUGAS Belajar</strong> · SD Ceria Belajar · Kelas 1–6</span>
            <span>PHP 8.3 · MySQL 8 · Nginx · Argon2id-ready</span>
        </footer>
    </main>
</body>
</html>
