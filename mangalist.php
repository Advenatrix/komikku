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

$sql = "SELECT m.manga_id, m.title, m.author, m.status, m.cover_url, m.description,
               COALESCE(ROUND(AVG(r.rating), 1), 0) AS avg_rating,
               COUNT(r.rating) AS total_ratings
        FROM manga m
        JOIN manga_categories mc ON m.manga_id = mc.manga_id
        LEFT JOIN ratings r ON m.manga_id = r.manga_id
        WHERE mc.category_id = ?
        GROUP BY m.manga_id";

$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $category_id);
$stmt->execute();
$result = $stmt->get_result();

$mangaList = [];
while ($row = $result->fetch_assoc()) {
    $mangaList[] = $row;
}

$arr = ["result" => "success", "data" => $mangaList];

$conn->close();
echo json_encode($arr);
?>