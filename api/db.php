<?php
// ============================================================
//  db.php  –  Koneksi ke database MySQL (XAMPP / phpMyAdmin)
// ============================================================
//  Pastikan konfigurasi di bawah sesuai dengan pengaturan
//  XAMPP / phpMyAdmin di komputer Anda.
// ============================================================

define('DB_HOST', 'localhost');
define('DB_USER', 'root');      // default XAMPP
define('DB_PASS', '');          // default XAMPP (kosong)
define('DB_NAME', 'expense_tracker');

function getDB(): mysqli {
    $conn = new mysqli(DB_HOST, DB_USER, DB_PASS, DB_NAME);
    if ($conn->connect_error) {
        http_response_code(500);
        echo json_encode(['success' => false, 'message' => 'Koneksi gagal: ' . $conn->connect_error]);
        exit;
    }
    $conn->set_charset('utf8mb4');
    return $conn;
}
