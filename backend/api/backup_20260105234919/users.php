<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS');
header('Access-Control-Allow-Headers: Content-Type, Authorization');

if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
    http_response_code(200);
    exit();
}

require_once '../config/database.php';
require_once '../config/config.php';

function authenticate() {
    $headers = getallheaders();
    if (!isset($headers['Authorization'])) {
        return null;
    }

    $token = str_replace('Bearer ', '', $headers['Authorization']);
    
    session_start();
    if (isset($_SESSION['user_id']) && isset($_SESSION['token']) && $_SESSION['token'] === $token) {
        return $_SESSION['user_id'];
    }
    
    return null;
}

function sanitizeInput($data) {
    return htmlspecialchars(strip_tags(trim($data)));
}

function jsonResponse($success, $message = '', $data = null, $code = 200) {
    http_response_code($code);
    echo json_encode([
        'success' => $success,
        'message' => $message,
        'data' => $data
    ]);
    exit();
}

$userId = authenticate();
if (!$userId) {
    jsonResponse(false, 'Unauthorized', null, 401);
}

$database = new Database();
$db = $database->getConnection();

$method = $_SERVER['REQUEST_METHOD'];

// GET - Retrieve users or user profile
if ($method === 'GET') {
    try {
        // Get current user role
        $userQuery = "SELECT role FROM users WHERE id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $currentUser = $userStmt->fetch(PDO::FETCH_ASSOC);

        // Get own profile
        if (isset($_GET['profile']) && $_GET['profile'] === 'true') {
            $query = "
                SELECT 
                    u.id,
                    u.name,
                    u.email,
                    u.phone,
                    u.address,
                    u.account_number,
                    u.role,
                    u.balance,
                    u.reward_points,
                    u.created_at,
                    (SELECT COUNT(*) FROM transactions WHERE customer_id = u.id) as total_transactions,
                    (SELECT COALESCE(SUM(td.weight), 0) FROM transaction_details td
                     JOIN transactions t ON td.transaction_id = t.id
                     WHERE t.customer_id = u.id) as total_waste
                FROM users u
                WHERE u.id = :user_id
            ";
            $stmt = $db->prepare($query);
            $stmt->bindParam(':user_id', $userId);
            $stmt->execute();
            $user = $stmt->fetch(PDO::FETCH_ASSOC);
            
            if ($user) {
                unset($user['password']);
                jsonResponse(true, 'Profile retrieved successfully', $user);
            } else {
                jsonResponse(false, 'User not found', null, 404);
            }
        }

        // Search for specific customer by account number
        if (isset($_GET['search'])) {
            $accountNumber = sanitizeInput($_GET['search']);
            $query = "
                SELECT 
                    id,
                    name,
                    email,
                    account_number,
                    balance,
                    role
                FROM users
                WHERE account_number = :account_number AND role = 'nasabah' AND status = 'active'
            ";
            $stmt = $db->prepare($query);
            $stmt->bindParam(':account_number', $accountNumber);
            $stmt->execute();
            $user = $stmt->fetch(PDO::FETCH_ASSOC);

            if ($user) {
                jsonResponse(true, 'User found', $user);
            } else {
                jsonResponse(false, 'User not found', null, 404);
            }
        }

        // Get all users (admin only)
        if ($currentUser['role'] === 'admin') {
            $query = "
                SELECT 
                    id,
                    name,
                    email,
                    phone,
                    account_number,
                    role,
                    status,
                    balance,
                    reward_points,
                    created_at
                FROM users
                WHERE role IN ('nasabah', 'petugas', 'admin')
                ORDER BY created_at DESC
            ";
            $stmt = $db->prepare($query);
            $stmt->execute();
            $users = $stmt->fetchAll(PDO::FETCH_ASSOC);

            jsonResponse(true, 'Users retrieved successfully', $users);
        }

        jsonResponse(false, 'No query parameter provided', null, 400);

    } catch (Exception $e) {
        jsonResponse(false, 'Error retrieving users: ' . $e->getMessage(), null, 500);
    }
}

