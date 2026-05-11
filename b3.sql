DELIMITER $$
CREATE PROCEDURE IssueMedicine(
    IN p_patient_id INT, 
    IN p_medicine_id INT, 
    IN p_quantity INT,
    OUT p_status_message VARCHAR(255)
)
BEGIN
    DECLARE v_stock INT;
    DECLARE v_price DECIMAL(18,2);
    -- 1. Lấy thông tin tồn kho và đơn giá thuốc hiện tại
    SELECT stock, price INTO v_stock, v_price 
    FROM Medicines 
    WHERE medicine_id = p_medicine_id;
    -- 2. Tồn kho có đủ không?
    IF v_stock < p_quantity THEN
        SET p_status_message = 'Số lượng tồn kho không đủ';
    ELSE
        START TRANSACTION;
            -- Thao tác 1: Trừ kho thuốc
            UPDATE Medicines 
            SET stock = stock - p_quantity 
            WHERE medicine_id = p_medicine_id;
            -- Thao tác 2: Cộng dồn công nợ cho bệnh nhân
            UPDATE Patient_Invoices 
            SET total_due = total_due + (p_quantity * v_price)
            WHERE patient_id = p_patient_id;
            -- 3. Kiểm tra tính toàn vẹn
            IF ROW_COUNT() > 0 THEN
                COMMIT;
                SET p_status_message = 'Đã cấp phát thành công';
            ELSE
                ROLLBACK;
                SET p_status_message = 'Hệ thống không thể cập nhật dữ liệu';
            END IF;
    END IF;
END $$
DELIMITER ;
-- test
-- hợp lệ
SET @message = '';
CALL IssueMedicine(1, 1, 2, @message);
SELECT @message AS 'Trạng thái';

SELECT * FROM Medicines WHERE medicine_id = 1;
SELECT * FROM Patient_Invoices WHERE patient_id = 1;

-- lỗi: chặn lỗi khi vượt tồn kho
SET @message = '';
-- cấp vượt quá tồn kho
CALL IssueMedicine(1, 2, 10, @message);
SELECT @message AS 'Trạng thái';

SELECT * FROM Medicines WHERE medicine_id = 2;
SELECT * FROM Patient_Invoices WHERE patient_id = 1;