/* ==========================================================================
   lab5i_starter.sql
   CIS 4720 Database Management and SQL
   In Class Lab 5i, Loops and Cursors

   WHAT THIS FILE IS
   Lab 5h finished, plus a numbered heading for every step of Lab 5i.

   WHAT IT ALREADY BUILDS
     1. Everything from Labs 5d to 5g
     2. Everything from Lab 5h: class_stats, count_scores, student_standing,
        the checking versions of add_score and record_attendance, Ana Lopez
        as student 7, and calculate_gpa and the gpa column widened to
        DECIMAL(5,2) so a perfect 100.00 fits

   HOW TO RUN IT
   One statement at a time. Put the cursor on it and press Ctrl + E twice.
   Anything that runs from CREATE down to END (a function, a trigger or a
   procedure) is ONE statement, however many semicolons are inside it.
   Select the whole block and run the selection. No DELIMITER lines.

   LABELING AND COMMENTING IS REQUIRED
   Above every statement you write, put a short comment in your own words
   saying what it does. The comments are graded.

   SESSION VARIABLES (the ones that start with @)
   A session variable lasts only as long as your connection. When a step
   has a CALL followed by SELECT @something, select BOTH lines and run them
   together as one selection, so they are sure to use the same connection.
   ========================================================================== */


-- =================================================================
-- SETUP. Run these three first, one at a time, while you are still
-- connected to information_schema.
-- =================================================================

-- every schema on this server. cis_students_db may or may not be listed.
show databases;

-- make yours. IF NOT EXISTS means it is safe to run twice.
create database if not exists cis_students_db;

-- switch into it, so everything below lands in the right place.
use cis_students_db;


-- ==================================================================
-- FROM LAB 5D. students. student_id is a surrogate key the server fills in.
-- ==================================================================
CREATE TABLE students (
    student_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(40) NOT NULL,
    last_name  VARCHAR(40) NOT NULL,
    gpa        FLOAT(4,2)
);
INSERT INTO students VALUES (NULL,'Jenna','Wilson',NULL);
INSERT INTO students VALUES (NULL,'Robert','Reese',NULL);
INSERT INTO students VALUES (NULL,'Maria Elena','Jimenez',NULL);
INSERT INTO students VALUES (NULL,'Inder','Singh',NULL);
INSERT INTO students (first_name,last_name) VALUES ('Rita','Nunez');
INSERT INTO students (first_name,last_name) VALUES ('James','Toor');

-- ==================================================================
-- James was student 6. Deleting him is why the counter says 7.
-- ==================================================================
DELETE FROM students WHERE first_name = 'James' AND last_name = 'Toor';

-- ==================================================================
-- FROM LAB 5D. test_scores, linked to students by a foreign key.
-- ==================================================================
CREATE TABLE test_scores (
    test_score_id INT AUTO_INCREMENT PRIMARY KEY,
    test_name     VARCHAR(20) NOT NULL,
    student_id    INT NOT NULL,
    score         FLOAT,
    FOREIGN KEY (student_id) REFERENCES students(student_id)
);
INSERT INTO test_scores VALUES (NULL,'quiz1',1,90),(NULL,'quiz1',2,85),(NULL,'quiz1',3,95),
 (NULL,'quiz2',1,80),(NULL,'quiz2',2,72),(NULL,'quiz2',3,88),(NULL,'quiz2',4,91),
 (NULL,'quiz3',2,95),(NULL,'quiz3',3,94),(NULL,'quiz3',4,74);

-- ==================================================================
-- FROM LAB 5D. The student_scores view.
-- ==================================================================
CREATE VIEW student_scores AS
SELECT s.student_id,
       CONCAT(s.first_name, ' ', s.last_name) AS student_name,
       t.test_name,
       t.score
FROM students s
LEFT OUTER JOIN test_scores t ON s.student_id = t.student_id;

