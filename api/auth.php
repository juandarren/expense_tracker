<?php
// ============================================================
//  auth.php  –  Autentikasi dengan token session
//  POST /auth.php?action=register  → Daftarkan user baru
//  POST /auth.php?action=login     → Masuk & dapatkan token
//  POST /auth.php?action=logout    → Invalidasi token
// ============================================================

header('Content-Type: application/json; charset=utf-8');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: POST, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

date_default_timezone_set('Asia/Jakarta');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit;
}

require_once __DIR__ . '/db.php';

$action = $_GET['action'] ?? '';
$input  = json_decode(file_get_contents('php://input'), true) ?? [];
$db     = getDB();

// ── Helper: generate token ───────────────────────────────────
function generateToken(): string {
    return bin2hex(random_bytes(32)); // 64-char hex token
}

// ── Helper: auth middleware ──────────────────────────────────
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

// ════════════════════════════════════════════════════════════
//  REGISTER
// ════════════════════════════════════════════════════════════
if ($action === 'register') {
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') { http_response_code(405); exit; }

    $email    = strtolower(trim($input['email']    ?? ''));
    $password = trim($input['password'] ?? '');
    $name     = trim($input['name']     ?? $email);

    if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Format email tidak valid.']);
        exit;
    }
    if (strlen($password) < 6) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Password minimal 6 karakter.']);
        exit;
    }

    // Cek email sudah ada
    $check = $db->prepare("SELECT id FROM users WHERE email = ?");
    $check->bind_param('s', $email);
    $check->execute();
    if ($check->get_result()->num_rows > 0) {
        http_response_code(409);
        echo json_encode(['success' => false, 'message' => 'Email sudah terdaftar.']);
        exit;
    }

    $hash  = password_hash($password, PASSWORD_DEFAULT);
    $token = generateToken();
    $exp   = date('Y-m-d H:i:s', strtotime('+30 days'));

    $stmt = $db->prepare(
        "INSERT INTO users (email, password_hash, name, token, token_expires_at) VALUES (?, ?, ?, ?, ?)"
    );
    $stmt->bind_param('sssss', $email, $hash, $name, $token, $exp);

    if (!$stmt->execute()) {
        http_response_code(500);
        echo json_encode(['success' => false, 'message' => $stmt->error]);
        exit;
    }

    $userId = $stmt->insert_id;
    echo json_encode([
        'success' => true,
        'message' => 'Akun berhasil dibuat.',
        'token'   => $token,
        'user'    => ['id' => $userId, 'email' => $email, 'name' => $name],
    ]);
    $db->close();
    exit;
}

// ════════════════════════════════════════════════════════════
//  LOGIN
// ════════════════════════════════════════════════════════════
if ($action === 'login') {
    if ($_SERVER['REQUEST_METHOD'] !== 'POST') { http_response_code(405); exit; }

    $email    = strtolower(trim($input['email']    ?? ''));
    $password = trim($input['password'] ?? '');

    if (empty($email) || empty($password)) {
        http_response_code(422);
        echo json_encode(['success' => false, 'message' => 'Email dan password wajib diisi.']);
        exit;
    }

    $stmt = $db->prepare("SELECT id, email, name, password_hash FROM users WHERE email = ?");
    $stmt->bind_param('s', $email);
    $stmt->execute();
    $user = $stmt->get_result()->fetch_assoc();

    if (!$user || !password_verify($password, $user['password_hash'])) {
        http_response_code(401);
        echo json_encode(['success' => false, 'message' => 'Email atau password salah.']);
        exit;
    }

    // Generate token baru & perpanjang masa aktif
    $token = generateToken();
    $exp   = date('Y-m-d H:i:s', strtotime('+30 days'));
    $upd   = $db->prepare("UPDATE users SET token = ?, token_expires_at = ? WHERE id = ?");
    $upd->bind_param('ssi', $token, $exp, $user['id']);
    $upd->execute();

    echo json_encode([
        'success' => true,
        'message' => 'Login berhasil.',
        'token'   => $token,
        'user'    => ['id' => $user['id'], 'email' => $user['email'], 'name' => $user['name']],
    ]);
    $db->close();
    exit;
}

// ════════════════════════════════════════════════════════════
//  LOGOUT
// ════════════════════════════════════════════════════════════
if ($action === 'logout') {
    $user = requireAuth($db);
    $stmt = $db->prepare("UPDATE users SET token = NULL, token_expires_at = NULL WHERE id = ?");
    $stmt->bind_param('i', $user['id']);
    $stmt->execute();
    echo json_encode(['success' => true, 'message' => 'Logout berhasil.']);
    $db->close();
    exit;
}

// ════════════════════════════════════════════════════════════
//  ME  –  Validate token & return user info
// ════════════════════════════════════════════════════════════
if ($action === 'me') {
    $user = requireAuth($db);
    echo json_encode(['success' => true, 'user' => $user]);
    $db->close();
    exit;
}

http_response_code(400);
echo json_encode(['success' => false, 'message' => 'Action tidak dikenali. Gunakan: register, login, logout, me.']);
