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
    
    // Simple session-based auth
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

// GET - Retrieve transactions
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
            $whereClause = "WHERE t.nasabah_id = :user_id";
            $params[':user_id'] = $userId;
        } elseif ($user['role'] === 'petugas') {
            $whereClause = "WHERE t.petugas_id = :user_id";
            $params[':user_id'] = $userId;
        }

        // Admin can see all or filter by specific user
        if (isset($_GET['all']) && $user['role'] === 'admin') {
            $whereClause = "WHERE t.status != 'cancelled'";
        }

        // Check for recent transactions
        if (isset($_GET['recent'])) {
            $limit = (int)$_GET['recent'];
            $orderBy = "ORDER BY t.transaction_date DESC LIMIT $limit";
        } else {
            $page = isset($_GET['page']) ? (int)$_GET['page'] : 1;
            $perPage = 10;
            $offset = ($page - 1) * $perPage;
            $orderBy = "ORDER BY t.transaction_date DESC LIMIT $perPage OFFSET $offset";
        }

        $query = "
            SELECT 
                t.transaction_id as id,
                t.total_amount as amount,
                t.transaction_date,
                t.notes as description,
                t.status,
                t.total_weight as weight,
                c.full_name as customer_name,
                wt.waste_name as waste_type_name,
                u.full_name as officer_name
            FROM transactions t
            LEFT JOIN transaction_details td ON t.transaction_id = td.transaction_id
            LEFT JOIN users c ON t.nasabah_id = c.user_id
            LEFT JOIN waste_types wt ON td.waste_type_id = wt.waste_type_id
            LEFT JOIN users u ON t.petugas_id = u.user_id
            $whereClause
            $orderBy
        ";

        $stmt = $db->prepare($query);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value);
        }
        $stmt->execute();
        $transactions = $stmt->fetchAll(PDO::FETCH_ASSOC);

        // Get total count for pagination
        $countQuery = "SELECT COUNT(*) as total FROM transactions t $whereClause";
        $countStmt = $db->prepare($countQuery);
        foreach ($params as $key => $value) {
            $countStmt->bindValue($key, $value);
        }
        $countStmt->execute();
        $total = $countStmt->fetch(PDO::FETCH_ASSOC)['total'];

        jsonResponse(true, 'Transactions retrieved successfully', [
            'transactions' => $transactions,
            'pagination' => [
                'total' => $total,
                'showing' => count($transactions),
                'page' => $page ?? 1
            ]
        ]);

    } catch (Exception $e) {
        jsonResponse(false, 'Error retrieving transactions: ' . $e->getMessage(), null, 500);
    }
}

