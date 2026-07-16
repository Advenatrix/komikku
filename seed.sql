-- Komikku Database Seed
-- Database: flutter_160421146

CREATE DATABASE IF NOT EXISTS flutter_160421146;
USE flutter_160421146;

-- Users table
CREATE TABLE IF NOT EXISTS master_user (
    user_id VARCHAR(50) PRIMARY KEY,
    user_password VARCHAR(255) NOT NULL,
    user_name VARCHAR(100) NOT NULL
);

-- Categories table
CREATE TABLE IF NOT EXISTS categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL
);

-- Sample users
INSERT INTO master_user (user_id, user_password, user_name) VALUES
('admin', 'admin123', 'Administrator'),
('user1', 'pass123', 'John Doe'),
('user2', 'pass123', 'Jane Smith');

-- Sample categories
INSERT INTO categories (category_name) VALUES
('Action'),
('Adventure'),
('Comedy'),
('Drama'),
('Fantasy'),
('Horror'),
('Mystery'),
('Romance'),
('Sci-Fi'),
('Slice of Life'),
('Supernatural'),
('Thriller');

CREATE TABLE IF NOT EXISTS manga (
    manga_id INT AUTO_INCREMENT PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    author VARCHAR(100),
    status VARCHAR(50) DEFAULT 'Ongoing',
    cover_url TEXT,
    description TEXT,
    created_by VARCHAR(50),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Manga-Category relationship (many-to-many)
CREATE TABLE IF NOT EXISTS manga_categories (
    manga_id INT,
    category_id INT,
    PRIMARY KEY (manga_id, category_id),
    FOREIGN KEY (manga_id) REFERENCES manga(manga_id) ON DELETE CASCADE,
    FOREIGN KEY (category_id) REFERENCES categories(category_id) ON DELETE CASCADE
);

-- Sample manga
INSERT INTO manga (title, author, status, description) VALUES
('One Piece', 'Eiichiro Oda', 'Ongoing', 'A young pirate sets sail to find the legendary One Piece and become King of the Pirates.'),
('Naruto', 'Masashi Kishimoto', 'Completed', 'A young ninja seeks recognition and dreams of becoming the Hokage.'),
('Attack on Titan', 'Hajime Isayama', 'Completed', 'Humanity fights for survival against giant humanoid Titans.'),
('Solo Leveling', 'Chugong', 'Completed', 'The weakest hunter discovers a secret system that allows him to level up infinitely.'),
('Jujutsu Kaisen', 'Gege Akutami', 'Ongoing', 'A boy swallows a cursed talisman and joins a school of Jujutsu Sorcerers.'),
('Demon Slayer', 'Koyoharu Gotouge', 'Completed', 'A boy becomes a demon slayer to save his sister and avenge his family.');

-- Assign categories to manga
INSERT INTO manga_categories (manga_id, category_id) VALUES
(1, 1), (1, 2), (1, 3),  -- One Piece: Action, Adventure, Comedy
(2, 1), (2, 2),  -- Naruto: Action, Adventure
(3, 1), (3, 12),  -- Attack on Titan: Action, Thriller
(4, 1), (4, 5),  -- Solo Leveling: Action, Fantasy
(5, 1), (5, 11), (5, 12),  -- Jujutsu Kaisen: Action, Supernatural, Thriller
(6, 1), (6, 11);  -- Demon Slayer: Action, Supernatural

-- Ratings table
CREATE TABLE IF NOT EXISTS ratings (
    rating_id INT AUTO_INCREMENT PRIMARY KEY,
    manga_id INT NOT NULL,
    user_id VARCHAR(50) NOT NULL,
    rating INT NOT NULL CHECK (rating >= 1 AND rating <= 5),
    FOREIGN KEY (manga_id) REFERENCES manga(manga_id) ON DELETE CASCADE,
    UNIQUE KEY unique_user_manga (manga_id, user_id)
);

-- Sample ratings
INSERT INTO ratings (manga_id, user_id, rating) VALUES
(1, 'admin', 5), (1, 'user1', 4), (1, 'user2', 5),
(2, 'admin', 4), (2, 'user1', 4), (2, 'user2', 3),
(3, 'admin', 5), (3, 'user1', 5), (3, 'user2', 4),
(4, 'admin', 5), (4, 'user1', 5),
(5, 'admin', 4), (5, 'user2', 4),
(6, 'admin', 5), (6, 'user1', 4), (6, 'user2', 5);