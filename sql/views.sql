CREATE OR REPLACE VIEW vw_student_overview AS
SELECT 
    s.student_id,
    s.student_name,
    s.email,
    s.phone,
    s.date_of_birth,
    s.enrollment_date,
    s.current_year,
    s.status,
    d.department_name,
    d.department_code,
    d.head_of_department
FROM students s
LEFT JOIN departments d ON s.department_id = d.department_id;
COMMENT ON VIEW vw_student_overview IS 'Complete student information with department details';
CREATE OR REPLACE VIEW vw_student_gpa AS
SELECT 
    s.student_id,
    s.student_name,
    s.email,
    d.department_name,
    s.current_year,
    COUNT(e.enrollment_id) as total_courses,
    COUNT(CASE WHEN e.status = 'completed' THEN 1 END) as courses_completed,
    COUNT(CASE WHEN e.status = 'enrolled' THEN 1 END) as courses_in_progress,
    SUM(CASE WHEN e.status = 'completed' THEN c.credits ELSE 0 END) as credits_earned,
    ROUND(AVG(CASE WHEN e.status = 'completed' THEN e.grade_points END)::numeric, 2) as gpa,
    MAX(e.enrollment_date) as last_enrollment
FROM students s
LEFT JOIN departments d ON s.department_id = d.department_id
LEFT JOIN enrollments e ON s.student_id = e.student_id
LEFT JOIN courses c ON e.course_id = c.course_id
GROUP BY s.student_id, s.student_name, s.email, d.department_name, s.current_year;
COMMENT ON VIEW vw_student_gpa IS 'Student GPA and course completion statistics';
CREATE OR REPLACE VIEW vw_course_catalog AS
SELECT 
    c.course_id,
    c.course_code,
    c.course_name,
    c.credits,
    c.semester,
    c.max_enrollment,
    c.description,
    c.prerequisites,
    d.department_name,
    d.department_code,
    COUNT(e.enrollment_id) as current_enrollments,
    c.max_enrollment - COUNT(e.enrollment_id) as available_seats,
    ROUND((COUNT(e.enrollment_id)::numeric / c.max_enrollment) * 100, 2) as enrollment_percentage,
    ROUND(AVG(e.grade_points)::numeric, 2) as avg_grade
FROM courses c
JOIN departments d ON c.department_id = d.department_id
LEFT JOIN enrollments e ON c.course_id = e.course_id
GROUP BY c.course_id, c.course_code, c.course_name, c.credits, c.semester, 
         c.max_enrollment, c.description, c.prerequisites, d.department_name, d.department_code;
COMMENT ON VIEW vw_course_catalog IS 'Complete course catalog with enrollment statistics';
CREATE OR REPLACE VIEW vw_active_enrollments AS
SELECT 
    e.enrollment_id,
    s.student_name,
    s.email,
    s.current_year,
    d.department_name as student_department,
    c.course_code,
    c.course_name,
    c.credits,
    cd.department_name as course_department,
    e.enrollment_date,
    e.grade,
    e.grade_points,
    e.attendance_percentage,
    e.status
FROM enrollments e
JOIN students s ON e.student_id = s.student_id
JOIN courses c ON e.course_id = c.course_id
JOIN departments d ON s.department_id = d.department_id
JOIN departments cd ON c.department_id = cd.department_id
WHERE e.status IN ('enrolled', 'completed');
COMMENT ON VIEW vw_active_enrollments IS 'Active and completed enrollments with full details';
CREATE OR REPLACE VIEW vw_department_stats AS
SELECT 
    d.department_id,
    d.department_name,
    d.department_code,
    d.head_of_department,
    COUNT(DISTINCT s.student_id) as total_students,
    COUNT(DISTINCT c.course_id) as total_courses,
    COUNT(DISTINCT e.enrollment_id) as total_enrollments,
    ROUND(AVG(e.grade_points)::numeric, 2) as avg_department_gpa,
    ROUND(AVG(e.attendance_percentage)::numeric, 2) as avg_attendance,
    COUNT(DISTINCT CASE WHEN s.current_year = 1 THEN s.student_id END) as year_1_students,
    COUNT(DISTINCT CASE WHEN s.current_year = 2 THEN s.student_id END) as year_2_students,
    COUNT(DISTINCT CASE WHEN s.current_year = 3 THEN s.student_id END) as year_3_students,
    COUNT(DISTINCT CASE WHEN s.current_year = 4 THEN s.student_id END) as year_4_students
FROM departments d
LEFT JOIN students s ON d.department_id = s.department_id
LEFT JOIN courses c ON d.department_id = c.department_id
LEFT JOIN enrollments e ON (s.student_id = e.student_id OR c.course_id = e.course_id)
GROUP BY d.department_id, d.department_name, d.department_code, d.head_of_department;
COMMENT ON VIEW vw_department_stats IS 'Comprehensive department-level statistics';
CREATE OR REPLACE VIEW vw_student_transcript AS
SELECT 
    s.student_id,
    s.student_name,
    s.email,
    d.department_name,
    c.course_code,
    c.course_name,
    c.semester,
    c.credits,
    e.enrollment_date,
    e.grade,
    e.grade_points,
    e.status as enrollment_status,
    e.attendance_percentage,
    CASE 
        WHEN e.grade_points >= 3.7 THEN 'Excellent'
        WHEN e.grade_points >= 3.0 THEN 'Good'
        WHEN e.grade_points >= 2.0 THEN 'Satisfactory'
        ELSE 'Needs Improvement'
    END as performance_category
