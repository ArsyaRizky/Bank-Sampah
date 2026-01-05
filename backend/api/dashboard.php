<?php
header('Content-Type: application/json');
header('Access-Control-Allow-Origin: *');
header('Access-Control-Allow-Methods: GET, OPTIONS');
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

if ($method === 'GET') {
    try {
        // Get user role
        $userQuery = "SELECT user_id, role, full_name, email, balance, points, level FROM users WHERE user_id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $user = $userStmt->fetch(PDO::FETCH_ASSOC);

        if (!$user) {
            jsonResponse(false, 'User not found', null, 404);
        }

        $role = $user['role'];

        if ($role === 'nasabah') {
            getNasabahDashboard($db, $userId, $user);
        } elseif ($role === 'petugas') {
            getPetugasDashboard($db, $userId, $user);
        } elseif ($role === 'admin') {
            getAdminDashboard($db, $userId, $user);
        } else {
            jsonResponse(false, 'Invalid role', null, 400);
        }

    } catch (Exception $e) {
        jsonResponse(false, 'Error loading dashboard: ' . $e->getMessage(), null, 500);
    }
}

/**
 * Get Nasabah Dashboard Data
 */
function getNasabahDashboard($db, $userId, $user) {
    // Get user balance and stats
    $statsQuery = "
        SELECT 
            u.balance,
            u.points,
            (SELECT COUNT(*) FROM transactions WHERE nasabah_id = :user_id1 AND status = 'completed') as total_deposits,
            (SELECT COUNT(*) FROM withdrawals WHERE user_id = :user_id2) as total_withdrawals,
            (SELECT COALESCE(SUM(td.weight), 0) FROM transaction_details td
             JOIN transactions t ON td.transaction_id = t.transaction_id
             WHERE t.nasabah_id = :user_id3 AND t.status = 'completed') as total_waste
        FROM users u
        WHERE u.user_id = :user_id4
    ";
    $statsStmt = $db->prepare($statsQuery);
    $statsStmt->bindParam(':user_id1', $userId);
    $statsStmt->bindParam(':user_id2', $userId);
    $statsStmt->bindParam(':user_id3', $userId);
    $statsStmt->bindParam(':user_id4', $userId);
    $statsStmt->execute();
    $stats = $statsStmt->fetch(PDO::FETCH_ASSOC);
    
    // Get balance history for chart (last 6 months)
    $balanceHistoryQuery = "
        SELECT 
            DATE_FORMAT(transaction_date, '%b') as month,
            SUM(total_amount) as balance
        FROM transactions
        WHERE nasabah_id = :user_id5
        AND transaction_date >= DATE_SUB(NOW(), INTERVAL 6 MONTH)
        AND status = 'completed'
        GROUP BY DATE_FORMAT(transaction_date, '%Y-%m'), DATE_FORMAT(transaction_date, '%b')
        ORDER BY MIN(transaction_date) ASC
        LIMIT 6
    ";
    $balanceStmt = $db->prepare($balanceHistoryQuery);
    $balanceStmt->bindParam(':user_id5', $userId);
    $balanceStmt->execute();
    $balanceHistory = $balanceStmt->fetchAll(PDO::FETCH_ASSOC);
    
    // Get waste categories for chart
    $wasteQuery = "
        SELECT 
            wc.category_name as label,
            SUM(td.weight) as value
        FROM transaction_details td
        JOIN transactions t ON td.transaction_id = t.transaction_id
        JOIN waste_types wt ON td.waste_type_id = wt.waste_type_id
        JOIN waste_categories wc ON wt.category_id = wc.category_id
        WHERE t.nasabah_id = :user_id6 AND t.status = 'completed'
        GROUP BY wc.category_name
    ";
    $wasteStmt = $db->prepare($wasteQuery);
    $wasteStmt->bindParam(':user_id6', $userId);
    $wasteStmt->execute();
    $wasteCategories = $wasteStmt->fetchAll(PDO::FETCH_ASSOC);
    
    jsonResponse(true, 'Dashboard data retrieved', [
        'user' => [
            'name' => $user['full_name'],
            'email' => $user['email'],
            'level' => $user['level']
        ],
        'statistics' => [
            'balance' => $stats['balance'] ?? 0,
            'total_deposits' => $stats['total_deposits'] ?? 0,
            'total_withdrawals' => $stats['total_withdrawals'] ?? 0,
            'total_waste' => $stats['total_waste'] ?? 0,
            'reward_points' => $stats['points'] ?? 0
        ],
        'charts' => [
            'balance_history' => [
                'labels' => array_column($balanceHistory, 'month'),
                'values' => array_column($balanceHistory, 'balance')
            ],
            'waste_categories' => [
                'labels' => array_column($wasteCategories, 'label'),
                'values' => array_column($wasteCategories, 'value')
            ]
        ]
    ]);
}

