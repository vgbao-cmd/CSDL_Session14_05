-- Phần A: Bản vẽ thiết kế kiến trúc
/* --> tham khảo trên mạng 
START
  ↓
Receive Input
(patient_id, doctor_id, appointment_time, dept_id)
  ↓
START TRANSACTION
  ↓
[CHECK 1]
Patient already has a bed?
  ├─ YES → ROLLBACK → "Tu choi: Benh nhan dang luu tru"
  └─ NO
        ↓
[CHECK 2]
Department exists?
  ├─ NO → ROLLBACK → "Tu choi: Khoa khong ton tai"
  └─ YES
        ↓
Call FindAvailableBed()
        ↓
[CHECK 3]
Empty bed found?
  ├─ NO → ROLLBACK → "Tu choi: Khoa hien da het giuong"
  └─ YES
        ↓
Create Appointment
        ↓
Assign Bed
        ↓
COMMIT
        ↓
"Nhap vien thanh cong"
        ↓
END
*/
-- Phần B: Triển khai Code & Kiểm thử
-- 1. Procedure phụ: FindAvailableBed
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
-- 2. Procedure Master: EmergencyAdmission
DELIMITER //

CREATE PROCEDURE EmergencyAdmission(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_appointment_time DATETIME,
    IN p_dept_id INT,
    OUT p_message VARCHAR(255)
)
BEGIN

    DECLARE v_bed_id INT;
    DECLARE v_check_patient INT;
    DECLARE v_check_department INT;

    -- Bắt lỗi hệ thống
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;

        SET p_message = 'Loi he thong: Transaction da rollback';
    END;

    START TRANSACTION;

    -- CHECK 1: Bệnh nhân đã có giường?
    SELECT COUNT(*)
    INTO v_check_patient
    FROM Beds
    WHERE patient_id = p_patient_id;

    IF v_check_patient > 0 THEN

        ROLLBACK;

        SET p_message = 'Tu choi: Benh nhan dang luu tru';

    ELSE

        -- CHECK 2: Khoa có tồn tại?
        SELECT COUNT(*)
        INTO v_check_department
        FROM Departments
        WHERE dept_id = p_dept_id;

        IF v_check_department = 0 THEN

            ROLLBACK;

            SET p_message = 'Tu choi: Khoa khong ton tai';

        ELSE

            -- Gọi procedure phụ tìm giường
            CALL FindAvailableBed(p_dept_id, v_bed_id);

            -- CHECK 3: Có giường trống không?
            IF v_bed_id IS NULL THEN

                ROLLBACK;

                SET p_message = 'Tu choi: Khoa hien da het giuong';

            ELSE

                -- Tạo lịch khám
                INSERT INTO Appointments(
                    appointment_id,
                    patient_id,
                    doctor_id,
                    appointment_date,
                    status
                )
                VALUES(
                    FLOOR(RAND()*100000),
                    p_patient_id,
                    p_doctor_id,
                    p_appointment_time,
                    'Pending'
                );

                -- Gán giường
                UPDATE Beds
                SET patient_id = p_patient_id
                WHERE bed_id = v_bed_id;

                COMMIT;

                SET p_message = 'Nhap vien thanh cong';

            END IF;

        END IF;

    END IF;

END //

DELIMITER ;