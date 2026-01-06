<?php
/**
 * Authentication API
 * Handles login, register, and logout
 */

require_once '../config/database.php';

function jsonResponse($data, $status_code = 200) {
    http_response_code($status_code);
    header('Content-Type: application/json');
    echo json_encode($data);
    exit();
}

/**
 * Generate random string for QR codes
 */
function generateRandomString($length = 10) {
    $characters = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ';
    $charactersLength = strlen($characters);
    $randomString = '';
    for ($i = 0; $i < $length; $i++) {
        $randomString .= $characters[rand(0, $charactersLength - 1)];
    }
    return $randomString;
}

$database = new Database();
$db = $database->getConnection();

// Check if database connection failed
if ($db === null) {
    jsonResponse([
        'success' => false,
        'message' => 'Database connection failed. Please try again later.'
    ], 500);
}

$method = $_SERVER['REQUEST_METHOD'];
$action = isset($_GET['action']) ? $_GET['action'] : '';

// Handle different actions
switch ($action) {
    case 'register':
        if ($method === 'POST') {
            register($db);
        }
        break;
    
    case 'login':
        if ($method === 'POST') {
            login($db);
        }
        break;
    
    case 'logout':
        logout();
        break;
    
    case 'check':
        checkAuth();
        break;
    
    default:
        jsonResponse(['error' => 'Invalid action'], 400);
}

/**
 * Register new user
 */
function register($db) {
    $data = json_decode(file_get_contents("php://input"));
    
    // Validate required fields
    if (empty($data->username) || empty($data->email) || empty($data->password) || empty($data->full_name)) {
        jsonResponse(['error' => 'All fields are required'], 400);
    }
    
    // Check if username or email already exists
    $query = "SELECT user_id FROM users WHERE username = :username OR email = :email";
    $stmt = $db->prepare($query);
    $stmt->bindParam(':username', $data->username);
    $stmt->bindParam(':email', $data->email);
    $stmt->execute();
    
    if ($stmt->rowCount() > 0) {
        jsonResponse(['error' => 'Username or email already exists'], 400);
    }
    
    // Hash password
    $password_hash = password_hash($data->password, PASSWORD_BCRYPT);
    
    // Generate QR code (placeholder)
    $qr_code = 'QR' . strtoupper(generateRandomString(10));
    
    // Insert new user
    $query = "INSERT INTO users (username, email, password_hash, full_name, phone, address, role, qr_code) 
              VALUES (:username, :email, :password_hash, :full_name, :phone, :address, :role, :qr_code)";
    
    $stmt = $db->prepare($query);
    $stmt->bindParam(':username', $data->username);
    $stmt->bindParam(':email', $data->email);
    $stmt->bindParam(':password_hash', $password_hash);
    $stmt->bindParam(':full_name', $data->full_name);
    $stmt->bindParam(':phone', $data->phone);
    $stmt->bindParam(':address', $data->address);
    $role = isset($data->role) ? $data->role : 'nasabah';
    $stmt->bindParam(':role', $role);
    $stmt->bindParam(':qr_code', $qr_code);
    
    if ($stmt->execute()) {
        $user_id = $db->lastInsertId();
        
        // Create welcome notification
        $notif_query = "INSERT INTO notifications (user_id, title, message, type) 
                        VALUES (:user_id, 'Selamat Datang!', 'Terima kasih telah bergabung dengan EcoWaste Bank', 'system')";
        $notif_stmt = $db->prepare($notif_query);
        $notif_stmt->bindParam(':user_id', $user_id);
        $notif_stmt->execute();
        
        jsonResponse([
            'success' => true,
            'message' => 'Registration successful',
            'user_id' => $user_id,
            'qr_code' => $qr_code
        ], 201);
    } else {
        jsonResponse(['error' => 'Registration failed'], 500);
    }
}

/**
 * User login
 */
function login($db) {
    session_start();
    
    $data = json_decode(file_get_contents("php://input"));
    
    // Check if JSON decode failed
    if ($data === null) {
        jsonResponse(['error' => 'Invalid JSON data'], 400);
    }
    
    if (empty($data->username) || empty($data->password)) {
        jsonResponse(['error' => 'Username and password are required'], 400);
    }
    
    // Get user by username or email
    $query = "SELECT user_id, username, email, password_hash, full_name, role, status, balance, points, level 
              FROM users WHERE username = :username OR email = :email";
    $stmt = $db->prepare($query);
    $stmt->bindParam(':username', $data->username);
    $stmt->bindParam(':email', $data->username);
    $stmt->execute();
    
    if ($stmt->rowCount() === 0) {
        jsonResponse(['error' => 'Invalid username or password'], 401);
    }
    
    $user = $stmt->fetch();
    
    // Check if account is active
    if ($user['status'] !== 'active') {
        jsonResponse(['error' => 'Account is not active'], 403);
    }
    
    // Verify password
    if (!password_verify($data->password, $user['password_hash'])) {
        jsonResponse(['error' => 'Invalid username or password'], 401);
    }
    
    // Update last login
    $update_query = "UPDATE users SET last_login = NOW() WHERE user_id = :user_id";
    $update_stmt = $db->prepare($update_query);
    $update_stmt->bindParam(':user_id', $user['user_id']);
    $update_stmt->execute();
    
    // Generate session token
    $token = bin2hex(random_bytes(32));
    
    // Set session
    $_SESSION['user_id'] = $user['user_id'];
    $_SESSION['username'] = $user['username'];
    $_SESSION['full_name'] = $user['full_name'];
    $_SESSION['role'] = $user['role'];
    $_SESSION['token'] = $token;
    $_SESSION['logged_in'] = true;
    
    // Return user data (without password)
    unset($user['password_hash']);
    
    jsonResponse([
        'success' => true,
        'message' => 'Login successful',
        'token' => $token,
        'user' => $user
    ]);
}

/**
 * User logout
 */
function logout() {
    session_start();
    
    // Clear all session variables
    $_SESSION = array();
    
    // Destroy the session cookie
    if (isset($_COOKIE[session_name()])) {
        setcookie(session_name(), '', time()-3600, '/');
    }
    
    // Destroy the session
    session_unset();
    session_destroy();
    
    jsonResponse([
        'success' => true,
        'message' => 'Logout successful'
    ]);
}

/**
 * Check authentication status
 */
/**
 * Check authentication status
 */
function checkAuth() {
    session_start();
    
    if (isset($_SESSION['user_id'])) {
        jsonResponse([
            'authenticated' => true,
            'user' => [
                'user_id' => $_SESSION['user_id'],
                'username' => $_SESSION['username'],
                'full_name' => $_SESSION['full_name'],
                'role' => $_SESSION['role']
            ]
        ]);
    } else {
        jsonResponse(['authenticated' => false], 401);
    }
}
?>
