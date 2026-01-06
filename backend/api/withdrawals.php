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

// Check if database connection failed
if ($db === null) {
    jsonResponse([
        'success' => false,
        'message' => 'Database connection failed. Please try again later.'
    ], 500);
}

$method = $_SERVER['REQUEST_METHOD'];

// GET - Retrieve withdrawal requests
if ($method === 'GET') {
    try {
        // Get user info
        $userQuery = "SELECT role FROM users WHERE user_id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $user = $userStmt->fetch(PDO::FETCH_ASSOC);

        $whereClause = "";
        $params = [];

        // Filter based on role
        if ($user['role'] === 'nasabah') {
            $whereClause = "WHERE w.user_id = :user_id";
            $params[':user_id'] = $userId;
        }

        // Filter by status
        if (isset($_GET['status'])) {
            $status = sanitizeInput($_GET['status']);
            if ($whereClause) {
                $whereClause .= " AND w.status = :status";
            } else {
                $whereClause = "WHERE w.status = :status";
            }
            $params[':status'] = $status;
        }

        $query = "
            SELECT 
                w.withdrawal_id as id,
                w.withdrawal_code,
                w.amount,
                w.withdrawal_method,
                w.e_wallet_number,
                w.status,
                w.notes,
                w.request_date,
                w.approval_date,
                u.full_name as customer_name,
                p.full_name as processor_name
            FROM withdrawals w
            JOIN users u ON w.user_id = u.user_id
            LEFT JOIN users p ON w.approved_by = p.user_id
            $whereClause
            ORDER BY w.request_date DESC
        ";

        $stmt = $db->prepare($query);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value);
        }
        $stmt->execute();
        $withdrawals = $stmt->fetchAll(PDO::FETCH_ASSOC);

        jsonResponse(true, 'Withdrawals retrieved successfully', $withdrawals);

    } catch (Exception $e) {
        jsonResponse(false, 'Error retrieving withdrawals: ' . $e->getMessage(), null, 500);
    }
}

// POST - Create withdrawal request
if ($method === 'POST') {
    try {
        $input = json_decode(file_get_contents('php://input'), true);

        if (!isset($input['amount']) || !isset($input['withdrawal_method'])) {
            jsonResponse(false, 'Missing required fields', null, 400);
        }

        $amount = (float)$input['amount'];
        $methodInput = sanitizeInput($input['withdrawal_method']);
        $accountInfo = isset($input['account_info']) ? sanitizeInput($input['account_info']) : null;
        $notes = isset($input['notes']) ? sanitizeInput($input['notes']) : null;

        // Map method names to database ENUM values
        $methodMap = [
            'Bank Transfer' => 'e-wallet',
            'Transfer Bank' => 'e-wallet',
            'E-Wallet' => 'e-wallet',
            'E-Wallet (GoPay/OVO/Dana)' => 'e-wallet',
            'Cash' => 'cash',
            'Tunai' => 'cash',
            'Tunai (Ambil di kantor)' => 'cash',
            'Goods' => 'goods',
            'Barang' => 'goods'
        ];

        $method = isset($methodMap[$methodInput]) ? $methodMap[$methodInput] : strtolower($methodInput);

        // Check if amount is valid
        if ($amount <= 0) {
            jsonResponse(false, 'Invalid amount', null, 400);
        }

        // Minimum withdrawal amount
        if ($amount < 10000) {
            jsonResponse(false, 'Minimum withdrawal amount is Rp 10,000', null, 400);
        }

        // Check customer balance
        $balanceQuery = "SELECT balance FROM users WHERE user_id = :user_id";
        $balanceStmt = $db->prepare($balanceQuery);
        $balanceStmt->bindParam(':user_id', $userId);
        $balanceStmt->execute();
        $customer = $balanceStmt->fetch(PDO::FETCH_ASSOC);

        if (!$customer) {
            jsonResponse(false, 'User not found', null, 404);
        }

        if ($customer['balance'] < $amount) {
            jsonResponse(false, 'Insufficient balance', null, 400);
        }

        // Start transaction
        $db->beginTransaction();

        // Generate withdrawal code
        $withdrawalCode = 'WD' . date('Ymd') . str_pad(rand(1, 9999), 4, '0', STR_PAD_LEFT);

        // Insert withdrawal request (using user_id, not nasabah_id)
        $query = "
            INSERT INTO withdrawals (withdrawal_code, user_id, amount, withdrawal_method, e_wallet_number, status, notes, request_date)
            VALUES (:withdrawal_code, :user_id, :amount, :method, :account_info, 'pending', :notes, NOW())
        ";

        $stmt = $db->prepare($query);
        $stmt->bindParam(':withdrawal_code', $withdrawalCode);
        $stmt->bindParam(':user_id', $userId);
        $stmt->bindParam(':amount', $amount);
        $stmt->bindParam(':method', $method);
        $stmt->bindParam(':account_info', $accountInfo);
        $stmt->bindParam(':notes', $notes);
        $stmt->execute();

        $withdrawalId = $db->lastInsertId();

        // Note: Transaction record will be created when withdrawal is approved/processed

        $db->commit();

        jsonResponse(true, 'Withdrawal request created successfully', [
            'withdrawal_id' => $withdrawalId,
            'withdrawal_code' => $withdrawalCode,
            'amount' => $amount,
            'status' => 'pending'
        ], 201);

    } catch (Exception $e) {
        if ($db->inTransaction()) {
            $db->rollBack();
        }
        jsonResponse(false, 'Error creating withdrawal request: ' . $e->getMessage(), null, 500);
    }
}