// POST - Create new user or change password
if ($method === 'POST') {
    try {
        $input = json_decode(file_get_contents('php://input'), true);

        // Change password
        if (isset($_GET['action']) && $_GET['action'] === 'change-password') {
            if (!isset($input['old_password']) || !isset($input['new_password'])) {
                jsonResponse(false, 'Missing required fields', null, 400);
            }

            // Verify old password
            $query = "SELECT password FROM users WHERE id = :user_id";
            $stmt = $db->prepare($query);
            $stmt->bindParam(':user_id', $userId);
            $stmt->execute();
            $user = $stmt->fetch(PDO::FETCH_ASSOC);

            if (!password_verify($input['old_password'], $user['password'])) {
                jsonResponse(false, 'Old password is incorrect', null, 400);
            }

            // Update password
            $newPasswordHash = password_hash($input['new_password'], PASSWORD_DEFAULT);
            $updateQuery = "UPDATE users SET password = :password WHERE id = :user_id";
            $updateStmt = $db->prepare($updateQuery);
            $updateStmt->bindParam(':password', $newPasswordHash);
            $updateStmt->bindParam(':user_id', $userId);
            $updateStmt->execute();

            jsonResponse(true, 'Password changed successfully');
        }

        // Create new user (admin only)
        $userQuery = "SELECT role FROM users WHERE id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $currentUser = $userStmt->fetch(PDO::FETCH_ASSOC);

        if ($currentUser['role'] !== 'admin') {
            jsonResponse(false, 'Unauthorized', null, 403);
        }

        if (!isset($input['name']) || !isset($input['email']) || !isset($input['password']) || !isset($input['role'])) {
            jsonResponse(false, 'Missing required fields', null, 400);
        }

        $name = sanitizeInput($input['name']);
        $email = sanitizeInput($input['email']);
        $password = password_hash($input['password'], PASSWORD_DEFAULT);
        $role = sanitizeInput($input['role']);

        // Generate account number for nasabah
        $accountNumber = null;
        if ($role === 'nasabah') {
            $accountNumber = 'ECO' . date('Ymd') . rand(1000, 9999);
        }

        $query = "
            INSERT INTO users (name, email, password, role, account_number, status, created_at)
            VALUES (:name, :email, :password, :role, :account_number, 'active', NOW())
        ";

        $stmt = $db->prepare($query);
        $stmt->bindParam(':name', $name);
        $stmt->bindParam(':email', $email);
        $stmt->bindParam(':password', $password);
        $stmt->bindParam(':role', $role);
        $stmt->bindParam(':account_number', $accountNumber);
        $stmt->execute();

        $newUserId = $db->lastInsertId();

        jsonResponse(true, 'User created successfully', [
            'id' => $newUserId,
            'account_number' => $accountNumber
        ], 201);

    } catch (Exception $e) {
        jsonResponse(false, 'Error creating user: ' . $e->getMessage(), null, 500);
    }
}

// PUT - Update user
if ($method === 'PUT') {
    try {
        $input = json_decode(file_get_contents('php://input'), true);

        // Update own profile
        $updateFields = [];
        $params = [':user_id' => $userId];

        if (isset($input['name'])) {
            $updateFields[] = "name = :name";
            $params[':name'] = sanitizeInput($input['name']);
        }
        if (isset($input['email'])) {
            $updateFields[] = "email = :email";
            $params[':email'] = sanitizeInput($input['email']);
        }
        if (isset($input['phone'])) {
            $updateFields[] = "phone = :phone";
            $params[':phone'] = sanitizeInput($input['phone']);
        }
        if (isset($input['address'])) {
            $updateFields[] = "address = :address";
            $params[':address'] = sanitizeInput($input['address']);
        }

        if (empty($updateFields)) {
            jsonResponse(false, 'No fields to update', null, 400);
        }

        $updateFields[] = "updated_at = NOW()";
        $query = "UPDATE users SET " . implode(', ', $updateFields) . " WHERE id = :user_id";

        $stmt = $db->prepare($query);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value);
        }
        $stmt->execute();

        jsonResponse(true, 'Profile updated successfully');

    } catch (Exception $e) {
        jsonResponse(false, 'Error updating profile: ' . $e->getMessage(), null, 500);
    }
}

// DELETE - Delete user (admin only)
if ($method === 'DELETE') {
    try {
        // Check user role
        $userQuery = "SELECT role FROM users WHERE id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $currentUser = $userStmt->fetch(PDO::FETCH_ASSOC);

        if ($currentUser['role'] !== 'admin') {
            jsonResponse(false, 'Unauthorized', null, 403);
        }

        $id = isset($_GET['id']) ? (int)$_GET['id'] : 0;

        if (!$id) {
            jsonResponse(false, 'User ID required', null, 400);
        }

        // Soft delete by setting status to inactive
        $query = "UPDATE users SET status = 'inactive', updated_at = NOW() WHERE id = :id";
        $stmt = $db->prepare($query);
        $stmt->bindParam(':id', $id);
        $stmt->execute();

        jsonResponse(true, 'User deleted successfully');

    } catch (Exception $e) {
        jsonResponse(false, 'Error deleting user: ' . $e->getMessage(), null, 500);
    }
}

jsonResponse(false, 'Method not allowed', null, 405);
