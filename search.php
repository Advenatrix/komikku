<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Content-Type");

$conn = new mysqli("localhost", "flutter_160421146", "ubaya", "flutter_160421146");
if ($conn->connect_error) {
    echo json_encode(["result" => "error", "message" => "unable to connect"]);
    exit;
}

$keyword = $_POST['keyword'] ?? null;

if (!$keyword) {
    echo json_encode(["result" => "error", "message" => "keyword is required"]);
    $conn->close();
    exit;
}

$searchTerm = "%" . $keyword . "%";

$sql = "SELECT m.manga_id, m.title, m.author, m.status, m.cover_url, m.description,
               COALESCE(ROUND(AVG(r.rating), 1), 0) AS avg_rating,
               COUNT(r.rating) AS total_ratings
        FROM manga m
        LEFT JOIN ratings r ON m.manga_id = r.manga_id
        WHERE m.title LIKE ?
        GROUP BY m.manga_id
        ORDER BY m.title ASC";

$stmt = $conn->prepare($sql);
$stmt->bind_param("s", $searchTerm);
$stmt->execute();
$result = $stmt->get_result();

$mangaList = [];
while ($row = $result->fetch_assoc()) {
    $mangaList[] = $row;
}

$stmt->close();
$conn->close();

echo json_encode(["result" => "success", "data" => $mangaList]);
?>
