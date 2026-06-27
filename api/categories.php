<?php
// ============================================================
//  categories.php  –  GET semua kategori (untuk dropdown Flutter)
// ============================================================

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');

require_once __DIR__ . '/db.php';

$db     = getDB();
$result = $db->query("SELECT id, name, icon, color FROM categories ORDER BY name");

$categories = [];
while ($row = $result->fetch_assoc()) {
    $categories[] = [
        'id'    => (int) $row['id'],
        'name'  => $row['name'],
        'icon'  => $row['icon'],
        'color' => $row['color'],
    ];
}

echo json_encode(['success' => true, 'data' => $categories]);
$db->close();
