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

// GET - Retrieve waste types
if ($method === 'GET') {
    try {
        $query = "
            SELECT 
                wt.waste_type_id as id,
                wt.waste_type_id,
                wt.waste_name as name,
                wt.price_per_unit as price,
                wt.unit,
                wt.description,
                wt.status,
                wc.category_name as category,
                wc.category_id,
                wt.created_at,
                wt.updated_at
            FROM waste_types wt
            JOIN waste_categories wc ON wt.category_id = wc.category_id
            WHERE wt.status = 'active'
            ORDER BY wc.category_name, wt.waste_name
        ";

        $stmt = $db->prepare($query);
        $stmt->execute();
        $wasteTypes = $stmt->fetchAll(PDO::FETCH_ASSOC);

        jsonResponse(true, 'Waste types retrieved successfully', $wasteTypes);

    } catch (Exception $e) {
        jsonResponse(false, 'Error retrieving waste types: ' . $e->getMessage(), null, 500);
    }
}

// POST - Create new waste type (admin/petugas only)
if ($method === 'POST') {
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

        // Support both old and new field names
        $name = $input['waste_name'] ?? $input['name'] ?? null;
        $category = $input['category_name'] ?? $input['category'] ?? null;
        $price = $input['price_per_unit'] ?? $input['price'] ?? null;

        if (!$name || !$category || !$price) {
            jsonResponse(false, 'Missing required fields', null, 400);
        }

        $wasteName = sanitizeInput($name);
        $categoryName = sanitizeInput($category);
        $price = (float)$price;
        $unit = isset($input['unit']) ? sanitizeInput($input['unit']) : 'kg';
        $description = isset($input['description']) ? sanitizeInput($input['description']) : null;

        // Get or create category
        $catQuery = "SELECT category_id FROM waste_categories WHERE category_name = :category_name";
        $catStmt = $db->prepare($catQuery);
        $catStmt->bindParam(':category_name', $categoryName);
        $catStmt->execute();
        $category = $catStmt->fetch(PDO::FETCH_ASSOC);

        if (!$category) {
            // Create new category
            $catCode = strtoupper(substr($categoryName, 0, 3));
            $insertCat = "INSERT INTO waste_categories (category_name, category_code) VALUES (:name, :code)";
            $insertCatStmt = $db->prepare($insertCat);
            $insertCatStmt->bindParam(':name', $categoryName);
            $insertCatStmt->bindParam(':code', $catCode);
            $insertCatStmt->execute();
            $categoryId = $db->lastInsertId();
        } else {
            $categoryId = $category['category_id'];
        }

        // Generate waste code
        $wasteCode = strtoupper(substr($categoryName, 0, 3)) . '-' . str_pad(rand(1, 999), 3, '0', STR_PAD_LEFT);

        $query = "
            INSERT INTO waste_types (category_id, waste_name, waste_code, price_per_unit, unit, description, status, created_at)
            VALUES (:category_id, :waste_name, :waste_code, :price, :unit, :description, 'active', NOW())
        ";

        $stmt = $db->prepare($query);
        $stmt->bindParam(':category_id', $categoryId);
        $stmt->bindParam(':waste_name', $wasteName);
        $stmt->bindParam(':waste_code', $wasteCode);
        $stmt->bindParam(':price', $price);
        $stmt->bindParam(':unit', $unit);
        $stmt->bindParam(':description', $description);
        $stmt->execute();

        $wasteTypeId = $db->lastInsertId();

        jsonResponse(true, 'Waste type created successfully', [
            'id' => $wasteTypeId
        ], 201);

    } catch (Exception $e) {
        jsonResponse(false, 'Error creating waste type: ' . $e->getMessage(), null, 500);
    }
}

// PUT - Update waste type (admin only)
if ($method === 'PUT') {
    try {
        // Check user role
        $userQuery = "SELECT role FROM users WHERE user_id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $user = $userStmt->fetch(PDO::FETCH_ASSOC);

        if ($user['role'] !== 'admin') {
            jsonResponse(false, 'Unauthorized', null, 403);
        }

        $input = json_decode(file_get_contents('php://input'), true);

        if (!isset($input['id'])) {
            jsonResponse(false, 'Waste type ID required', null, 400);
        }

        $id = (int)$input['id'];
        $updateFields = [];
        $params = [':id' => $id];

        if (isset($input['name'])) {
            $updateFields[] = "waste_name = :name";
            $params[':name'] = sanitizeInput($input['name']);
        }
        if (isset($input['category'])) {
            // Get category_id from category name
            $categoryName = sanitizeInput($input['category']);
            $catQuery = "SELECT category_id FROM waste_categories WHERE category_name = :category_name";
            $catStmt = $db->prepare($catQuery);
            $catStmt->bindParam(':category_name', $categoryName);
            $catStmt->execute();
            $category = $catStmt->fetch(PDO::FETCH_ASSOC);
            if ($category) {
                $updateFields[] = "category_id = :category_id";
                $params[':category_id'] = $category['category_id'];
            }
        }
        if (isset($input['price'])) {
            $updateFields[] = "price_per_unit = :price";
            $params[':price'] = (float)$input['price'];
        }
        if (isset($input['description'])) {
            $updateFields[] = "description = :description";
            $params[':description'] = sanitizeInput($input['description']);
        }
        if (isset($input['status'])) {
            $updateFields[] = "status = :status";
            $params[':status'] = sanitizeInput($input['status']);
        }

        if (empty($updateFields)) {
            jsonResponse(false, 'No fields to update', null, 400);
        }

        $updateFields[] = "updated_at = NOW()";
        $query = "UPDATE waste_types SET " . implode(', ', $updateFields) . " WHERE waste_type_id = :id";

        $stmt = $db->prepare($query);
        foreach ($params as $key => $value) {
            $stmt->bindValue($key, $value);
        }
        $stmt->execute();

        jsonResponse(true, 'Waste type updated successfully');

    } catch (Exception $e) {
        jsonResponse(false, 'Error updating waste type: ' . $e->getMessage(), null, 500);
    }
}

// DELETE - Delete waste type (admin only)
if ($method === 'DELETE') {
    try {
        // Check user role
        $userQuery = "SELECT role FROM users WHERE user_id = :user_id";
        $userStmt = $db->prepare($userQuery);
        $userStmt->bindParam(':user_id', $userId);
        $userStmt->execute();
        $user = $userStmt->fetch(PDO::FETCH_ASSOC);

        if ($user['role'] !== 'admin') {
            jsonResponse(false, 'Unauthorized', null, 403);
        }

        $id = isset($_GET['id']) ? (int)$_GET['id'] : 0;

        if (!$id) {
            jsonResponse(false, 'Waste type ID required', null, 400);
        }

        // Soft delete by setting status to inactive
        $query = "UPDATE waste_types SET status = 'inactive', updated_at = NOW() WHERE waste_type_id = :id";
        $stmt = $db->prepare($query);
        $stmt->bindParam(':id', $id);
        $stmt->execute();

        jsonResponse(true, 'Waste type deleted successfully');

    } catch (Exception $e) {
        jsonResponse(false, 'Error deleting waste type: ' . $e->getMessage(), null, 500);
    }
}

jsonResponse(false, 'Method not allowed', null, 405);