-- ==================================================================
-- FROM LAB 5D. The calculate_gpa function. Select the whole block from
-- CREATE FUNCTION down to END and run the selection.
-- ==================================================================
CREATE FUNCTION calculate_gpa(p_student_id INT)
RETURNS DECIMAL(4,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_gpa DECIMAL(4,2);

    SELECT ROUND(AVG(score), 2)
    INTO v_gpa
    FROM test_scores
    WHERE student_id = p_student_id
      AND score IS NOT NULL;

    RETURN IFNULL(v_gpa, 0.00);
END;

-- ==================================================================
-- Fill in every gpa using the function.
-- ==================================================================
UPDATE students SET gpa = calculate_gpa(student_id);

-- ==================================================================
-- FROM LAB 5E. attendance, with its surrogate key starting at 500.
-- ==================================================================
CREATE TABLE attendance (
    attendance_id INT AUTO_INCREMENT PRIMARY KEY,
    student_id    INT NOT NULL,
    attended_on   DATE,
    status        VARCHAR(10),
    FOREIGN KEY (student_id) REFERENCES students(student_id)
) AUTO_INCREMENT = 500;
INSERT INTO attendance (student_id, attended_on, status) VALUES (1,'2026-10-05','present');
INSERT INTO attendance (student_id, attended_on, status) VALUES (2,'2026-10-05','absent');
INSERT INTO attendance (student_id, attended_on, status) VALUES (3,'2026-10-06','present');

-- ==================================================================
-- FROM LAB 5E. The BEFORE INSERT trigger. Select the whole block and run the selection.
-- ==================================================================
CREATE TRIGGER trg_attendance_before_insert
BEFORE INSERT ON attendance
FOR EACH ROW
BEGIN
    IF NEW.attended_on IS NULL THEN
        SET NEW.attended_on = CURDATE();
    END IF;
    SET NEW.status = UPPER(NEW.status);
END;

-- ==================================================================
-- FROM LAB 5E. The AFTER DELETE trigger. Select the whole block and run the selection.
-- ==================================================================
CREATE TRIGGER trg_scores_after_delete
AFTER DELETE ON test_scores
FOR EACH ROW
BEGIN
    UPDATE students
    SET gpa = calculate_gpa(OLD.student_id)
    WHERE student_id = OLD.student_id;
END;

-- ==================================================================
-- FROM LAB 5E Step 9. The row the BEFORE trigger filled in. It becomes 503.
-- ==================================================================
INSERT INTO attendance (student_id, status) VALUES (4,'present');

-- ==================================================================
-- FROM LAB 5F Step 6. list_students, highest gpa first.
-- ==================================================================
CREATE PROCEDURE list_students()
BEGIN
    SELECT student_id, first_name, last_name, gpa
    FROM students
    ORDER BY gpa DESC;
END;

-- ==================================================================
-- FROM LAB 5F Step 4. student_report.
-- ==================================================================
CREATE PROCEDURE student_report(IN p_student_id INT)
BEGIN
    SELECT student_name, test_name, score
    FROM student_scores
    WHERE student_id = p_student_id;
END;

-- ==================================================================
-- FROM LAB 5F Step 7. scores_for_test.
-- ==================================================================
CREATE PROCEDURE scores_for_test(IN p_test_name VARCHAR(20))
BEGIN
    SELECT student_name, score
    FROM student_scores
    WHERE test_name = p_test_name
    ORDER BY score DESC;
END;

-- ==================================================================
-- FROM LAB 5G Step 3. add_score. Select the whole block.
-- ==================================================================
CREATE PROCEDURE add_score(IN p_test_name VARCHAR(20),
                           IN p_student_id INT,
                           IN p_score FLOAT)
BEGIN
    INSERT INTO test_scores (test_name, student_id, score)
    VALUES (p_test_name, p_student_id, p_score);

    UPDATE students
    SET gpa = calculate_gpa(p_student_id)
    WHERE student_id = p_student_id;
END;

-- ==================================================================
-- FROM LAB 5G Step 4. Rita's first score and Jenna's quiz4.
-- ==================================================================
CALL add_score('quiz4', 5, 88);
CALL add_score('quiz4', 1, 100);

-- ==================================================================
-- FROM LAB 5G Step 5. record_attendance. Select the whole block.
-- ==================================================================
CREATE PROCEDURE record_attendance(IN p_student_id INT,
                                   IN p_status VARCHAR(10))
BEGIN
    INSERT INTO attendance (student_id, status)
    VALUES (p_student_id, p_status);
END;

-- ==================================================================
-- FROM LAB 5G Step 6. Becomes attendance row 504.
-- ==================================================================
CALL record_attendance(2, 'absent');

-- ==================================================================
-- FROM LAB 5G Step 7. remove_score. Select the whole block.
-- ==================================================================
CREATE PROCEDURE remove_score(IN p_student_id INT,
                              IN p_test_name VARCHAR(20))
BEGIN
    DELETE FROM test_scores
    WHERE student_id = p_student_id
      AND test_name = p_test_name;
END;

-- ==================================================================
-- FROM LAB 5G Step 8. Jenna back to 85.00.
-- ==================================================================
CALL remove_score(1, 'quiz4');

-- ==================================================================
-- FROM LAB 5G Step 9. The minus 20 that got in, and the cleanup.
-- ==================================================================
CALL add_score('quiz5', 4, -20);
CALL remove_score(4, 'quiz5');

-- ==================================================================
-- FROM LAB 5H Step 5. class_stats. Select the whole block.
-- ==================================================================
CREATE PROCEDURE class_stats()
BEGIN
    DECLARE v_students INT DEFAULT 0;
    DECLARE v_scores INT DEFAULT 0;
    DECLARE v_average DECIMAL(5,2);

    SELECT COUNT(*) INTO v_students FROM students;

    SELECT COUNT(*), ROUND(AVG(score), 2)
    INTO v_scores, v_average
    FROM test_scores;

    SELECT v_students AS students, v_scores AS scores, v_average AS class_average;
END;

-- ==================================================================
-- FROM LAB 5H Step 6. count_scores, with an OUT parameter.
-- ==================================================================
CREATE PROCEDURE count_scores(IN p_student_id INT, OUT p_count INT)
BEGIN
    SELECT COUNT(*)
    INTO p_count
    FROM test_scores
    WHERE student_id = p_student_id;
END;

-- ==================================================================
-- FROM LAB 5H Step 7. Ana Lopez becomes student 7.
-- ==================================================================
INSERT INTO students (first_name, last_name) VALUES ('Ana', 'Lopez');

-- ==================================================================
-- FROM LAB 5H Step 7. calculate_gpa rebuilt so it can hold 100.00.
-- ==================================================================
DROP FUNCTION IF EXISTS calculate_gpa;
CREATE FUNCTION calculate_gpa(p_student_id INT)
RETURNS DECIMAL(5,2)
DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_gpa DECIMAL(5,2);

    SELECT ROUND(AVG(score), 2)
    INTO v_gpa
    FROM test_scores
    WHERE student_id = p_student_id
      AND score IS NOT NULL;

    RETURN IFNULL(v_gpa, 0.00);
END;

-- ==================================================================
-- FROM LAB 5H Step 7. The gpa column widened to match.
-- ==================================================================
ALTER TABLE students MODIFY gpa DECIMAL(5,2);

-- ==================================================================
-- FROM LAB 5H Step 7. Ana's 100, which now fits.
-- ==================================================================
INSERT INTO test_scores (test_name, student_id, score) VALUES ('quiz1', 7, 100);
UPDATE students SET gpa = calculate_gpa(7) WHERE student_id = 7;

-- ==================================================================
-- FROM LAB 5H Step 8. student_standing. Select the whole block.
-- ==================================================================
CREATE PROCEDURE student_standing(IN p_student_id INT,
                                  OUT p_standing VARCHAR(20))
BEGIN
    DECLARE v_gpa DECIMAL(5,2);

    SELECT gpa
    INTO v_gpa
    FROM students
    WHERE student_id = p_student_id;

    IF v_gpa IS NULL THEN
        SET p_standing = 'No such student';
    ELSEIF v_gpa >= 90 THEN
        SET p_standing = 'Honors';
    ELSEIF v_gpa >= 85 THEN
        SET p_standing = 'Good standing';
    ELSE
        SET p_standing = 'Needs support';
    END IF;
END;

-- ==================================================================
-- FROM LAB 5H Step 9. add_score rebuilt with a check.
-- ==================================================================
DROP PROCEDURE IF EXISTS add_score;
CREATE PROCEDURE add_score(IN p_test_name VARCHAR(20),
                           IN p_student_id INT,
                           IN p_score FLOAT)
BEGIN
    IF p_score < 0 OR p_score > 100 THEN
        SELECT 'Score must be between 0 and 100' AS message;
    ELSE
        INSERT INTO test_scores (test_name, student_id, score)
        VALUES (p_test_name, p_student_id, p_score);

        UPDATE students
        SET gpa = calculate_gpa(p_student_id)
        WHERE student_id = p_student_id;
    END IF;
END;

-- ==================================================================
-- FROM LAB 5H Step 9. Robert's quiz5.
-- ==================================================================
CALL add_score('quiz5', 2, 91);

-- ==================================================================
-- FROM LAB 5H Step 10. record_attendance rebuilt with a check.
-- ==================================================================
DROP PROCEDURE IF EXISTS record_attendance;
CREATE PROCEDURE record_attendance(IN p_student_id INT,
                                   IN p_status VARCHAR(10))
BEGIN
    DECLARE v_found INT DEFAULT 0;

    SELECT COUNT(*)
    INTO v_found
    FROM students
    WHERE student_id = p_student_id;

    IF v_found = 0 THEN
        SELECT 'No such student' AS message;
    ELSE
        INSERT INTO attendance (student_id, status)
        VALUES (p_student_id, p_status);
    END IF;
END;

-- ==================================================================
-- FROM LAB 5H Step 10. Becomes attendance row 505.
-- ==================================================================
CALL record_attendance(3, 'late');


-- ======================================================================
-- CHECKS. Six students, highest gpa first: 100.00, 92.33, 88.00, 85.75,
-- 85.00, 82.50. attendance should show ids 500 to 505.
-- ======================================================================

CALL list_students();
SELECT * FROM attendance;


-- ######################################################################
-- YOUR LAB 5I WORK STARTS BELOW THIS LINE
--
-- LABELING AND COMMENTING IS REQUIRED. It is worth a full point.
--
-- You write Steps 6 and 9 yourself, plus the table in Step 8. Steps 4, 5
-- and 8 are skeletons with gaps. Steps 3 and 7 are printed in the handout.
-- ######################################################################


-- =================================================================
-- STEP 3. A WHILE loop, count_to
--
-- Copy this one from the handout and call it twice.
-- =================================================================

-- lists the whole numbers from 1 up to a limit
CREATE PROCEDURE count_to(IN p_limit INT)
BEGIN
    -- the starting point, and somewhere to build the answer
    DECLARE v_i INT DEFAULT 1;
    DECLARE v_list VARCHAR(255) DEFAULT '';
    -- checked BEFORE each pass. false at the start means no passes
    WHILE v_i <= p_limit DO
        -- add this number, with a comma in front unless it is the first
        IF v_list = '' THEN
            SET v_list = v_i;
        ELSE
            SET v_list = CONCAT(v_list, ', ', v_i);
        END IF;
        -- the change on every pass. without it the loop never ends
        SET v_i = v_i + 1;
    END WHILE;
    SELECT v_list AS numbers;
END

--five passes, then v_i is 6 and the check fails
call count_to(5);
--1<=0 is false the first time, so the body never runs
call count_to(0);
-- =================================================================
-- STEP 4. A REPEAT loop, count_down
--
-- Copy the skeleton and write the body of the loop.
-- =================================================================

-- lists the whole numbers from a starting point down to 1
CREATE PROCEDURE count_down(IN p_start INT)
BEGIN
    DECLARE v_i INT;
    DECLARE v_list VARCHAR(255) DEFAULT '';
    SET v_i = p_start;
    REPEAT-- the body runs first, the ultil is checked every pass
       if v_list = '' THEN
            SET v_list = v_i;
        ELSE
            SET v_list = CONCAT(v_list, ', ', v_i);
        END IF;
        --counting down, so take 1 away every pass.
        SET v_i = v_i - 1;
    UNTIL v_i < 1
    END REPEAT;
    
    SELECT v_list AS numbers;
END;

--after the pass for 1, v_i is 0 and the until is true.
call count_down(5);
--repeat always runs once before checking, so 0 still gets listed.
call count_down(0);

-- =================================================================
-- STEP 5. A LOOP with LEAVE, count_by
--
-- Copy the skeleton and write the IF that leaves the loop.
-- =================================================================
-- lists the multiples of a step, up to a limit
CREATE PROCEDURE count_by(IN p_limit INT, IN p_step INT)
BEGIN
    DECLARE v_i INT;
    DECLARE v_list VARCHAR(255) DEFAULT '';
    SET v_i = p_step;
    count_loop: LOOP
    --once v_i has gone past the limit, stop before adding it.
        IF v_i > p_limit THEN
            LEAVE count_loop;
        END IF;--add this number with a comma in front unless it is the first.
        IF v_list = '' THEN
            SET v_list = v_i;
        ELSE
            SET v_list = CONCAT(v_list, ', ', v_i);
        END IF;
        SET v_i = v_i + p_step;
    END LOOP count_loop;
    SELECT v_list AS numbers;
END
--multibles of 5 up to 20
call count_by(20, 5);
--multiples of 3 up to 10
call count_by(10,3);
-- =================================================================
-- STEP 6. A loop that does real work, recalc_all_gpas
--
-- Most of this one is yours. The handout walks you through it.
-- =================================================================

create procedure recalc_all_gpas(out p_passes int)
begin
    declare v_id int;
    declare v_last int;

    -- no passes yet
    set p_passes = 0;
    -- the last student_id in the table, so we know when to stop
    select min(student_id), Max(student_id)
    into v_id, v_last
    from students;
while v_id <= v_last do
    -- recalculate the gpa for this student.
    update students
    set gpa = calculate_gpa(v_id)
    where student_id = v_id;
-- count the pass, then move to the next id.
    set p_passes = p_passes + 1;
    set v_id = v_id + 1;
end while;
end;
--break the data on purpose, every gpa to 0
update students set gpa=0;
--all six gpas now show 0.00
call list_students();
--recalculate all six gpas, and return the number of passes.
call recalc_all_gpas(@passes);

--every gpa is back: 100.00, 92.33, 88.00, 85.75, 85.00, 82.50
call list_students();

-- =================================================================
-- STEP 7. Your first cursor, honor_roll
--
-- Copy this one from the handout. It is long, so read the comments.
-- =================================================================

-- lists every student with a gpa of 85 or more, best first
CREATE PROCEDURE honor_roll()
BEGIN
    -- 1. variables first: a flag for when we run out, and room for one row
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_name VARCHAR(85);
    DECLARE v_gpa DECIMAL(5,2);
    DECLARE v_list VARCHAR(500) DEFAULT '';
    -- 2. then the cursor: the SELECT whose rows we will walk through
    DECLARE honor_cursor CURSOR FOR
        SELECT CONCAT(first_name, ' ', last_name), gpa
        FROM students
        WHERE gpa >= 85
        ORDER BY gpa DESC;
    -- 3. then the handler: when a FETCH finds no row, set the flag
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    OPEN honor_cursor;
    read_loop: LOOP
        -- copy the next row into the two variables, in column order
        FETCH honor_cursor INTO v_name, v_gpa;
        -- the handler set the flag, so there was no row. stop
        IF v_done = 1 THEN
            LEAVE read_loop;
        END IF;
        -- the work for this one row
        IF v_list = '' THEN
            SET v_list = CONCAT(v_name, ' ', v_gpa);
        ELSE
            SET v_list = CONCAT(v_list, ', ', v_name, ' ', v_gpa);
        END IF;
    END LOOP read_loop;
    CLOSE honor_cursor;
    SELECT v_list AS honor_roll;
END
--one pass, six students, four on the honor roll
call honor_roll();
-- =================================================================
-- STEP 8. The report_card table and make_report_cards
--
-- Write the CREATE TABLE. Copy the skeleton and fill the gap.
-- =================================================================
create table report_card (
    report_id int auto_increment primary key,
    student_id int,
    student_name varchar(85),
    gpa decimal(5,2),
    standing varchar(20),
    made_on date
);
-- writes a fresh report card for every student
create procedure make_report_cards()
begin
    declare v_done int default 0;
    declare v_id int;
    declare v_name varchar(85);
    declare v_gpa decimal(5,2);
    declare v_standing varchar(20);

    -- every student in id order
    declare student_cursor cursor for
        select student_id, concat(first_name, ' ', last_name), gpa
        from students
        order by student_id;
    declare continue handler for not found set v_done = i;
    truncate table report_card;
    open student_cursor;
    card_loop: loop
    -- next student into the three variables and stop if there is none
    fetch student_cursor into v_id, v_name, v_gpa;
    if v_done = 1 then
        leave card_loop;
    end if;
    -- ask the lab 5h procedure for this students label. a local 
    -- variable can take the out value so no @ variable is needed.COMMENT
    call student_standing(v_id, v_standing);

    -- write one report card row. report_id fills itself in.
    insert into report_card (student_id, student_name, gpa, standing, made_on)
    values (v_id, v_name, v_gpa, v_standing, curdate());
    end loop card_loop;
    close student_cursor;
end;
-- ==================== =============================================
-- STEP 9. Run the reports twice, and list your routines
-- =================================================================

-- build the report cards for the first time
call make_report_cards();
-- six rows, report_id 1 to 6, made_on today
select * from report_card;

-- run it a second time
call make_report_cards();

-- still six rows, and report_id still runs 1 to 6
select * from report_card;
-- with delete from report_card instead of truncate, the table would still be emptied,
-- so there would still be six rows. but delete does not reset
-- the auto_increment counter, so the report_id would run 7 to 12.

-- every routine in cis_students_db: 16 rows, 1 function and 15 procedures.COMMENT
select routine_name, routine_type
from information_schema.routines
where routine_schema = 'cis_students_db'
order by routine_type, routine_name;

-- =================================================================
-- STEP 10 and 11. Push to GitHub and submit the URL
--
-- Nothing to write here. Follow the handout.
-- =================================================================

-- your comment goes here
-- your statements go here