/**
 * Get Petugas Dashboard Data
 */
function getPetugasDashboard($db, $userId, $user) {
    // Today's statistics
    $todayStatsQuery = "
        SELECT 
            COUNT(DISTINCT t.transaction_id) as today_transactions,
            COALESCE(SUM(t.total_amount), 0) as today_value,
            COALESCE(SUM(td.weight), 0) as today_waste
        FROM transactions t
        LEFT JOIN transaction_details td ON t.transaction_id = td.transaction_id
        WHERE t.petugas_id = :user_id 
        AND DATE(t.transaction_date) = CURDATE()
        AND t.status = 'completed'
    ";
    $todayStmt = $db->prepare($todayStatsQuery);
    $todayStmt->bindParam(':user_id', $userId);
    $todayStmt->execute();
    $todayStats = $todayStmt->fetch(PDO::FETCH_ASSOC);
    
    jsonResponse(true, 'Dashboard data retrieved', [
        'user' => [
            'name' => $user['full_name'],
            'email' => $user['email']
        ],
        'statistics' => [
            'today_transactions' => $todayStats['today_transactions'] ?? 0,
            'today_waste' => $todayStats['today_waste'] ?? 0,
            'today_value' => $todayStats['today_value'] ?? 0
        ]
    ]);
}

/**
 * Get Admin Dashboard Data
 */
function getAdminDashboard($db, $userId, $user) {
    // Overall statistics
    $statsQuery = "
        SELECT 
            (SELECT COUNT(*) FROM users WHERE role = 'nasabah' AND status = 'active') as total_customers,
            (SELECT COUNT(*) FROM transactions WHERE status = 'completed') as total_transactions,
            (SELECT COALESCE(SUM(t.total_amount), 0) FROM transactions t WHERE t.status = 'completed') as total_value,
            (SELECT COALESCE(SUM(td.weight), 0) 
             FROM transaction_details td 
             JOIN transactions t ON td.transaction_id = t.transaction_id
             WHERE t.status = 'completed') as total_waste
    ";
    $statsStmt = $db->prepare($statsQuery);
    $statsStmt->execute();
    $stats = $statsStmt->fetch(PDO::FETCH_ASSOC);
    
    // Monthly transactions for chart (last 6 months)
    $monthlyQuery = "
        SELECT 
            DATE_FORMAT(transaction_date, '%b') as month,
            COUNT(*) as count
        FROM transactions
        WHERE transaction_date >= DATE_SUB(NOW(), INTERVAL 6 MONTH)
        AND status = 'completed'
        GROUP BY DATE_FORMAT(transaction_date, '%Y-%m'), DATE_FORMAT(transaction_date, '%b')
        ORDER BY MIN(transaction_date) ASC
        LIMIT 6
    ";
    $monthlyStmt = $db->prepare($monthlyQuery);
    $monthlyStmt->execute();
    $monthlyTransactions = $monthlyStmt->fetchAll(PDO::FETCH_ASSOC);
    
    // Waste categories for chart
    $wasteQuery = "
        SELECT 
            wc.category_name as label,
            SUM(td.weight) as value
        FROM transaction_details td
        JOIN transactions t ON td.transaction_id = t.transaction_id
        JOIN waste_types wt ON td.waste_type_id = wt.waste_type_id
        JOIN waste_categories wc ON wt.category_id = wc.category_id
        WHERE t.status = 'completed'
        GROUP BY wc.category_name
    ";
    $wasteStmt = $db->prepare($wasteQuery);
    $wasteStmt->execute();
    $wasteCategories = $wasteStmt->fetchAll(PDO::FETCH_ASSOC);
    
    jsonResponse(true, 'Dashboard data retrieved', [
        'user' => [
            'name' => $user['full_name'],
            'email' => $user['email']
        ],
        'statistics' => [
            'total_customers' => $stats['total_customers'] ?? 0,
            'total_transactions' => $stats['total_transactions'] ?? 0,
            'total_waste' => $stats['total_waste'] ?? 0,
            'total_value' => $stats['total_value'] ?? 0
        ],
        'charts' => [
            'monthly_transactions' => [
                'labels' => array_column($monthlyTransactions, 'month'),
                'values' => array_column($monthlyTransactions, 'count')
            ],
            'waste_categories' => [
                'labels' => array_column($wasteCategories, 'label'),
                'values' => array_column($wasteCategories, 'value')
            ]
        ]
    ]);
}

