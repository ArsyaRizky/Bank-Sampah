<?php
class Database {
    private $host;
    private $db_name;
    private $username;
    private $password;
    public $conn;

    public function __construct() {
        // Use environment variables for Railway deployment
        // Railway uses $_ENV, fallback to getenv(), then localhost
        $this->host = $_ENV['DB_HOST'] ?? getenv('DB_HOST') ?: 'localhost';
        $this->db_name = $_ENV['DB_NAME'] ?? getenv('DB_NAME') ?: 'ecowastebank';
        $this->username = $_ENV['DB_USER'] ?? getenv('DB_USER') ?: 'root';
        $this->password = $_ENV['DB_PASSWORD'] ?? getenv('DB_PASSWORD') ?: '';
    }

    public function getConnection() {
        $this->conn = null;
        try {
            $port = $_ENV['DB_PORT'] ?? getenv('DB_PORT') ?: '3306';
            
            // Log connection attempt for debugging
            error_log("Attempting DB connection - Host: {$this->host}, Port: {$port}, DB: {$this->db_name}, User: {$this->username}");
            
            $this->conn = new PDO(
                "mysql:host=" . $this->host . ";port=" . $port . ";dbname=" . $this->db_name,
                $this->username,
                $this->password,
                array(PDO::ATTR_TIMEOUT => 5)
            );
            $this->conn->exec("set names utf8");
            $this->conn->setAttribute(PDO::ATTR_ERRMODE, PDO::ERRMODE_EXCEPTION);
        } catch(PDOException $exception) {
            error_log("Connection error: " . $exception->getMessage());
            // Don't echo in production - will corrupt JSON responses
            // Only return null, let the calling code handle it
        }
        return $this->conn;
    }
}