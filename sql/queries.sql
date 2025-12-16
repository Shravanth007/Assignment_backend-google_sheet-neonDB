SELECT 
    d.department_name,
    d.department_code,
    COUNT(s.student_id) as total_students
FROM departments d
LEFT JOIN students s ON d.department_id = s.department_id
GROUP BY d.department_id, d.department_name, d.department_code
ORDER BY total_students DESC;
SELECT 
    c.course_name,
    c.course_code,
    COUNT(e.enrollment_id) as total_enrollments,
    ROUND(AVG(e.grade_points)::numeric, 2) as avg_grade_points,
    MIN(e.grade) as lowest_grade,
    MAX(e.grade) as highest_grade
FROM courses c
LEFT JOIN enrollments e ON c.course_id = e.course_id
WHERE e.status = 'completed'
GROUP BY c.course_id, c.course_name, c.course_code
HAVING COUNT(e.enrollment_id) > 0
ORDER BY avg_grade_points DESC;
SELECT 
    current_year,
    COUNT(*) as student_count,
    ROUND((COUNT(*)::numeric / SUM(COUNT(*)) OVER()) * 100, 2) as percentage
FROM students
WHERE current_year IS NOT NULL
GROUP BY current_year
ORDER BY current_year;
SELECT 
    c.course_name,
    c.department_id,
    d.department_name,
    COUNT(e.enrollment_id) as enrollment_count,
    c.max_enrollment,
    ROUND((COUNT(e.enrollment_id)::numeric / c.max_enrollment) * 100, 2) as capacity_percentage
FROM courses c
JOIN departments d ON c.department_id = d.department_id
LEFT JOIN enrollments e ON c.course_id = e.course_id
GROUP BY c.course_id, c.course_name, c.department_id, d.department_name, c.max_enrollment
ORDER BY enrollment_count DESC;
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
    e.status as enrollment_status,
    e.enrollment_date
FROM students s
JOIN departments d ON s.department_id = d.department_id
JOIN enrollments e ON s.student_id = e.student_id
JOIN courses c ON e.course_id = c.course_id
ORDER BY s.student_name, e.enrollment_date;
SELECT 
    s.student_id,
    s.student_name,
    s.email,
    d.department_name,
    s.current_year,
    COUNT(e.enrollment_id) as courses_completed,
    ROUND(AVG(e.grade_points)::numeric, 2) as gpa,
    SUM(c.credits) as total_credits
FROM students s
JOIN departments d ON s.department_id = d.department_id
LEFT JOIN enrollments e ON s.student_id = e.student_id AND e.status = 'completed'
LEFT JOIN courses c ON e.course_id = c.course_id
GROUP BY s.student_id, s.student_name, s.email, d.department_name, s.current_year
ORDER BY gpa DESC NULLS LAST;
SELECT 
    d.department_name,
    COUNT(DISTINCT s.student_id) as total_students,
    COUNT(DISTINCT e.course_id) as courses_offered,
    COUNT(e.enrollment_id) as total_enrollments,
    ROUND(AVG(e.grade_points)::numeric, 2) as dept_avg_gpa,
    ROUND(AVG(e.attendance_percentage)::numeric, 2) as avg_attendance
FROM departments d
LEFT JOIN students s ON d.department_id = s.department_id
LEFT JOIN enrollments e ON s.student_id = e.student_id AND e.status = 'completed'
GROUP BY d.department_id, d.department_name
ORDER BY dept_avg_gpa DESC NULLS LAST;
SELECT 
    c1.course_name as course,
    c1.course_code,
    c1.prerequisites,
    COUNT(e.enrollment_id) as current_enrollments,
    AVG(e.grade_points) as avg_performance
FROM courses c1
LEFT JOIN enrollments e ON c1.course_id = e.course_id
GROUP BY c1.course_id, c1.course_name, c1.course_code, c1.prerequisites
ORDER BY c1.semester, c1.course_name;
SELECT 
    s.student_name,
    s.email,
    d.department_name,
    s.current_year,
    COUNT(e.enrollment_id) as courses_taken,
    ROUND(AVG(e.grade_points)::numeric, 2) as gpa
FROM students s
JOIN departments d ON s.department_id = d.department_id
JOIN enrollments e ON s.student_id = e.student_id
WHERE e.status = 'completed'
GROUP BY s.student_id, s.student_name, s.email, d.department_name, s.current_year
HAVING AVG(e.grade_points) >= 3.5 AND COUNT(e.enrollment_id) >= 3
ORDER BY gpa DESC, s.student_name;
SELECT 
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
HAVING AVG(e.grade_points) < 2.0
ORDER BY gpa ASC;
SELECT 
    c.course_name,
    e.grade,
    COUNT(*) as count,
    ROUND((COUNT(*)::numeric / SUM(COUNT(*)) OVER(PARTITION BY c.course_id)) * 100, 2) as percentage
FROM courses c
JOIN enrollments e ON c.course_id = e.course_id
WHERE e.grade IS NOT NULL
GROUP BY c.course_id, c.course_name, e.grade
ORDER BY c.course_name, e.grade;
SELECT 
    c.semester,
    c.department_id,
    d.department_name,
    COUNT(DISTINCT c.course_id) as courses_offered,
    COUNT(e.enrollment_id) as total_enrollments,
    ROUND(AVG(e.grade_points)::numeric, 2) as avg_gpa
