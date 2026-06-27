<?php
// ============================================================
//  expenses.php  –  REST API dengan Auth & Data by UID
//  Semua endpoint WAJIB mengirim: Authorization: Bearer <token>
// ============================================================

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

date_default_timezone_set('Asia/Jakarta');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

require_once __DIR__ . '/db.php';

// ── Auth Middleware ──────────────────────────────────────────
function getBearerToken(): ?string {
    if (isset($_SERVER['HTTP_AUTHORIZATION'])) {
        if (preg_match('/Bearer\s+(.+)/i', $_SERVER['HTTP_AUTHORIZATION'], $m)) {
            return $m[1];
        }
    }
    if (isset($_SERVER['REDIRECT_HTTP_AUTHORIZATION'])) {
        if (preg_match('/Bearer\s+(.+)/i', $_SERVER['REDIRECT_HTTP_AUTHORIZATION'], $m)) {
            return $m[1];
        }
    }
    if (function_exists('getallheaders')) {
        $headers = getallheaders();
        foreach ($headers as $key => $value) {
            if (strcasecmp($key, 'Authorization') === 0) {
                if (preg_match('/Bearer\s+(.+)/i', $value, $m)) {
                    return $m[1];
                }
            }
        }
    }
    return null;
}

function requireAuth($db): array {
    $token = getBearerToken();
    if (!$token) {
        http_response_code(401);
        echo json_encode(['success' => false, 'message' => 'Token tidak ditemukan. Silakan login.', 'code' => 'NO_TOKEN']);
        exit;
    }
    $stmt  = $db->prepare("SELECT id, email FROM users WHERE token = ? AND token_expires_at > NOW()");
    $stmt->bind_param('s', $token);
    $stmt->execute();
    $result = $stmt->get_result();
    if ($result->num_rows === 0) {
        http_response_code(401);
        echo json_encode(['success' => false, 'message' => 'Token tidak valid atau sudah kedaluwarsa.', 'code' => 'TOKEN_EXPIRED']);
        exit;
    }
    return $result->fetch_assoc();
}

$db     = getDB();
$method = $_SERVER['REQUEST_METHOD'];

// Validasi token di semua endpoint
$authUser = requireAuth($db);
$userId   = (int) $authUser['id'];

// ── GET: Ambil expense milik user yang login ────────────────
if ($method === 'GET') {
    $sql = "
        SELECT
            e.id, e.title, e.amount, e.category_id,
            c.name  AS category_name,
            c.icon  AS category_icon,
            c.color AS category_color,
            e.date, e.note, e.created_at
        FROM expenses e
        LEFT JOIN categories c ON c.id = e.category_id
        WHERE e.user_id = ?
        ORDER BY e.date DESC, e.created_at DESC
    ";

    $stmt = $db->prepare($sql);
    $stmt->bind_param('i', $userId);
    $stmt->execute();
    $result = $stmt->get_result();

    $expenses = [];
    while ($row = $result->fetch_assoc()) {
        $expId   = (int) $row['id'];
        $tagsSql = "
            SELECT t.id, t.name, t.color
            FROM tags t
            INNER JOIN expense_tags et ON et.tag_id = t.id
            WHERE et.expense_id = $expId
        ";
        $tagsResult = $db->query($tagsSql);
        $tags = [];
        if ($tagsResult) {
            while ($tag = $tagsResult->fetch_assoc()) {
                $tags[] = [
                    'id'    => (int) $tag['id'],
                    'name'  => $tag['name'],
                    'color' => $tag['color'],
                ];
            }
        }

        $expenses[] = [
            'id'             => $expId,
            'title'          => $row['title'],
            'amount'         => (float) $row['amount'],
            'category_id'    => (int)   $row['category_id'],
            'category_name'  => $row['category_name']  ?? '',
            'category_icon'  => $row['category_icon']  ?? '📁',
            'category_color' => $row['category_color'] ?? '#6C63FF',
            'date'           => $row['date'],
            'note'           => $row['note'],
            'tags'           => $tags,
        ];
    }

    echo json_encode(['success' => true, 'data' => $expenses]);
    $db->close();
    exit;
}

// ── POST: Tambah expense untuk user yang login ──────────────
if ($method === 'POST') {
    $input = json_decode(file_get_contents('php://input'), true);

    if (!$input) {
        http_response_code(400);
        echo json_encode(['success' => false, 'message' => 'Body JSON tidak valid']);
        exit;
    }

    $title      = trim($input['title']      ?? '');
    $amount     = floatval($input['amount'] ?? 0);
    $categoryId = intval($input['category_id'] ?? 0);
    $date       = trim($input['date']       ?? date('Y-m-d'));
    $note       = trim($input['note']       ?? '');
    $tagIds     = $input['tag_ids']         ?? [];

    if (empty($title)) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Judul tidak boleh kosong']);
        exit;
    }
    if ($amount <= 0) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Jumlah harus lebih dari 0']);
        exit;
    }
    if ($categoryId <= 0) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Kategori wajib dipilih']);
        exit;
    }

    $stmt = $db->prepare(
        "INSERT INTO expenses (user_id, title, amount, category_id, date, note) VALUES (?, ?, ?, ?, ?, ?)"
    );
    $noteVal = $note ?: null;
    $stmt->bind_param('isdiss', $userId, $title, $amount, $categoryId, $date, $noteVal);

    if (!$stmt->execute()) {
        http_response_code(500);
        echo json_encode(['success' => false, 'message' => $stmt->error]);
        exit;
    }

    $newId = $stmt->insert_id;
    $stmt->close();

    if (!empty($tagIds)) {
        $tagStmt = $db->prepare(
            "INSERT IGNORE INTO expense_tags (expense_id, tag_id) VALUES (?, ?)"
        );
        foreach ($tagIds as $tagId) {
            $tagStmt->bind_param('ii', $newId, $tagId);
            $tagStmt->execute();
        }
        $tagStmt->close();
    }

    http_response_code(201);
    echo json_encode(['success' => true, 'id' => $newId, 'message' => 'Expense berhasil ditambahkan']);
    $db->close();
    exit;
}

// ── DELETE: Hapus expense milik user yang login saja ────────
if ($method === 'DELETE') {
    $id = intval($_GET['id'] ?? 0);

    if ($id <= 0) {
        http_response_code(400);
        echo json_encode(['success' => false, 'message' => 'ID tidak valid']);
        exit;
    }

    // Pastikan expense ini milik user yang login
    $stmt = $db->prepare("DELETE FROM expenses WHERE id = ? AND user_id = ?");
    $stmt->bind_param('ii', $id, $userId);

    if (!$stmt->execute()) {
        http_response_code(500);
        echo json_encode(['success' => false, 'message' => $stmt->error]);
        exit;
    }

    if ($stmt->affected_rows === 0) {
        http_response_code(404);
        echo json_encode(['success' => false, 'message' => 'Expense tidak ditemukan atau bukan milik Anda']);
        $stmt->close();
        $db->close();
        exit;
    }

    $stmt->close();
    echo json_encode(['success' => true, 'message' => 'Expense berhasil dihapus']);
    $db->close();
    exit;
}

http_response_code(405);
echo json_encode(['success' => false, 'message' => 'Method tidak diizinkan']);
