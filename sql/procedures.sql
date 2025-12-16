CREATE OR REPLACE FUNCTION sp_register_student_for_course(
    p_student_id INTEGER,
    p_course_id INTEGER
)
RETURNS TABLE(
    success BOOLEAN,
    message TEXT,
    enrollment_id INTEGER
) AS $$
DECLARE
    v_enrollment_id INTEGER;
    v_current_enrollments INTEGER;
    v_max_enrollment INTEGER;
    v_student_exists BOOLEAN;
    v_course_exists BOOLEAN;
    v_already_enrolled BOOLEAN;
BEGIN
    SELECT EXISTS(SELECT 1 FROM students WHERE student_id = p_student_id) INTO v_student_exists;
    IF NOT v_student_exists THEN
        RETURN QUERY SELECT FALSE, 'Student does not exist', NULL::INTEGER;
        RETURN;
    END IF;
    SELECT EXISTS(SELECT 1 FROM courses WHERE course_id = p_course_id) INTO v_course_exists;
    IF NOT v_course_exists THEN
        RETURN QUERY SELECT FALSE, 'Course does not exist', NULL::INTEGER;
        RETURN;
    END IF;
    SELECT EXISTS(
        SELECT 1 FROM enrollments 
        WHERE student_id = p_student_id AND course_id = p_course_id
    ) INTO v_already_enrolled;
    IF v_already_enrolled THEN
        RETURN QUERY SELECT FALSE, 'Student is already enrolled in this course', NULL::INTEGER;
        RETURN;
    END IF;
    SELECT 
        COUNT(*), c.max_enrollment 
    INTO v_current_enrollments, v_max_enrollment
    FROM enrollments e
    JOIN courses c ON e.course_id = c.course_id
    WHERE e.course_id = p_course_id
    GROUP BY c.max_enrollment;
    IF v_current_enrollments >= v_max_enrollment THEN
        RETURN QUERY SELECT FALSE, 'Course is at maximum capacity', NULL::INTEGER;
        RETURN;
    END IF;
    INSERT INTO enrollments (student_id, course_id, status, enrollment_date)
    VALUES (p_student_id, p_course_id, 'enrolled', CURRENT_DATE)
    RETURNING enrollments.enrollment_id INTO v_enrollment_id;
    RETURN QUERY SELECT TRUE, 'Successfully enrolled in course', v_enrollment_id;
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_update_student_grade(
    p_enrollment_id INTEGER,
    p_grade VARCHAR(5),
    p_attendance_percentage DECIMAL(5,2) DEFAULT NULL
)
RETURNS TABLE(
    success BOOLEAN,
    message TEXT
) AS $$
DECLARE
    v_grade_points DECIMAL(3,2);
    v_enrollment_exists BOOLEAN;
