-- Komikku: New tables for pages, comments, ratings submission
-- Run this ONCE to create the required tables

USE flutter_160421146;

-- Track uploaded page images per manga
CREATE TABLE IF NOT EXISTS manga_pages (
    page_id INT AUTO_INCREMENT PRIMARY KEY,
    manga_id INT NOT NULL,
    page_number INT NOT NULL,
    image_url TEXT NOT NULL,
    uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (manga_id) REFERENCES manga(manga_id) ON DELETE CASCADE
);

-- Comments with reply support
CREATE TABLE IF NOT EXISTS comments (
    comment_id INT AUTO_INCREMENT PRIMARY KEY,
    manga_id INT NOT NULL,
    user_id VARCHAR(50) NOT NULL,
    comment_text TEXT NOT NULL,
    parent_comment_id INT DEFAULT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (manga_id) REFERENCES manga(manga_id) ON DELETE CASCADE,
    FOREIGN KEY (parent_comment_id) REFERENCES comments(comment_id) ON DELETE CASCADE
);