// PUT - Update withdrawal status (petugas/admin only)
if ($method === 'PUT') {
    try {
        // Check user role
        $userQuery = "SELECT role FROM users WHERE user_id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $user = $userStmt->fetch(PDO::FETCH_ASSOC);

        if (!in_array($user['role'], ['admin', 'petugas'])) {
            jsonResponse(false, 'Unauthorized', null, 403);
        }

        $input = json_decode(file_get_contents('php://input'), true);

        if (!isset($input['id']) || !isset($input['status'])) {
            jsonResponse(false, 'Missing required fields', null, 400);
        }

        $withdrawalId = (int)$input['id'];
        $status = sanitizeInput($input['status']);

        if (!in_array($status, ['approved', 'rejected', 'completed'])) {
            jsonResponse(false, 'Invalid status', null, 400);
        }

        // Get withdrawal info
        $withdrawalQuery = "SELECT user_id, amount, status as current_status FROM withdrawals WHERE withdrawal_id = :id";
        $withdrawalStmt = $db->prepare($withdrawalQuery);
        $withdrawalStmt->bindParam(':id', $withdrawalId);
        $withdrawalStmt->execute();
        $withdrawal = $withdrawalStmt->fetch(PDO::FETCH_ASSOC);

        if (!$withdrawal) {
            jsonResponse(false, 'Withdrawal not found', null, 404);
        }

        if ($withdrawal['current_status'] !== 'pending') {
            jsonResponse(false, 'Withdrawal already processed', null, 400);
        }

        // Start transaction
        $db->beginTransaction();

        // Update withdrawal status
        $updateQuery = "
            UPDATE withdrawals 
            SET status = :status, 
                approved_by = :processor, 
                approval_date = NOW(),
                rejection_reason = :rejection_reason
            WHERE withdrawal_id = :id
        ";
        $updateStmt = $db->prepare($updateQuery);
        $updateStmt->bindParam(':status', $status);
        $updateStmt->bindParam(':processor', $userId);
        $rejectionReason = isset($input['rejection_reason']) ? sanitizeInput($input['rejection_reason']) : null;
        $updateStmt->bindParam(':rejection_reason', $rejectionReason);
        $updateStmt->bindParam(':id', $withdrawalId);
        $updateStmt->execute();

        // Update customer balance if approved or completed
        if ($status === 'approved' || $status === 'completed') {
            $balanceQuery = "UPDATE users SET balance = balance - :amount WHERE user_id = :user_id";
            $balanceStmt = $db->prepare($balanceQuery);
            $balanceStmt->bindParam(':amount', $withdrawal['amount']);
            $balanceStmt->bindParam(':user_id', $withdrawal['user_id']);
            $balanceStmt->execute();
        }

        $db->commit();

        jsonResponse(true, 'Withdrawal updated successfully');

    } catch (Exception $e) {
        if ($db->inTransaction()) {
            $db->rollBack();
        }
        jsonResponse(false, 'Error updating withdrawal: ' . $e->getMessage(), null, 500);
    }
}

// DELETE - Cancel withdrawal (customer only, pending status only)
if ($method === 'DELETE') {
    try {
        $withdrawalId = isset($_GET['id']) ? (int)$_GET['id'] : 0;

        if (!$withdrawalId) {
            jsonResponse(false, 'Withdrawal ID required', null, 400);
        }

        // Get withdrawal info
        $withdrawalQuery = "SELECT user_id, status FROM withdrawals WHERE withdrawal_id = :id";
        $withdrawalStmt = $db->prepare($withdrawalQuery);
        $withdrawalStmt->bindParam(':id', $withdrawalId);
        $withdrawalStmt->execute();
        $withdrawal = $withdrawalStmt->fetch(PDO::FETCH_ASSOC);

        if (!$withdrawal) {
            jsonResponse(false, 'Withdrawal not found', null, 404);
        }

        if ($withdrawal['user_id'] != $userId) {
            jsonResponse(false, 'Unauthorized', null, 403);
        }

        if ($withdrawal['status'] !== 'pending') {
            jsonResponse(false, 'Cannot cancel processed withdrawal', null, 400);
        }

        // Update status to cancelled
        $query = "UPDATE withdrawals SET status = 'cancelled' WHERE withdrawal_id = :id";
        $stmt = $db->prepare($query);
        $stmt->bindParam(':id', $withdrawalId);
        $stmt->execute();

        jsonResponse(true, 'Withdrawal cancelled successfully');

    } catch (Exception $e) {
        jsonResponse(false, 'Error cancelling withdrawal: ' . $e->getMessage(), null, 500);
    }
}

jsonResponse(false, 'Method not allowed', null, 405);
