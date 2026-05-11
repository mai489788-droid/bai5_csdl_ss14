USE RikkeiClinicDB_SS14;

-- Phần A: Bản vẽ thiết kế kiến trúc
-- Thiết kế Giao tiếp
/* Dùng out parameter để nhận mã giường từ Procedure phụ
- Trong đó :  p_dept_id => IN
		    v_bed_id => OUT
*/
-- Phần B: Triển khai Code & Kiểm thử
-- Source code
DROP PROCEDURE IF EXISTS FindAvailableBed;

DELIMITER //

CREATE PROCEDURE FindAvailableBed(
    IN p_dept_id INT,
    OUT p_bed_id INT
)

BEGIN

    SELECT bed_id
    INTO p_bed_id
    FROM Beds
    WHERE dept_id = p_dept_id
    AND patient_id IS NULL
    LIMIT 1;

END //

DELIMITER ;

DROP PROCEDURE IF EXISTS AdmitPatient;

DELIMITER //

CREATE PROCEDURE AdmitPatient(
    IN p_appointment_id INT,
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_date DATETIME,
    IN p_dept_id INT,
    OUT message VARCHAR(255)
)

BEGIN

    DECLARE v_bed_id INT;
    DECLARE v_count INT;

    START TRANSACTION;

    SELECT COUNT(*)
    INTO v_count
    FROM Beds
    WHERE patient_id = p_patient_id;

    IF v_count > 0 THEN
        ROLLBACK;
			SET message = 'Từ chối: Bệnh nhân đang lưu trú';
    ELSE
        SELECT COUNT(*)
        INTO v_count
        FROM Departments
        WHERE dept_id = p_dept_id;

        IF v_count = 0 THEN
            ROLLBACK;
				SET message = 'Từ chối: Khoa không tồn tại';
        ELSE
            CALL FindAvailableBed(p_dept_id, v_bed_id);

            IF v_bed_id IS NULL THEN
                ROLLBACK;
					SET message = 'Từ chối: Khoa hiện đã hết giường';
            ELSE
                INSERT INTO Appointments(appointment_id,patient_id,doctor_id,appointment_date,status)
                VALUES(p_appointment_id,p_patient_id,p_doctor_id,p_appointment_date,'Pending');

                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = v_bed_id;
                COMMIT;
                
					SET message = 'Nhập viện thành công';
            END IF;
        END IF;
    END IF;

END //

DELIMITER ;

-- Kiểm thử
-- (1) Nhập viện thành công
CALL AdmitPatient(200,3,101,'2026-06-20 08:00:00',2,@message);

-- (2) Bẫy hết giường trống
CALL AdmitPatient(201,3,101,'2026-06-20 09:00:00',3,@message);

-- (3) Bẫy bệnh nhân đang nội trú
CALL AdmitPatient(202,1,101,'2026-06-20 10:00:00',2,@message);

-- (4) Chuyển vào Khoa không tồn tại
CALL AdmitPatient(203,3,101,'2026-06-20 11:00:00',99,@message);
