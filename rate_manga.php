<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Content-Type");

$conn = new mysqli("localhost", "flutter_160421146", "ubaya", "flutter_160421146");
if ($conn->connect_error) {
    echo json_encode(["result" => "error", "message" => "unable to connect"]);
    exit;
}

$manga_id = $_POST['manga_id'] ?? null;
$user_id = $_POST['user_id'] ?? null;
$rating = $_POST['rating'] ?? null;

if (!$manga_id || !$user_id || !$rating) {
    echo json_encode(["result" => "error", "message" => "manga_id, user_id, and rating are required"]);
    $conn->close();
    exit;
}

$rating = intval($rating);
if ($rating < 1 || $rating > 5) {
    echo json_encode(["result" => "error", "message" => "rating must be between 1 and 5"]);
    $conn->close();
    exit;
}

$sql = "INSERT INTO ratings (manga_id, user_id, rating) VALUES (?, ?, ?)
        ON DUPLICATE KEY UPDATE rating = ?";
$stmt = $conn->prepare($sql);
$stmt->bind_param("isii", $manga_id, $user_id, $rating, $rating);
$stmt->execute();
$stmt->close();

$conn->close();

echo json_encode(["result" => "success", "message" => "Rating submitted"]);
?>