// POST - Create new transaction (deposit)
if ($method === 'POST') {
    try {
        $input = json_decode(file_get_contents('php://input'), true);

        // Validate input
        if (!isset($input['customer_id']) || !isset($input['waste_type_id']) || 
            !isset($input['weight']) || !isset($input['price_per_kg']) || !isset($input['amount'])) {
            jsonResponse(false, 'Missing required fields', null, 400);
        }

        $nasabahId = (int)$input['customer_id'];
        $wasteTypeId = (int)$input['waste_type_id'];
        $weight = (float)$input['weight'];
        $pricePerKg = (float)$input['price_per_kg'];
        $amount = (float)$input['amount'];
        $notes = isset($input['notes']) ? sanitizeInput($input['notes']) : null;

        // Start transaction
        $db->beginTransaction();

        // Insert transaction
        $transactionQuery = "
            INSERT INTO transactions (nasabah_id, petugas_id, total_amount, total_weight, transaction_date, notes, status)
            VALUES (:nasabah_id, :petugas_id, :total_amount, :total_weight, NOW(), :notes, 'completed')
        ";
        $transactionStmt = $db->prepare($transactionQuery);
        $transactionStmt->bindParam(':nasabah_id', $nasabahId);
        $transactionStmt->bindParam(':petugas_id', $userId);
        $transactionStmt->bindParam(':total_amount', $amount);
        $transactionStmt->bindParam(':total_weight', $weight);
        $transactionStmt->bindParam(':notes', $notes);
        $transactionStmt->execute();

        $transactionId = $db->lastInsertId();

        // Insert transaction details
        $detailQuery = "
            INSERT INTO transaction_details (transaction_id, waste_type_id, weight, price_per_unit, subtotal)
            VALUES (:transaction_id, :waste_type_id, :weight, :price_per_unit, :subtotal)
        ";
        $detailStmt = $db->prepare($detailQuery);
        $detailStmt->bindParam(':transaction_id', $transactionId);
        $detailStmt->bindParam(':waste_type_id', $wasteTypeId);
        $detailStmt->bindParam(':weight', $weight);
        $detailStmt->bindParam(':price_per_unit', $pricePerKg);
        $detailStmt->bindParam(':subtotal', $amount);
        $detailStmt->execute();

        // Calculate reward points (1 point per 1000 rupiah)
        $earnedPoints = floor($amount / 1000);

        // Update customer balance and points in a single query to avoid trigger conflicts
        $updateQuery = "UPDATE users SET balance = balance + :amount, points = points + :points WHERE user_id = :nasabah_id";
        $updateStmt = $db->prepare($updateQuery);
        $updateStmt->bindParam(':amount', $amount);
        $updateStmt->bindParam(':points', $earnedPoints);
        $updateStmt->bindParam(':nasabah_id', $nasabahId);
        $updateStmt->execute();

        $db->commit();

        jsonResponse(true, 'Transaction created successfully', [
            'transaction_id' => $transactionId,
            'amount' => $amount,
            'points_earned' => $earnedPoints
        ], 201);

    } catch (Exception $e) {
        if ($db->inTransaction()) {
            $db->rollBack();
        }
        jsonResponse(false, 'Error creating transaction: ' . $e->getMessage(), null, 500);
    }
}

// PUT - Update transaction (limited use)
if ($method === 'PUT') {
    try {
        $input = json_decode(file_get_contents('php://input'), true);

        if (!isset($input['id']) || !isset($input['status'])) {
            jsonResponse(false, 'Missing required fields', null, 400);
        }

        $transactionId = (int)$input['id'];
        $status = sanitizeInput($input['status']);

        if (!in_array($status, ['pending', 'completed', 'cancelled'])) {
            jsonResponse(false, 'Invalid status', null, 400);
        }

        $query = "UPDATE transactions SET status = :status WHERE transaction_id = :id";
        $stmt = $db->prepare($query);
        $stmt->bindParam(':status', $status);
        $stmt->bindParam(':id', $transactionId);
        $stmt->execute();

        jsonResponse(true, 'Transaction updated successfully');

    } catch (Exception $e) {
        jsonResponse(false, 'Error updating transaction: ' . $e->getMessage(), null, 500);
    }
}

// DELETE - Delete transaction (admin only)
if ($method === 'DELETE') {
    try {
        // Check if user is admin
        $userQuery = "SELECT role FROM users WHERE user_id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $user = $userStmt->fetch(PDO::FETCH_ASSOC);

        if ($user['role'] !== 'admin') {
            jsonResponse(false, 'Unauthorized', null, 403);
        }

        $transactionId = isset($_GET['id']) ? (int)$_GET['id'] : 0;

        if (!$transactionId) {
            jsonResponse(false, 'Transaction ID required', null, 400);
        }

        $db->beginTransaction();

        // Delete transaction details first
        $deleteDetailsQuery = "DELETE FROM transaction_details WHERE transaction_id = :id";
        $deleteDetailsStmt = $db->prepare($deleteDetailsQuery);
        $deleteDetailsStmt->bindParam(':id', $transactionId);
        $deleteDetailsStmt->execute();

        // Delete transaction
        $deleteQuery = "DELETE FROM transactions WHERE transaction_id = :id";
        $deleteStmt = $db->prepare($deleteQuery);
        $deleteStmt->bindParam(':id', $transactionId);
        $deleteStmt->execute();

        $db->commit();

        jsonResponse(true, 'Transaction deleted successfully');

    } catch (Exception $e) {
        if ($db->inTransaction()) {
            $db->rollBack();
        }
        jsonResponse(false, 'Error deleting transaction: ' . $e->getMessage(), null, 500);
    }
}

jsonResponse(false, 'Method not allowed', null, 405);
