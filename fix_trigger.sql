DROP TRIGGER IF EXISTS trg_update_user_level;

DELIMITER //
CREATE TRIGGER trg_update_user_level 
BEFORE UPDATE ON users 
FOR EACH ROW 
BEGIN
    IF NEW.points != OLD.points THEN
        IF NEW.points >= 1000 THEN
            SET NEW.level = 'Platinum';
        ELSEIF NEW.points >= 500 THEN
            SET NEW.level = 'Gold';
        ELSEIF NEW.points >= 100 THEN
            SET NEW.level = 'Silver';
        ELSE
            SET NEW.level = 'Bronze';
        END IF;
    END IF;
END//
DELIMITER ;
