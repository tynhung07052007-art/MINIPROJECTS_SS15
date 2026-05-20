CREATE DATABASE dtb_ss15;
USE dtb_ss15;

-- Bảng 1
CREATE TABLE teams (
team_id INT  PRIMARY KEY AUTO_INCREMENT ,
team_name VARCHAR(100) NOT NULL,
hq_country VARCHAR(50) NOT NULL,
budget_cap DECIMAL(15,2) NOT NULL, -- ngân sách đội đua 
current_rank INT DEFAULT 0 
);
-- Bảng 2 
CREATE TABLE drivers (
driver_id INT PRIMARY KEY auto_increment , 
full_name VARCHAR(100) NOT NULL , 
driver_number INT NOT NULL UNIQUE , 
nationality VARCHAR(50) NOT NULL ,
annual_salary DECIMAL(10,2) NOT NULL ,
team_id INT ,
FOREIGN KEY (team_id) REFERENCES teams(team_id)
);
-- Bảng 3 
CREATE TABLE constructors_championship (
championship_id INT PRIMARY KEY auto_increment , 
season_year YEAR NOT NULL ,
team_id INT ,
FOREIGN KEY (team_id) REFERENCES teams(team_id) ,
total_points DECIMAL(5,1) DEFAULT 0.0
);
-- BẢNG 4: 
CREATE TABLE races (
race_id INT PRIMARY KEY auto_increment ,
race_name VARCHAR(100) NOT NULL ,
circuit_name VARCHAR(100) NOT NULL,
race_date DATETIME NOT NULL , 
race_status VARCHAR(30) DEFAULT 'Scheduled'
); 
-- bảng 5: race_results
CREATE TABLE race_results (
    result_id INT AUTO_INCREMENT PRIMARY KEY,
    driver_id INT,
    race_id INT NOT NULL,
    grid_position INT NOT NULL,
    finish_position INT,
    points_earned DECIMAL(4,1) DEFAULT 0.0,
    fastest_lap_speed DECIMAL(5,2) DEFAULT 0.0,
    FOREIGN KEY (driver_id) REFERENCES drivers(driver_id),
    FOREIGN KEY (race_id) REFERENCES races(race_id)
);

INSERT INTO teams (team_name, hq_country, budget_cap, current_rank) VALUES
('Red Bull Racing','Austria',350000000,1),
('Mercedes','Germany',340000000,2),
('Ferrari','Italy',330000000,3),
('McLaren','UK',300000000,4),
('Aston Martin','UK',280000000,5);

-- DRIVERS
INSERT INTO drivers (full_name, driver_number, nationality, annual_salary, team_id) VALUES
('Max Verstappen',1,'Dutch',25000000,1),
('Lewis Hamilton',44,'British',30000000,2),
('Charles Leclerc',16,'Monaco',20000000,3),
('Lando Norris',4,'British',15000000,4),
('Fernando Alonso',14,'Spanish',10000000,5);

-- CONSTRUCTORS CHAMPIONSHIP
INSERT INTO constructors_championship (season_year, team_id, total_points) VALUES
(2026,1,250.5),
(2026,2,220.0),
(2026,3,180.0),
(2026,4,150.0),
(2026,5,120.0);

-- RACES
INSERT INTO races (race_name, circuit_name, race_date) VALUES
('Bahrain GP','Bahrain International Circuit','2026-03-10 15:00:00'),
('Monaco GP','Circuit de Monaco','2026-05-20 14:00:00'),
('Silverstone GP','Silverstone Circuit','2026-07-15 13:00:00'),
('Suzuka GP','Suzuka Circuit','2026-09-25 12:00:00'),
('Monza GP','Monza Circuit','2026-10-10 16:00:00');

-- RACE_RESULTS
INSERT INTO race_results (driver_id,race_id,grid_position,finish_position,points_earned,fastest_lap_speed) VALUES
(1,1,1,1,26.0,241.50),
(2,1,2,2,18.0,239.00),
(3,1,3,3,15.0,238.20),
(4,1,4,NULL,0.0,0.00), -- bỏ cuộc
(5,1,5,4,12.0,240.00);

-- Phần 2, câu 2
-- UPDATE: tăng 10% lương cho tay đua British có điểm TB > 15
SET SQL_SAFE_UPDATES = 0;
UPDATE drivers
SET annual_salary = annual_salary * 1.1
WHERE nationality = 'British'
  AND driver_id IN (
      SELECT driver_id
      FROM race_results
      GROUP BY driver_id
      HAVING AVG(points_earned) > 15.0
  );
SET SQL_SAFE_UPDATES = 1;
-- DELETE: xóa kết quả có finish_position > 20
SET SQL_SAFE_UPDATES = 0;
DELETE FROM race_results
WHERE finish_position > 20;
SET SQL_SAFE_UPDATES = 1;
-- Câu 1
SELECT full_name, driver_number, nationality
FROM drivers
WHERE annual_salary > 20000000 OR nationality = 'Dutch';

-- Câu 2
SELECT team_name, hq_country
FROM teams
WHERE current_rank BETWEEN 1 AND 3
  AND (hq_country LIKE 'M%' OR hq_country LIKE 'G%');

-- Câu 3
SELECT race_id, race_name, race_date
FROM races
ORDER BY race_date DESC
LIMIT 2 OFFSET 2;