BEGIN
    SELECT EXISTS(SELECT 1 FROM enrollments WHERE enrollment_id = p_enrollment_id) 
    INTO v_enrollment_exists;
    IF NOT v_enrollment_exists THEN
        RETURN QUERY SELECT FALSE, 'Enrollment not found';
        RETURN;
    END IF;
    v_grade_points := CASE p_grade
        WHEN 'A+' THEN 4.00
        WHEN 'A'  THEN 4.00
        WHEN 'A-' THEN 3.70
        WHEN 'B+' THEN 3.30
        WHEN 'B'  THEN 3.00
        WHEN 'B-' THEN 2.70
        WHEN 'C+' THEN 2.30
        WHEN 'C'  THEN 2.00
        WHEN 'C-' THEN 1.70
        WHEN 'D'  THEN 1.00
        WHEN 'F'  THEN 0.00
        ELSE NULL
    END;
    IF v_grade_points IS NULL THEN
        RETURN QUERY SELECT FALSE, 'Invalid grade format';
        RETURN;
    END IF;
    UPDATE enrollments
    SET 
        grade = p_grade,
        grade_points = v_grade_points,
        attendance_percentage = COALESCE(p_attendance_percentage, attendance_percentage),
        status = 'completed',
        updated_at = CURRENT_TIMESTAMP
    WHERE enrollment_id = p_enrollment_id;
    RETURN QUERY SELECT TRUE, 'Grade updated successfully';
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_calculate_student_gpa(
    p_student_id INTEGER
)
RETURNS TABLE(
    student_id INTEGER,
    student_name VARCHAR(100),
    total_courses INTEGER,
    completed_courses INTEGER,
    total_credits INTEGER,
    gpa DECIMAL(3,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        s.student_id,
        s.student_name,
        COUNT(e.enrollment_id)::INTEGER as total_courses,
        COUNT(CASE WHEN e.status = 'completed' THEN 1 END)::INTEGER as completed_courses,
        SUM(CASE WHEN e.status = 'completed' THEN c.credits ELSE 0 END)::INTEGER as total_credits,
        ROUND(AVG(CASE WHEN e.status = 'completed' THEN e.grade_points END)::numeric, 2) as gpa
    FROM students s
    LEFT JOIN enrollments e ON s.student_id = e.student_id
    LEFT JOIN courses c ON e.course_id = c.course_id
    WHERE s.student_id = p_student_id
    GROUP BY s.student_id, s.student_name;
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_get_course_report(
    p_course_id INTEGER
)
RETURNS TABLE(
    course_name VARCHAR(200),
    course_code VARCHAR(20),
    department VARCHAR(100),
    total_enrolled INTEGER,
    completed INTEGER,
    in_progress INTEGER,
    avg_grade DECIMAL(3,2),
    avg_attendance DECIMAL(5,2),
    a_grade_count INTEGER,
    b_grade_count INTEGER,
    c_grade_count INTEGER,
    d_f_grade_count INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        c.course_name,
        c.course_code,
        d.department_name,
        COUNT(e.enrollment_id)::INTEGER as total_enrolled,
        COUNT(CASE WHEN e.status = 'completed' THEN 1 END)::INTEGER as completed,
        COUNT(CASE WHEN e.status = 'enrolled' THEN 1 END)::INTEGER as in_progress,
        ROUND(AVG(e.grade_points)::numeric, 2) as avg_grade,
        ROUND(AVG(e.attendance_percentage)::numeric, 2) as avg_attendance,
        COUNT(CASE WHEN e.grade IN ('A+', 'A', 'A-') THEN 1 END)::INTEGER as a_grade_count,
        COUNT(CASE WHEN e.grade IN ('B+', 'B', 'B-') THEN 1 END)::INTEGER as b_grade_count,
        COUNT(CASE WHEN e.grade IN ('C+', 'C', 'C-') THEN 1 END)::INTEGER as c_grade_count,
        COUNT(CASE WHEN e.grade IN ('D', 'F') THEN 1 END)::INTEGER as d_f_grade_count
    FROM courses c
    JOIN departments d ON c.department_id = d.department_id
    LEFT JOIN enrollments e ON c.course_id = e.course_id
    WHERE c.course_id = p_course_id
    GROUP BY c.course_name, c.course_code, d.department_name;
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_drop_course(
    p_student_id INTEGER,
    p_course_id INTEGER
)
RETURNS TABLE(
    success BOOLEAN,
    message TEXT
) AS $$
DECLARE
    v_enrollment_id INTEGER;
    v_enrollment_status VARCHAR(20);
BEGIN
    SELECT enrollment_id, status 
    INTO v_enrollment_id, v_enrollment_status
    FROM enrollments
    WHERE student_id = p_student_id AND course_id = p_course_id;
    IF v_enrollment_id IS NULL THEN
        RETURN QUERY SELECT FALSE, 'Enrollment not found';
        RETURN;
    END IF;
    IF v_enrollment_status = 'completed' THEN
        RETURN QUERY SELECT FALSE, 'Cannot drop completed course';
        RETURN;
    END IF;
    UPDATE enrollments
    SET 
        status = 'dropped',
        updated_at = CURRENT_TIMESTAMP
    WHERE enrollment_id = v_enrollment_id;
    RETURN QUERY SELECT TRUE, 'Course dropped successfully';
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_generate_transcript(
    p_student_id INTEGER
)
RETURNS TABLE(
    student_name VARCHAR(100),
    email VARCHAR(255),
    department VARCHAR(100),
    current_year INTEGER,
    course_code VARCHAR(20),
    course_name VARCHAR(200),
    credits INTEGER,
    grade VARCHAR(5),
    grade_points DECIMAL(3,2),
    semester INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        s.student_name,
        s.email,
        d.department_name,
        s.current_year,
        c.course_code,
        c.course_name,
        c.credits,
        e.grade,
        e.grade_points,
        c.semester
    FROM students s
    JOIN departments d ON s.department_id = d.department_id
    JOIN enrollments e ON s.student_id = e.student_id
    JOIN courses c ON e.course_id = c.course_id
    WHERE s.student_id = p_student_id AND e.status = 'completed'
    ORDER BY c.semester, c.course_code;
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_find_students(
    p_department_id INTEGER DEFAULT NULL,
    p_current_year INTEGER DEFAULT NULL,
    p_min_gpa DECIMAL(3,2) DEFAULT NULL,
    p_status VARCHAR(20) DEFAULT NULL
)
RETURNS TABLE(
    student_id INTEGER,
    student_name VARCHAR(100),
    email VARCHAR(255),
    department_name VARCHAR(100),
    current_year INTEGER,
    status VARCHAR(20),
    gpa DECIMAL(3,2)
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        s.student_id,
        s.student_name,
        s.email,
        d.department_name,
        s.current_year,
        s.status,
        ROUND(AVG(e.grade_points)::numeric, 2) as gpa
    FROM students s
    JOIN departments d ON s.department_id = d.department_id
    LEFT JOIN enrollments e ON s.student_id = e.student_id AND e.status = 'completed'
    WHERE 
        (p_department_id IS NULL OR s.department_id = p_department_id)
        AND (p_current_year IS NULL OR s.current_year = p_current_year)
        AND (p_status IS NULL OR s.status = p_status)
    GROUP BY s.student_id, s.student_name, s.email, d.department_name, s.current_year, s.status
    HAVING (p_min_gpa IS NULL OR AVG(e.grade_points) >= p_min_gpa)
    ORDER BY s.student_name;
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_batch_update_grades(
    p_course_id INTEGER,
    p_grades JSONB
)
RETURNS TABLE(
    success BOOLEAN,
    processed INTEGER,
    message TEXT
) AS $$
DECLARE
    v_count INTEGER := 0;
    v_record RECORD;
BEGIN
    FOR v_record IN SELECT * FROM jsonb_array_elements(p_grades) AS grade_data
    LOOP
        UPDATE enrollments
        SET 
            grade = (v_record.grade_data->>'grade')::VARCHAR,
            grade_points = CASE (v_record.grade_data->>'grade')::VARCHAR
                WHEN 'A+' THEN 4.00 WHEN 'A' THEN 4.00 WHEN 'A-' THEN 3.70
                WHEN 'B+' THEN 3.30 WHEN 'B' THEN 3.00 WHEN 'B-' THEN 2.70
                WHEN 'C+' THEN 2.30 WHEN 'C' THEN 2.00 WHEN 'C-' THEN 1.70
                WHEN 'D' THEN 1.00 WHEN 'F' THEN 0.00
                ELSE NULL
            END,
            status = 'completed',
            updated_at = CURRENT_TIMESTAMP
        WHERE 
            student_id = (v_record.grade_data->>'student_id')::INTEGER
            AND course_id = p_course_id;
        v_count := v_count + 1;
    END LOOP;
    RETURN QUERY SELECT TRUE, v_count, format('Updated %s grades successfully', v_count);
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_get_department_rankings(
    p_department_id INTEGER
)
RETURNS TABLE(
    rank BIGINT,
    student_name VARCHAR(100),
    email VARCHAR(255),
    current_year INTEGER,
    gpa DECIMAL(3,2),
    total_credits INTEGER
) AS $$
BEGIN
    RETURN QUERY
    SELECT 
        ROW_NUMBER() OVER (ORDER BY AVG(e.grade_points) DESC) as rank,
        s.student_name,
        s.email,
        s.current_year,
        ROUND(AVG(e.grade_points)::numeric, 2) as gpa,
        SUM(c.credits)::INTEGER as total_credits
    FROM students s
    JOIN enrollments e ON s.student_id = e.student_id
    JOIN courses c ON e.course_id = c.course_id
    WHERE s.department_id = p_department_id AND e.status = 'completed'
    GROUP BY s.student_id, s.student_name, s.email, s.current_year
    HAVING COUNT(e.enrollment_id) >= 3
    ORDER BY gpa DESC;
END;
$$ LANGUAGE plpgsql;
CREATE OR REPLACE FUNCTION sp_archive_old_students(
    p_years_ago INTEGER DEFAULT 5
)
RETURNS TABLE(
    success BOOLEAN,
    archived_count INTEGER,
    message TEXT
) AS $$
DECLARE
    v_count INTEGER;
BEGIN
    WITH archived AS (
        UPDATE students
        SET status = 'graduated'
        WHERE 
            status = 'active'
            AND student_id IN (
                SELECT DISTINCT s.student_id
                FROM students s
                WHERE s.enrollment_date < CURRENT_DATE - (p_years_ago || ' years')::INTERVAL
            )
        RETURNING student_id
    )
    SELECT COUNT(*) INTO v_count FROM archived;
    RETURN QUERY SELECT TRUE, v_count, format('Archived %s students', v_count);
END;
$$ LANGUAGE plpgsql;