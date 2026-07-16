<?php
header("Access-Control-Allow-Origin: *");
header("Access-Control-Allow-Headers: Content-Type");

$conn = new mysqli("localhost", "flutter_160421146", "ubaya", "flutter_160421146");
if ($conn->connect_error) {
    echo json_encode(["result" => "error", "message" => "unable to connect"]);
    exit;
}

extract($_POST);

function saveBase64Image($base64Image, $mangaId) {
    $response = [
        "result" => "error",
        "message" => ""
    ];

    $imageData = base64_decode($base64Image);
    if ($imageData === false) {
        $response["message"] = "Failed to decode Base64 image.";
        return $response;
    }

    $directory = "images/" . intval($mangaId);
    if (!is_dir($directory)) {
        if (!mkdir($directory, 0777, true)) {
            $response["message"] = "Failed to create directory.";
            return $response;
        }
    }

    $timestamp = time();
    $filename = $timestamp . ".png";
    $filePath = $directory . "/" . $filename;

    if (file_put_contents($filePath, $imageData) === false) {
        $response["message"] = "Failed to save the file.";
        return $response;
    }

    $response["result"] = "success";
    $response["message"] = "File successfully uploaded.";
    $response["file_path"] = $filePath;
    return $response;
}

$response = saveBase64Image($image, $manga_id);

if ($response["result"] === "success") {
    $fileUrl = "https://ubaya.cloud/flutter/160421146/" . $response["file_path"];

    if ($type === 'cover') {
        $stmt = $conn->prepare("UPDATE manga SET cover_url = ? WHERE manga_id = ?");
        $stmt->bind_param("si", $fileUrl, $manga_id);
        $stmt->execute();
        $stmt->close();
    } elseif ($type === 'page') {
        $stmt = $conn->prepare("INSERT INTO manga_pages (manga_id, page_number, image_url) VALUES (?, ?, ?)");
        $stmt->bind_param("iis", $manga_id, $page_number, $fileUrl);
        $stmt->execute();
        $stmt->close();
    }

    $response["url"] = $fileUrl;
}

$conn->close();
echo json_encode($response);
?>
