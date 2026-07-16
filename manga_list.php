<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Content-Type");
$arr = null;

$conn = new mysqli("localhost", "flutter_160421146", "ubaya", "flutter_160421146");
if ($conn->connect_error) {
    $arr = ["result" => "error", "message" => "unable to connect"];
    echo json_encode($arr);
    exit;
}

$category_id = $_POST['category_id'] ?? null;

if (!$category_id) {
    $arr = ["result" => "error", "message" => "category_id is required"];
    echo json_encode($arr);
    exit;
}

$sql = "SELECT m.manga_id, m.title, m.author, m.status, m.cover_url, m.description
        FROM manga m
        JOIN manga_categories mc ON m.manga_id = mc.manga_id
        WHERE mc.category_id = ?";

$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $category_id);
$stmt->execute();
$result = $stmt->get_result();

$mangaList = [];
while ($row = $result->fetch_assoc()) {
    $mangaList[] = $row;
}

if (count($mangaList) > 0) {
    $arr = ["result" => "success", "data" => $mangaList];
} else {
    $arr = ["result" => "success", "data" => [], "message" => "no manga found"];
}

$conn->close();
echo json_encode($arr);
?>