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
$comment_text = $_POST['comment_text'] ?? null;
$parent_comment_id = $_POST['parent_comment_id'] ?? null;

if (!$manga_id) {
    echo json_encode(["result" => "error", "message" => "manga_id is required"]);
    $conn->close();
    exit;
}

// POST new comment or reply
if ($user_id && $comment_text) {
    $sql = "INSERT INTO comments (manga_id, user_id, comment_text, parent_comment_id) VALUES (?, ?, ?, ?)";
    $stmt = $conn->prepare($sql);
    $parentId = $parent_comment_id ? intval($parent_comment_id) : null;
    $stmt->bind_param("issi", $manga_id, $user_id, $comment_text, $parentId);
    $stmt->execute();
    $stmt->close();
}

// Fetch all top-level comments with replies
$sql = "SELECT c.comment_id, c.user_id, u.user_name, c.comment_text, c.parent_comment_id, c.created_at
        FROM comments c
        JOIN master_user u ON c.user_id = u.user_id
        WHERE c.manga_id = ? AND c.parent_comment_id IS NULL
        ORDER BY c.created_at DESC";

$stmt = $conn->prepare($sql);
$stmt->bind_param("i", $manga_id);
$stmt->execute();
$result = $stmt->get_result();

$comments = [];
while ($row = $result->fetch_assoc()) {
    $row['replies'] = [];

    $replySql = "SELECT c.comment_id, c.user_id, u.user_name, c.comment_text, c.parent_comment_id, c.created_at
                 FROM comments c
                 JOIN master_user u ON c.user_id = u.user_id
                 WHERE c.parent_comment_id = ?
                 ORDER BY c.created_at ASC";
    $replyStmt = $conn->prepare($replySql);
    $replyStmt->bind_param("i", $row['comment_id']);
    $replyStmt->execute();
    $replyResult = $replyStmt->get_result();

    while ($reply = $replyResult->fetch_assoc()) {
        $row['replies'][] = $reply;
    }
    $replyStmt->close();

    $comments[] = $row;
}

$stmt->close();
$conn->close();

echo json_encode(["result" => "success", "data" => $comments]);
?>