FROM courses c
JOIN departments d ON c.department_id = d.department_id
LEFT JOIN enrollments e ON c.course_id = e.course_id
GROUP BY c.semester, c.department_id, d.department_name
ORDER BY c.semester, d.department_name;
SELECT 
    student_id,
    course_id,
    COUNT(*) as enrollment_count
FROM enrollments
GROUP BY student_id, course_id
HAVING COUNT(*) > 1;
SELECT 
    s.student_id,
    s.student_name,
    s.email,
    CASE 
        WHEN s.department_id IS NULL THEN 'Missing Department'
        WHEN s.current_year IS NULL THEN 'Missing Year'
        WHEN s.phone IS NULL THEN 'Missing Phone'
        ELSE 'OK'
    END as missing_field
FROM students s
WHERE s.department_id IS NULL 
   OR s.current_year IS NULL 
   OR s.phone IS NULL;
SELECT 
    c.course_id,
    c.course_code,
    c.course_name,
    d.department_name
FROM courses c
JOIN departments d ON c.department_id = d.department_id
LEFT JOIN enrollments e ON c.course_id = e.course_id
WHERE e.enrollment_id IS NULL
ORDER BY d.department_name, c.course_name;
SELECT 
    s.student_name,
    d.department_name,
    ROUND(AVG(e.grade_points)::numeric, 2) as gpa,
    RANK() OVER (PARTITION BY d.department_id ORDER BY AVG(e.grade_points) DESC) as dept_rank,
    DENSE_RANK() OVER (PARTITION BY d.department_id ORDER BY AVG(e.grade_points) DESC) as dept_dense_rank
FROM students s
JOIN departments d ON s.department_id = d.department_id
JOIN enrollments e ON s.student_id = e.student_id
WHERE e.status = 'completed'
GROUP BY s.student_id, s.student_name, d.department_id, d.department_name
ORDER BY d.department_name, gpa DESC;
SELECT 
    c.course_name,
    COUNT(e.enrollment_id) as total_students,
    ROUND(AVG(e.grade_points)::numeric, 2) as avg_grade,
    ROUND(STDDEV(e.grade_points)::numeric, 2) as std_deviation,
    CASE 
        WHEN AVG(e.grade_points) < 2.5 THEN 'Difficult'
        WHEN AVG(e.grade_points) BETWEEN 2.5 AND 3.0 THEN 'Moderate'
        ELSE 'Easy'
    END as difficulty_level
FROM courses c
JOIN enrollments e ON c.course_id = e.course_id
WHERE e.status = 'completed'
GROUP BY c.course_id, c.course_name
HAVING COUNT(e.enrollment_id) >= 3
ORDER BY avg_grade ASC;
SELECT 
    s.student_name,
    s.current_year,
    d.department_name,
    SUM(CASE WHEN e.status = 'completed' THEN c.credits ELSE 0 END) as credits_completed,
    SUM(CASE WHEN e.status = 'enrolled' THEN c.credits ELSE 0 END) as credits_in_progress,
    COUNT(CASE WHEN e.status = 'completed' THEN 1 END) as courses_completed,
    COUNT(CASE WHEN e.status = 'enrolled' THEN 1 END) as courses_in_progress,
    ROUND(AVG(CASE WHEN e.status = 'completed' THEN e.grade_points END)::numeric, 2) as current_gpa
FROM students s
JOIN departments d ON s.department_id = d.department_id
LEFT JOIN enrollments e ON s.student_id = e.student_id
LEFT JOIN courses c ON e.course_id = c.course_id
GROUP BY s.student_id, s.student_name, s.current_year, d.department_name
ORDER BY s.student_name;
SELECT 
    EXTRACT(YEAR FROM s.enrollment_date) as cohort_year,
    COUNT(*) as total_students,
    COUNT(CASE WHEN s.status = 'active' THEN 1 END) as active_students,
    COUNT(CASE WHEN s.status = 'graduated' THEN 1 END) as graduated_students,
    ROUND((COUNT(CASE WHEN s.status = 'graduated' THEN 1 END)::numeric / COUNT(*)) * 100, 2) as graduation_rate
FROM students s
GROUP BY EXTRACT(YEAR FROM s.enrollment_date)
ORDER BY cohort_year DESC;
SELECT 
    d1.department_name as student_department,
    d2.department_name as course_department,
    COUNT(e.enrollment_id) as cross_dept_enrollments
FROM enrollments e
JOIN students s ON e.student_id = s.student_id
JOIN departments d1 ON s.department_id = d1.department_id
JOIN courses c ON e.course_id = c.course_id
JOIN departments d2 ON c.department_id = d2.department_id
WHERE d1.department_id != d2.department_id
GROUP BY d1.department_name, d2.department_name
ORDER BY cross_dept_enrollments DESC;
EXPLAIN ANALYZE
SELECT 
    s.student_name,
    d.department_name,
    AVG(e.grade_points) as gpa
FROM students s
JOIN departments d ON s.department_id = d.department_id
JOIN enrollments e ON s.student_id = e.student_id
WHERE e.status = 'completed'
GROUP BY s.student_id, s.student_name, d.department_name
ORDER BY gpa DESC;