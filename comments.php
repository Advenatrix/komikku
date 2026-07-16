<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Content-Type");
error_reporting(E_ALL);
ini_set('display_errors', 0);

set_exception_handler(function($e) {
    echo json_encode(["result" => "error", "message" => $e->getMessage()]);
});
set_error_handler(function($code, $msg) {
    echo json_encode(["result" => "error", "message" => "$msg ($code)"]);
    exit;
});

$conn = new mysqli("localhost", "flutter_160421146", "ubaya", "flutter_160421146");
if ($conn->connect_error) {
    echo json_encode(["result" => "error", "message" => "unable to connect"]);
    exit;
}

// Check if comments table exists
$tableCheck = $conn->query("SHOW TABLES LIKE 'comments'");
if ($tableCheck->num_rows == 0) {
    echo json_encode(["result" => "error", "message" => "comments table does not exist"]);
    $conn->close();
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
    if ($parent_comment_id) {
        $sql = "INSERT INTO comments (manga_id, user_id, comment_text, parent_comment_id) VALUES (?, ?, ?, ?)";
        $stmt = $conn->prepare($sql);
        if (!$stmt) {
            echo json_encode(["result" => "error", "message" => "prepare insert failed: " . $conn->error]);
            $conn->close();
            exit;
        }
        $pid = intval($parent_comment_id);
        $stmt->bind_param("issi", $manga_id, $user_id, $comment_text, $pid);
    } else {
        $sql = "INSERT INTO comments (manga_id, user_id, comment_text) VALUES (?, ?, ?)";
        $stmt = $conn->prepare($sql);
        if (!$stmt) {
            echo json_encode(["result" => "error", "message" => "prepare insert failed: " . $conn->error]);
            $conn->close();
            exit;
        }
        $stmt->bind_param("iss", $manga_id, $user_id, $comment_text);
    }
    if (!$stmt->execute()) {
        echo json_encode(["result" => "error", "message" => "execute insert failed: " . $stmt->error]);
        $stmt->close();
        $conn->close();
        exit;
    }
    $stmt->close();
}

// Fetch all top-level comments with replies
$sql = "SELECT c.comment_id, c.user_id, u.user_name, c.comment_text, c.parent_comment_id, c.created_at
        FROM comments c
        JOIN master_user u ON c.user_id COLLATE utf8mb4_general_ci = u.user_id COLLATE utf8mb4_general_ci
        WHERE c.manga_id = ? AND c.parent_comment_id IS NULL
        ORDER BY c.created_at DESC";

$stmt = $conn->prepare($sql);
if (!$stmt) {
    echo json_encode(["result" => "error", "message" => "prepare select failed: " . $conn->error]);
    $conn->close();
    exit;
}
$stmt->bind_param("i", $manga_id);
if (!$stmt->execute()) {
    echo json_encode(["result" => "error", "message" => "execute select failed: " . $stmt->error]);
    $stmt->close();
    $conn->close();
    exit;
}
$result = $stmt->get_result();

$comments = [];
while ($row = $result->fetch_assoc()) {
    $row['replies'] = [];

    $replySql = "SELECT c.comment_id, c.user_id, u.user_name, c.comment_text, c.parent_comment_id, c.created_at
                 FROM comments c
                 JOIN master_user u ON c.user_id COLLATE utf8mb4_general_ci = u.user_id COLLATE utf8mb4_general_ci
                 WHERE c.parent_comment_id = ?
                 ORDER BY c.created_at ASC";
    $replyStmt = $conn->prepare($replySql);
    if ($replyStmt) {
        $replyStmt->bind_param("i", $row['comment_id']);
        $replyStmt->execute();
        $replyResult = $replyStmt->get_result();

        while ($reply = $replyResult->fetch_assoc()) {
            $row['replies'][] = $reply;
        }
        $replyStmt->close();
    }

    $comments[] = $row;
}

$stmt->close();
$conn->close();

echo json_encode(["result" => "success", "data" => $comments]);
?>