FROM students s
JOIN departments d ON s.department_id = d.department_id
JOIN enrollments e ON s.student_id = e.student_id
JOIN courses c ON e.course_id = c.course_id
ORDER BY s.student_id, c.semester, e.enrollment_date;
COMMENT ON VIEW vw_student_transcript IS 'Complete academic transcript for all students';
CREATE OR REPLACE VIEW vw_deans_list AS
SELECT 
    s.student_id,
    s.student_name,
    s.email,
    d.department_name,
    s.current_year,
    COUNT(e.enrollment_id) as courses_taken,
    ROUND(AVG(e.grade_points)::numeric, 2) as gpa,
    SUM(c.credits) as total_credits
FROM students s
JOIN departments d ON s.department_id = d.department_id
JOIN enrollments e ON s.student_id = e.student_id
JOIN courses c ON e.course_id = c.course_id
WHERE e.status = 'completed'
GROUP BY s.student_id, s.student_name, s.email, d.department_name, s.current_year
HAVING AVG(e.grade_points) >= 3.5
ORDER BY gpa DESC;
COMMENT ON VIEW vw_deans_list IS 'Students with GPA 3.5 or higher (Dean''s List)';
CREATE OR REPLACE VIEW vw_students_at_risk AS
SELECT 
    s.student_id,
    s.student_name,
    s.email,
    d.department_name,
    s.current_year,
    COUNT(e.enrollment_id) as courses_taken,
    ROUND(AVG(e.grade_points)::numeric, 2) as gpa,
    ROUND(AVG(e.attendance_percentage)::numeric, 2) as avg_attendance
FROM students s
JOIN departments d ON s.department_id = d.department_id
JOIN enrollments e ON s.student_id = e.student_id
WHERE e.status = 'completed'
GROUP BY s.student_id, s.student_name, s.email, d.department_name, s.current_year
HAVING AVG(e.grade_points) < 2.0 OR AVG(e.attendance_percentage) < 75.0
ORDER BY gpa ASC NULLS FIRST;
COMMENT ON VIEW vw_students_at_risk IS 'Students with GPA below 2.0 or attendance below 75%';
CREATE OR REPLACE VIEW vw_course_performance AS
SELECT 
    c.course_id,
    c.course_code,
    c.course_name,
    d.department_name,
    COUNT(e.enrollment_id) as total_students,
    ROUND(AVG(e.grade_points)::numeric, 2) as avg_grade,
    ROUND(STDDEV(e.grade_points)::numeric, 2) as grade_std_dev,
    MIN(e.grade) as lowest_grade,
    MAX(e.grade) as highest_grade,
    COUNT(CASE WHEN e.grade IN ('A+', 'A', 'A-') THEN 1 END) as a_grades,
    COUNT(CASE WHEN e.grade IN ('B+', 'B', 'B-') THEN 1 END) as b_grades,
    COUNT(CASE WHEN e.grade IN ('C+', 'C', 'C-') THEN 1 END) as c_grades,
    COUNT(CASE WHEN e.grade IN ('D', 'F') THEN 1 END) as d_f_grades,
    ROUND(AVG(e.attendance_percentage)::numeric, 2) as avg_attendance
FROM courses c
JOIN departments d ON c.department_id = d.department_id
LEFT JOIN enrollments e ON c.course_id = e.course_id AND e.status = 'completed'
GROUP BY c.course_id, c.course_code, c.course_name, d.department_name;
COMMENT ON VIEW vw_course_performance IS 'Grade distribution and performance statistics by course';
CREATE OR REPLACE VIEW vw_enrollment_summary AS
SELECT 
    COUNT(DISTINCT s.student_id) as total_students,
    COUNT(DISTINCT d.department_id) as total_departments,
    COUNT(DISTINCT c.course_id) as total_courses,
    COUNT(e.enrollment_id) as total_enrollments,
    COUNT(CASE WHEN e.status = 'enrolled' THEN 1 END) as active_enrollments,
    COUNT(CASE WHEN e.status = 'completed' THEN 1 END) as completed_enrollments,
    ROUND(AVG(e.grade_points)::numeric, 2) as overall_avg_gpa,
    ROUND(AVG(e.attendance_percentage)::numeric, 2) as overall_avg_attendance
FROM students s
CROSS JOIN departments d
CROSS JOIN courses c
LEFT JOIN enrollments e ON true;
COMMENT ON VIEW vw_enrollment_summary IS 'Overall enrollment statistics for the institution';
CREATE MATERIALIZED VIEW IF NOT EXISTS mv_department_performance AS
SELECT 
    d.department_id,
    d.department_name,
    COUNT(DISTINCT s.student_id) as student_count,
    ROUND(AVG(e.grade_points)::numeric, 2) as avg_gpa,
    COUNT(CASE WHEN e.grade IN ('A+', 'A') THEN 1 END)::numeric / 
        NULLIF(COUNT(e.enrollment_id), 0) * 100 as excellence_rate,
    CURRENT_TIMESTAMP as last_updated
FROM departments d
LEFT JOIN students s ON d.department_id = s.department_id
LEFT JOIN enrollments e ON s.student_id = e.student_id AND e.status = 'completed'
GROUP BY d.department_id, d.department_name;
CREATE UNIQUE INDEX idx_mv_dept_perf_id ON mv_department_performance(department_id);
COMMENT ON MATERIALIZED VIEW mv_department_performance IS 'Department performance metrics (materialized for performance)';
CREATE OR REPLACE FUNCTION refresh_department_performance()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY mv_department_performance;
END;
$$ LANGUAGE plpgsql;