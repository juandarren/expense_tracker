<?php
// ============================================================
//  tags.php  –  GET semua tag (untuk multiselect Flutter)
// ============================================================

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');

require_once __DIR__ . '/db.php';

$db     = getDB();
$result = $db->query("SELECT id, name, color FROM tags ORDER BY name");

$tags = [];
if ($result) {
    while ($row = $result->fetch_assoc()) {
        $tags[] = [
            'id'    => (int) $row['id'],
            'name'  => $row['name'],
            'color' => $row['color'],
        ];
    }
}

echo json_encode(['success' => true, 'data' => $tags]);
$db->close();
