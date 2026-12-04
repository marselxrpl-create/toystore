<?php

/**
 * Menyalin logo Toy Store menjadi ikon launcher Android
 * pada semua densitas mipmap.
 */
$source = __DIR__.'/../toy_store/assets/images/app_icon.png';
$base = __DIR__.'/../toy_store/android/app/src/main/res';

$sizes = [
    'mipmap-mdpi' => 48,
    'mipmap-hdpi' => 72,
    'mipmap-xhdpi' => 96,
    'mipmap-xxhdpi' => 144,
    'mipmap-xxxhdpi' => 192,
];

$src = imagecreatefrompng($source);

if ($src === false) {
    fwrite(STDERR, "Gagal membaca {$source}\n");
    exit(1);
}

foreach ($sizes as $folder => $size) {
    $dir = "{$base}/{$folder}";

    if (! is_dir($dir)) {
        mkdir($dir, 0777, true);
    }

    $canvas = imagecreatetruecolor($size, $size);
    imagecopyresampled($canvas, $src, 0, 0, 0, 0, $size, $size, imagesx($src), imagesy($src));

    $target = "{$dir}/ic_launcher.png";
    imagepng($canvas, $target);
    imagedestroy($canvas);

    echo "dibuat {$target} ({$size}x{$size})\n";
}

imagedestroy($src);
