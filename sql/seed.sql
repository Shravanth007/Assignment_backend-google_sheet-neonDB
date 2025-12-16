INSERT INTO departments (department_name, department_code, head_of_department) VALUES
('Computer Science', 'CS', 'Dr. Rajesh Kumar'),
('Information Technology', 'IT', 'Dr. Priya Sharma'),
('Electronics Engineering', 'ECE', 'Dr. Amit Patel'),
('Mechanical Engineering', 'ME', 'Dr. Suresh Reddy'),
('Civil Engineering', 'CE', 'Dr. Kavita Nair');
INSERT INTO courses (course_code, course_name, department_id, credits, semester, max_enrollment, description) VALUES
('CS101', 'Introduction to Programming', 1, 4, 1, 60, 'Fundamentals of programming using Python'),
('CS201', 'Data Structures', 1, 4, 3, 60, 'Arrays, linked lists, trees, graphs, and algorithms'),
('CS301', 'Database Management Systems', 1, 4, 5, 50, 'Relational databases, SQL, normalization'),
('CS302', 'Operating Systems', 1, 4, 5, 50, 'Process management, memory, file systems'),
('CS401', 'Artificial Intelligence', 1, 3, 7, 40, 'AI fundamentals, search, ML basics'),
('CS402', 'Machine Learning', 1, 3, 7, 40, 'Supervised and unsupervised learning'),
('IT101', 'Web Technologies', 2, 4, 1, 60, 'HTML, CSS, JavaScript basics'),
('IT201', 'Network Fundamentals', 2, 4, 3, 50, 'TCP/IP, routing, switching'),
('IT301', 'Cloud Computing', 2, 3, 5, 40, 'AWS, Azure, cloud architecture'),
('IT401', 'Cybersecurity', 2, 4, 7, 35, 'Security principles, cryptography'),
('ECE101', 'Circuit Theory', 3, 4, 1, 55, 'Basic electrical circuits'),
('ECE201', 'Digital Electronics', 3, 4, 3, 55, 'Logic gates, combinational circuits'),
('ECE301', 'Microprocessors', 3, 4, 5, 45, '8086, ARM processors'),
('ME101', 'Engineering Mechanics', 4, 4, 1, 60, 'Statics and dynamics'),
('ME201', 'Thermodynamics', 4, 4, 3, 55, 'Heat and energy transfer'),
('CE101', 'Surveying', 5, 4, 1, 50, 'Land surveying techniques'),
('CE201', 'Structural Analysis', 5, 4, 3, 50, 'Analysis of structures');
INSERT INTO students (student_name, email, phone, date_of_birth, department_id, current_year, status) VALUES
('Rahul Sharma', 'rahul.sharma@college.edu', '9876543210', '2003-05-15', 1, 2, 'active'),
('Priya Verma', 'priya.verma@college.edu', '9876543211', '2003-08-22', 1, 2, 'active'),
('Arjun Singh', 'arjun.singh@college.edu', '9876543212', '2002-03-10', 1, 3, 'active'),
('Ananya Reddy', 'ananya.reddy@college.edu', '9876543213', '2002-11-05', 1, 3, 'active'),
('Vikram Kumar', 'vikram.kumar@college.edu', '9876543214', '2001-07-18', 1, 4, 'active'),
('Meera Patel', 'meera.patel@college.edu', '9876543215', '2003-09-12', 2, 2, 'active'),
('Karan Joshi', 'karan.joshi@college.edu', '9876543216', '2003-04-25', 2, 2, 'active'),
('Sneha Iyer', 'sneha.iyer@college.edu', '9876543217', '2002-12-30', 2, 3, 'active'),
('Rohan Gupta', 'rohan.gupta@college.edu', '9876543218', '2003-06-08', 3, 2, 'active'),
('Divya Nair', 'divya.nair@college.edu', '9876543219', '2003-01-20', 3, 2, 'active'),
('Aditya Malhotra', 'aditya.malhotra@college.edu', '9876543220', '2002-10-15', 4, 3, 'active'),
('Pooja Desai', 'pooja.desai@college.edu', '9876543221', '2003-03-28', 4, 2, 'active'),
('Siddharth Rao', 'siddharth.rao@college.edu', '9876543222', '2002-08-05', 5, 3, 'active'),
('Ishita Bhatt', 'ishita.bhatt@college.edu', '9876543223', '2003-11-18', 5, 2, 'active'),
('Aman Khan', 'aman.khan@college.edu', '9876543224', '2004-02-14', 1, 1, 'active'),
('Neha Kapoor', 'neha.kapoor@college.edu', '9876543225', '2004-07-22', 2, 1, 'active'),
('Ravi Chatterjee', 'ravi.chatterjee@college.edu', '9876543226', '2001-05-30', 1, 4, 'active'),
('Tanvi Mishra', 'tanvi.mishra@college.edu', '9876543227', '2002-09-08', 3, 3, 'active'),
('Kunal Saxena', 'kunal.saxena@college.edu', '9876543228', '2003-12-12', 4, 2, 'active'),
('Sakshi Jain', 'sakshi.jain@college.edu', '9876543229', '2002-04-17', 5, 3, 'active');
CREATE OR REPLACE FUNCTION grade_to_points(p_grade VARCHAR)
RETURNS DECIMAL(3,2) AS $$
BEGIN
    RETURN CASE p_grade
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
END;
$$ LANGUAGE plpgsql;
INSERT INTO enrollments (student_id, course_id, grade, grade_points, attendance_percentage, status) VALUES
(1, 1, 'A', grade_to_points('A'), 95.5, 'completed'),
(1, 2, 'A-', grade_to_points('A-'), 92.0, 'completed'),
(1, 3, 'B+', grade_to_points('B+'), 88.5, 'enrolled'),
(1, 4, 'B+', grade_to_points('B+'), 90.0, 'enrolled'),
(2, 1, 'A+', grade_to_points('A+'), 98.0, 'completed'),
(2, 2, 'A', grade_to_points('A'), 96.5, 'completed'),
(2, 3, 'A', grade_to_points('A'), 94.0, 'enrolled'),
(2, 4, 'A-', grade_to_points('A-'), 92.5, 'enrolled'),
(3, 1, 'B+', grade_to_points('B+'), 87.0, 'completed'),
(3, 2, 'B', grade_to_points('B'), 85.5, 'completed'),
(3, 3, 'B+', grade_to_points('B+'), 89.0, 'completed'),
(3, 4, 'B', grade_to_points('B'), 86.0, 'completed'),
(3, 5, 'B+', grade_to_points('B+'), 88.5, 'enrolled'),
(3, 6, 'B', grade_to_points('B'), 87.0, 'enrolled'),
(4, 1, 'A', grade_to_points('A'), 93.0, 'completed'),
(4, 2, 'A-', grade_to_points('A-'), 91.5, 'completed'),
(4, 3, 'A', grade_to_points('A'), 95.0, 'completed'),
(4, 4, 'A-', grade_to_points('A-'), 92.0, 'completed'),
(4, 5, 'A', grade_to_points('A'), 94.5, 'enrolled'),
(4, 6, 'A-', grade_to_points('A-'), 93.0, 'enrolled'),
(5, 1, 'B', grade_to_points('B'), 84.0, 'completed'),
(5, 2, 'B-', grade_to_points('B-'), 82.5, 'completed'),
(5, 3, 'B+', grade_to_points('B+'), 87.5, 'completed'),
(5, 4, 'B', grade_to_points('B'), 85.0, 'completed'),
(5, 5, 'B+', grade_to_points('B+'), 88.0, 'completed'),
(5, 6, 'B+', grade_to_points('B+'), 89.5, 'completed'),
(6, 7, 'A', grade_to_points('A'), 95.0, 'completed'),
(6, 8, 'A-', grade_to_points('A-'), 91.0, 'enrolled'),
(6, 9, 'B+', grade_to_points('B+'), 89.0, 'enrolled'),
(7, 7, 'B+', grade_to_points('B+'), 88.0, 'completed'),
(7, 8, 'B', grade_to_points('B'), 86.5, 'enrolled'),
(7, 9, 'B+', grade_to_points('B+'), 87.5, 'enrolled'),
(8, 7, 'A', grade_to_points('A'), 94.0, 'completed'),
(8, 8, 'A-', grade_to_points('A-'), 92.0, 'completed'),
(8, 9, 'A', grade_to_points('A'), 95.5, 'completed'),
(8, 10, 'A-', grade_to_points('A-'), 93.0, 'enrolled'),
(9, 11, 'B+', grade_to_points('B+'), 87.5, 'completed'),
(9, 12, 'B', grade_to_points('B'), 85.0, 'enrolled'),
(10, 11, 'A-', grade_to_points('A-'), 92.0, 'completed'),
(10, 12, 'A', grade_to_points('A'), 94.5, 'enrolled'),
(11, 14, 'B', grade_to_points('B'), 84.5, 'completed'),
(11, 15, 'B+', grade_to_points('B+'), 87.0, 'completed'),
(12, 14, 'A-', grade_to_points('A-'), 91.5, 'completed'),
(12, 15, 'B+', grade_to_points('B+'), 88.5, 'enrolled'),
(13, 16, 'B+', grade_to_points('B+'), 88.0, 'completed'),
(13, 17, 'B', grade_to_points('B'), 86.0, 'completed'),
(14, 16, 'A', grade_to_points('A'), 93.5, 'completed'),
(14, 17, 'A-', grade_to_points('A-'), 91.0, 'enrolled'),
(15, 1, 'B+', grade_to_points('B+'), 89.0, 'enrolled'),
(16, 7, 'A-', grade_to_points('A-'), 92.5, 'enrolled');
DO $$
DECLARE
    dept_count INTEGER;
    student_count INTEGER;
    course_count INTEGER;
    enrollment_count INTEGER;
BEGIN
    SELECT COUNT(*) INTO dept_count FROM departments;
    SELECT COUNT(*) INTO student_count FROM students;
    SELECT COUNT(*) INTO course_count FROM courses;
    SELECT COUNT(*) INTO enrollment_count FROM enrollments;
    RAISE NOTICE '✅ Seed data inserted successfully!';
    RAISE NOTICE '📊 Departments: %', dept_count;
    RAISE NOTICE '👥 Students: %', student_count;
    RAISE NOTICE '📚 Courses: %', course_count;
    RAISE NOTICE '📝 Enrollments: %', enrollment_count;
END $$;
SELECT 
    'Departments' as table_name, 
    COUNT(*) as row_count 
FROM departments
UNION ALL
SELECT 
    'Students' as table_name, 
    COUNT(*) as row_count 
FROM students
UNION ALL
SELECT 
    'Courses' as table_name, 
    COUNT(*) as row_count 
FROM courses
UNION ALL
SELECT 
    'Enrollments' as table_name, 
    COUNT(*) as row_count 
FROM enrollments;