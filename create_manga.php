<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Content-Type");

$conn = new mysqli("localhost", "flutter_160421146", "ubaya", "flutter_160421146");
if ($conn->connect_error) {
    echo json_encode(["result" => "error", "message" => "unable to connect"]);
    exit;
}

$title = $_POST['title'] ?? null;
$author = $_POST['author'] ?? '';
$description = $_POST['description'] ?? '';
$user_id = $_POST['user_id'] ?? '';
$category_ids = $_POST['category_ids'] ?? '';

if (!$title) {
    echo json_encode(["result" => "error", "message" => "title is required"]);
    exit;
}

$sql = "INSERT INTO manga (title, author, description, created_by) VALUES (?, ?, ?, ?)";
$stmt = $conn->prepare($sql);
$stmt->bind_param("ssss", $title, $author, $description, $user_id);
$stmt->execute();
$manga_id = $conn->insert_id;

if (!empty($category_ids)) {
    $ids = explode(',', $category_ids);
    $sql2 = "INSERT INTO manga_categories (manga_id, category_id) VALUES (?, ?)";
    $stmt2 = $conn->prepare($sql2);
    foreach ($ids as $cat_id) {
        $cat_id = intval(trim($cat_id));
        if ($cat_id > 0) {
            $stmt2->bind_param("ii", $manga_id, $cat_id);
            $stmt2->execute();
        }
    }
}

$conn->close();

echo json_encode([
    "result" => "success",
    "message" => "Manga created",
    "manga_id" => $manga_id
]);
?>