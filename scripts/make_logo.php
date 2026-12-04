<?php

/**
 * Membuat logo Toy Store (assets/images/logo.png) memakai GD.
 * Logo digambar 4x lalu diperkecil agar tepinya halus.
 */
$size = 2048;
$img = imagecreatetruecolor($size, $size);
imagesavealpha($img, true);
imageantialias($img, true);

$transparent = imagecolorallocatealpha($img, 0, 0, 0, 127);
imagefill($img, 0, 0, $transparent);

$yellow = imagecolorallocate($img, 255, 201, 74);
$yellowDark = imagecolorallocate($img, 245, 178, 40);
$blue = imagecolorallocate($img, 85, 168, 245);
$blueDark = imagecolorallocate($img, 60, 140, 220);
$green = imagecolorallocate($img, 56, 184, 121);
$red = imagecolorallocate($img, 255, 119, 107);
$white = imagecolorallocate($img, 255, 255, 255);
$navy = imagecolorallocate($img, 37, 50, 74);

// Latar rounded square dengan gradasi vertikal sederhana.
$radius = 420;
$margin = 60;
$drawRoundedRect = function ($img, $x1, $y1, $x2, $y2, $radius, $color) {
    imagefilledrectangle($img, $x1 + $radius, $y1, $x2 - $radius, $y2, $color);
    imagefilledrectangle($img, $x1, $y1 + $radius, $x2, $y2 - $radius, $color);
    foreach ([[$x1 + $radius, $y1 + $radius], [$x2 - $radius, $y1 + $radius], [$x1 + $radius, $y2 - $radius], [$x2 - $radius, $y2 - $radius]] as [$cx, $cy]) {
        imagefilledellipse($img, $cx, $cy, $radius * 2, $radius * 2, $color);
    }
};

for ($y = $margin; $y <= $size - $margin; $y++) {
    $ratio = ($y - $margin) / ($size - $margin * 2);
    $r = (int) (255 - 12 * $ratio);
    $g = (int) (201 - 22 * $ratio);
    $b = (int) (74 - 30 * $ratio);
    $line = imagecolorallocate($img, $r, $g, $b);
    imageline($img, $margin, $y, $size - $margin, $y, $line);
}

// Masker sudut: gambar ulang sudut transparan.
$mask = imagecreatetruecolor($size, $size);
imagesavealpha($mask, true);
imagefill($mask, 0, 0, imagecolorallocatealpha($mask, 0, 0, 0, 127));
$drawRoundedRect($mask, $margin, $margin, $size - $margin, $size - $margin, $radius, imagecolorallocatealpha($mask, 0, 0, 0, 0));
for ($x = 0; $x < $size; $x++) {
    for ($y = 0; $y < $size; $y++) {
        if (($maskPixel = imagecolorat($mask, $x, $y)) >> 24 === 127) {
            imagesetpixel($img, $x, $y, $transparent);
        }
    }
}

// Balok susun (toy blocks) sebagai identitas utama.
$blockSize = 330;
$drawRoundedRect($img, 470, 470, 470 + $blockSize, 470 + $blockSize, 70, $blue);
$drawRoundedRect($img, 470 + $blockSize + 60, 470, 470 + $blockSize * 2 + 60, 470 + $blockSize, 70, $red);
$drawRoundedRect($img, 470, 470 + $blockSize + 60, 470 + $blockSize, 470 + $blockSize * 2 + 60, 70, $green);
$drawRoundedRect($img, 470 + $blockSize + 60, 470 + $blockSize + 60, 470 + $blockSize * 2 + 60, 470 + $blockSize * 2 + 60, 70, $white);

// Detail: roda mobil pada balok, bintang pada balok putih.
imagefilledellipse($img, 470 + 100, 470 + $blockSize - 40, 110, 110, $navy);
imagefilledellipse($img, 470 + $blockSize - 100, 470 + $blockSize - 40, 110, 110, $navy);
imagefilledellipse($img, 470 + 100, 470 + $blockSize - 40, 44, 44, $white);
imagefilledellipse($img, 470 + $blockSize - 100, 470 + $blockSize - 40, 44, 44, $white);

// Bintang sederhana pada balok putih memakai polygon.
$cx = 470 + $blockSize + 60 + $blockSize / 2;
$cy = 470 + $blockSize + 60 + $blockSize / 2;
$starPoints = [];
for ($i = 0; $i < 10; $i++) {
    $angle = -M_PI / 2 + $i * M_PI / 5;
    $r = $i % 2 === 0 ? 110 : 45;
    $starPoints[] = $cx + cos($angle) * $r;
    $starPoints[] = $cy + sin($angle) * $r;
}
imagefilledpolygon($img, $starPoints, $yellow);

// Judul kecil "TOY" di bawah blok tidak diperlukan; logo tetap ikonik.

$final = imagecreatetruecolor(512, 512);
imagesavealpha($final, true);
imagefill($final, 0, 0, $transparent);
imagecopyresampled($final, $img, 0, 0, 0, 0, 512, 512, $size, $size);

$target = __DIR__.'/../toy_store/assets/images/logo.png';
imagepng($final, $target);

// Variasi ikon aplikasi (latar penuh tanpa transparansi) untuk Android.
$icon = imagecreatetruecolor(512, 512);
imagefill($icon, 0, 0, imagecolorallocate($icon, 255, 253, 248));
imagecopy($icon, $final, 0, 0, 0, 0, 512, 512);
imagepng($icon, __DIR__.'/../toy_store/assets/images/app_icon.png');

echo "logo dibuat: {$target}\n";
echo 'ukuran: '.filesize($target)." bytes\n";