-- Câu 1
SELECT d.full_name, t.team_name,
       SUM(r.points_earned) AS total_points,
       MAX(r.fastest_lap_speed) AS best_lap_speed
FROM drivers d
JOIN teams t ON d.team_id = t.team_id
JOIN race_results r ON d.driver_id = r.driver_id
GROUP BY d.driver_id;

-- Câu 2
SELECT t.team_name, SUM(r.points_earned) AS team_total_points
FROM teams t
JOIN drivers d ON t.team_id = d.team_id
JOIN race_results r ON d.driver_id = r.driver_id
GROUP BY t.team_id
HAVING SUM(r.points_earned) > 50;

-- Câu 3
SELECT driver_id, full_name, annual_salary
FROM drivers
WHERE annual_salary = (SELECT MAX(annual_salary) FROM drivers);

-- Câu 1: Composite Index
CREATE INDEX idx_driver_perf
ON race_results (finish_position, points_earned);

-- Câu 2: View
CREATE VIEW view_team_financials AS
SELECT t.team_name,
       COUNT(d.driver_id) AS total_drivers,
       SUM(d.annual_salary) AS total_salary
FROM teams t
JOIN drivers d ON t.team_id = d.team_id
WHERE d.annual_salary > 0
GROUP BY t.team_id;

-- Câu 1: thưởng thêm lương nếu points_earned > 25
DELIMITER //
CREATE TRIGGER trg_bonus_salary
AFTER INSERT ON race_results
FOR EACH ROW
BEGIN
    IF NEW.points_earned > 25 THEN
        UPDATE drivers
        SET annual_salary = annual_salary + 50000
        WHERE driver_id = NEW.driver_id ;
    END IF;
END;
DELIMITER ;
-- Câu 2: cập nhật điểm đội khi race_status = 'Finished'
DELIMITER //
CREATE TRIGGER trg_update_team_points
AFTER UPDATE ON races
FOR EACH ROW
BEGIN
    IF NEW.race_status = 'Finished' THEN
        UPDATE constructors_championship cc
        JOIN drivers d ON cc.team_id = d.team_id
        JOIN race_results rr ON rr.driver_id = d.driver_id
        SET cc.total_points = cc.total_points + 10
        WHERE rr.race_id = NEW.race_id
          AND rr.finish_position = 1;
    END IF;
END //
DELIMITER ;

-- Câu 1: proc_evaluate_driver
DELIMITER //
CREATE PROCEDURE proc_evaluate_driver(IN p_driver_id INT)
BEGIN
    DECLARE total_points DECIMAL(10,2);
    SELECT SUM(points_earned) INTO total_points
    FROM race_results
    WHERE driver_id = p_driver_id;

    IF total_points > 100 THEN
        SELECT 'World Champion Class' AS evaluation;
    ELSEIF total_points BETWEEN 50 AND 100 THEN
        SELECT 'Podium Contender' AS evaluation;
    ELSE
        SELECT 'Midfield Driver' AS evaluation;
    END IF;
END //
DELIMITER ;

-- Câu 2: proc_transfer_driver
DELIMITER //
CREATE PROCEDURE proc_transfer_driver(
    IN p_driver_id INT,
    IN p_new_team_id INT
) 
-- Câu 2: proc_transfer_driver
DELIMITER //
CREATE PROCEDURE proc_transfer_driver(
    IN p_driver_id INT,
    IN p_new_team_id INT
)
BEGIN
    DECLARE v_old_team_id INT;
    DECLARE v_total_salary DECIMAL(15,2);
    DECLARE v_budget_cap DECIMAL(15,2);

    -- Bước 1: START TRANSACTION
    START TRANSACTION;

    -- Lấy team_id cũ
    SELECT team_id INTO v_old_team_id
    FROM drivers
    WHERE driver_id = p_driver_id;

    -- Bước 2: Cập nhật team_id mới cho tay đua
    UPDATE drivers
    SET team_id = p_new_team_id
    WHERE driver_id = p_driver_id;

    -- Bước 3: Tạo bảng driver_transfer_history nếu chưa có
    CREATE TABLE IF NOT EXISTS driver_transfer_history (
        transfer_id INT AUTO_INCREMENT PRIMARY KEY,
        driver_id INT NOT NULL,
        old_team_id INT NOT NULL,
        new_team_id INT NOT NULL,
        transfer_date DATETIME NOT NULL,
        FOREIGN KEY (driver_id) REFERENCES drivers(driver_id)
    );

    -- Chèn log chuyển nhượng
    INSERT INTO driver_transfer_history (driver_id, old_team_id, new_team_id, transfer_date)
    VALUES (p_driver_id, v_old_team_id, p_new_team_id, NOW());

    -- Bước 4: Kiểm tra quỹ lương đội mới
    SELECT SUM(annual_salary) INTO v_total_salary
    FROM drivers
    WHERE team_id = p_new_team_id;

    SELECT budget_cap INTO v_budget_cap
    FROM teams
    WHERE team_id = p_new_team_id;

    IF v_total_salary > v_budget_cap THEN
        -- Nếu vượt trần ngân sách thì rollback
        ROLLBACK;
    ELSE
        -- Ngược lại commit
        COMMIT;
    END IF;
END //
DELIMITER ;




