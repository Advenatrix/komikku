    <?php
    header("Access-Control-Allow-Origin: *");
    header("Access-Control-Allow-Headers: Content-Type");

    $conn = new mysqli("localhost", "flutter_160421146", "ubaya", "flutter_160421146");
    if ($conn->connect_error) {
        echo json_encode(["result" => "error", "message" => "unable to connect"]);
        exit;
    }

    $manga_id = $_POST['manga_id'] ?? null;

    if (!$manga_id) {
        echo json_encode(["result" => "error", "message" => "manga_id is required"]);
        exit;
    }

    $sql = "SELECT m.manga_id, m.title, m.author, m.status, m.cover_url, m.description,
                COALESCE(ROUND(AVG(r.rating), 1), 0) AS avg_rating,
                COUNT(r.rating) AS total_ratings
            FROM manga m
            LEFT JOIN ratings r ON m.manga_id = r.manga_id
            WHERE m.manga_id = ?
            GROUP BY m.manga_id";

    $stmt = $conn->prepare($sql);
    $stmt->bind_param("i", $manga_id);
    $stmt->execute();
    $result = $stmt->get_result();
    $manga = $result->fetch_assoc();

    if (!$manga) {
        echo json_encode(["result" => "error", "message" => "manga not found"]);
        $conn->close();
        exit;
    }

    $pageSql = "SELECT page_id, page_number, image_url FROM manga_pages WHERE manga_id = ? ORDER BY page_number ASC";
    $pageStmt = $conn->prepare($pageSql);
    $pageStmt->bind_param("i", $manga_id);
    $pageStmt->execute();
    $pageResult = $pageStmt->get_result();

    $pages = [];
    while ($row = $pageResult->fetch_assoc()) {
        $pages[] = $row;
    }

    $manga['pages'] = $pages;

    $pageStmt->close();
    $conn->close();

    echo json_encode(["result" => "success", "data" => $manga]);
    ?>
