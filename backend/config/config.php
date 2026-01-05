<?php
/**
 * Application Configuration
 * EcoWaste Bank Management System
 */

// Error reporting
error_reporting(E_ALL);
ini_set('display_errors', 1);

// Timezone
date_default_timezone_set('Asia/Jakarta');

// Session configuration
ini_set('session.cookie_httponly', 1);
ini_set('session.use_only_cookies', 1);
ini_set('session.cookie_secure', 0); // Set to 1 in production with HTTPS

// Start session if not already started
if (session_status() === PHP_SESSION_NONE) {
    session_start();
}

// Application constants
define('APP_NAME', 'EcoWaste Bank');
define('APP_VERSION', '1.0.0');
define('BASE_URL', 'http://localhost/ecowastebank/');
define('UPLOAD_PATH', __DIR__ . '/../../uploads/');
define('MAX_FILE_SIZE', 5242880); // 5MB

// JWT Secret Key (Change this in production!)
define('JWT_SECRET_KEY', 'your-secret-key-change-in-production');
define('JWT_EXPIRATION_TIME', 86400); // 24 hours

// Pagination
define('ITEMS_PER_PAGE', 10);

// Points system
define('POINTS_PER_KG', 10);

// Minimum withdrawal amount
define('MIN_WITHDRAWAL', 50000);

// CORS Headers
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');
header('Content-Type: application/json; charset=UTF-8');

// Handle preflight requests
if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

// Include database configuration
require_once __DIR__ . '/database.php';

// Helper functions
function jsonResponse($data, $status_code = 200) {
    http_response_code($status_code);
    echo json_encode($data);
    exit();
}

function getAuthUser() {
    if (isset($_SESSION['user_id'])) {
        return [
            'user_id' => $_SESSION['user_id'],
            'username' => $_SESSION['username'],
            'role' => $_SESSION['role']
        ];
    }
    return null;
}

function requireAuth() {
    if (!isset($_SESSION['user_id'])) {
        jsonResponse(['error' => 'Unauthorized'], 401);
    }
}

function requireRole($roles) {
    requireAuth();
    if (!in_array($_SESSION['role'], $roles)) {
        jsonResponse(['error' => 'Forbidden'], 403);
    }
}

function sanitizeInput($data) {
    return htmlspecialchars(strip_tags(trim($data)));
}

function generateRandomString($length = 10) {
    return bin2hex(random_bytes($length / 2));
}
?>
